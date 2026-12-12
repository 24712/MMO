# MMO — Mono Monitor Defender (MMO)
# نموذج أولي لمراقبة عمليات Windows محليًا. / Initial local Windows process-monitoring prototype.
# مراقبة فقط؛ لا ينهي السكربت العمليات ولا يحذف الملفات. / Monitoring only; this script does not terminate processes or delete files.

#Requires -Version 5.1
[CmdletBinding()]
param(
    [switch]$SetupOnly,
    [switch]$Once
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$script:RootPath = Split-Path -Parent $MyInvocation.MyCommand.Path
$script:ConfigPath = Join-Path $script:RootPath 'config.json'
$script:LogsPath = Join-Path $script:RootPath 'logs'
$script:ErrorsPath = Join-Path $script:RootPath 'errors'
$script:Config = $null

function Write-TsvField {
    param([AllowNull()][object]$Value)

    $text = if ($null -eq $Value) { '' } else { [string]$Value }
    $text = $text -replace '[\r\n\t]+', ' '
    $text = $text -replace '"', '""'
    return '"' + $text + '"'
}

function Write-MmoRecord {
    param(
        [ValidateSet('INFO', 'WARNING', 'ALERT', 'CRITICAL', 'ERROR')]
        [string]$Level,
        [string]$Source,
        [string]$Target,
        [string]$Details,
        [switch]$IsError
    )

    $directory = if ($IsError) { $script:ErrorsPath } else { $script:LogsPath }
    if (-not (Test-Path -LiteralPath $directory)) {
        New-Item -ItemType Directory -Path $directory -Force | Out-Null
    }

    $prefix = if ($IsError) { 'error' } else { 'events' }
    $stamp = Get-Date -Format 'yyyy-MM-dd_HH-mm-ss'
    $file = Join-Path $directory ($prefix + '_' + $stamp + '.tsv')
    $line = @(
        (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'),
        $Level,
        $Source,
        (Write-TsvField $Target),
        (Write-TsvField $Details)
    ) -join "`t"

    Add-Content -LiteralPath $file -Value $line -Encoding UTF8
}

function Write-MmoError {
    param([string]$Source, [string]$Target, [string]$Details)
    try {
        Write-MmoRecord -Level 'ERROR' -Source $Source -Target $Target -Details $Details -IsError
    }
    catch {
        Write-Warning ('Could not write MMO error log: ' + $_.Exception.Message)
    }
}

function New-DefaultConfig {
    return [ordered]@{
        ProductName = 'MMO — Mono Monitor Defender'
        ProductCode = 'MMO'
        ConfigVersion = 1
        SetupCompleted = $true
        Mode = 'local'
        Monitoring = [ordered]@{
            ProcessStartEvents = $true
            ProcessStopEvents = $true
            CollectCommandLine = $true
            WarnOnUnusualExecutablePaths = $true
        }
        SuspiciousPathFragments = @(
            '\AppData\Local\Temp\',
            '\AppData\Roaming\',
            '\Downloads\',
            '\Users\Public\'
        )
        Logging = [ordered]@{
            Directory = 'logs'
            ErrorDirectory = 'errors'
            Encoding = 'utf8'
        }
        ResponsePolicy = [ordered]@{
            Mode = 'alert-only'
            AllowAutomaticTermination = $false
            AllowAutomaticDeletion = $false
        }
        Integrations = [ordered]@{
            Enabled = $false
            Provider = 'none'
        }
    }
}

function Initialize-Mmo {
    Write-Host ''
    Write-Host 'MMO — Mono Monitor Defender | الإعداد الأولي / First-run setup' -ForegroundColor Cyan
    Write-Host 'مراقبة وتسجيل فقط؛ لا يوجد حظر أو حذف تلقائي. / Monitoring and logging only; no automatic blocking or deletion.' -ForegroundColor Yellow

    foreach ($path in @($script:LogsPath, $script:ErrorsPath)) {
        if (-not (Test-Path -LiteralPath $path)) {
            New-Item -ItemType Directory -Path $path -Force | Out-Null
        }
    }

    if (-not (Test-Path -LiteralPath $script:ConfigPath)) {
        $answer = Read-Host 'Create a local config.json in this project folder? [Y/N]'
        if ($answer -notmatch '^(Y|YES)$') {
            throw 'Setup cancelled by user.'
        }

        $config = New-DefaultConfig
        $json = $config | ConvertTo-Json -Depth 8
        Set-Content -LiteralPath $script:ConfigPath -Value $json -Encoding UTF8
        Write-MmoRecord -Level 'INFO' -Source 'Setup' -Target $script:ConfigPath -Details 'Local configuration created.'
    }

    $script:Config = Get-Content -LiteralPath $script:ConfigPath -Raw -Encoding UTF8 | ConvertFrom-Json
    if (-not $script:Config.Monitoring) {
        throw 'Invalid config.json: Monitoring section is missing.'
    }

    Write-Host 'اكتمل الإعداد المحلي. / Local setup completed.' -ForegroundColor Green
}

function Get-ProcessMetadata {
    param([int]$ProcessId)

    try {
        $filter = 'ProcessId = ' + $ProcessId
        return Get-CimInstance -ClassName Win32_Process -Filter $filter -ErrorAction Stop |
            Select-Object -First 1 ProcessId, ParentProcessId, Name, ExecutablePath, CommandLine
    }
    catch {
        Write-MmoError -Source 'ProcessMetadata' -Target ([string]$ProcessId) -Details $_.Exception.Message
        return $null
    }
}

function Test-SuspiciousPath {
    param([AllowNull()][string]$Path)

    if ([string]::IsNullOrWhiteSpace($Path)) { return $false }

    foreach ($fragment in $script:Config.SuspiciousPathFragments) {
        if ($Path.IndexOf([string]$fragment, [StringComparison]::OrdinalIgnoreCase) -ge 0) {
            return $true
        }
    }

    return $false
}

function Start-MmoMonitoring {
    Write-Host ''
    Write-Host 'مراقبة بدء وانتهاء العمليات. اضغط Ctrl+C للإيقاف. / Monitoring process start/stop events. Press Ctrl+C to stop.' -ForegroundColor Cyan
    Write-MmoRecord -Level 'INFO' -Source 'Monitor' -Target 'System' -Details 'Process event monitoring started.'

    $startId = 'MMO.ProcessStart'
    $stopId = 'MMO.ProcessStop'
    $registered = @()

    try {
        if ($script:Config.Monitoring.ProcessStartEvents) {
            Register-WmiEvent -Query 'SELECT * FROM Win32_ProcessStartTrace' -SourceIdentifier $startId | Out-Null
            $registered += $startId
        }
        if ($script:Config.Monitoring.ProcessStopEvents) {
            Register-WmiEvent -Query 'SELECT * FROM Win32_ProcessStopTrace' -SourceIdentifier $stopId | Out-Null
            $registered += $stopId
        }

        if ($registered.Count -eq 0) {
            throw 'Both process start and stop monitoring are disabled in config.json.'
        }

        do {
            $event = Wait-Event -Timeout 1
            if ($null -eq $event) {
                if ($Once) { break }
                continue
            }

            try {
                $eventData = $event.SourceEventArgs.NewEvent
                $eventName = [string]$event.SourceIdentifier
                $pidValue = [int]$eventData.ProcessID
                $processName = [string]$eventData.ProcessName
                $isStart = $eventName -eq $startId
                $level = 'INFO'
                $source = if ($isStart) { 'ProcessStart' } else { 'ProcessStop' }
                $target = $processName + ' (PID ' + $pidValue + ')'
                $details = if ($isStart) { 'Process started.' } else { 'Process exited.' }

                if ($isStart) {
                    $metadata = Get-ProcessMetadata -ProcessId $pidValue
                    if ($metadata) {
                        if ($metadata.ExecutablePath) {
                            $target = [string]$metadata.ExecutablePath
                        }
                        $details += ' ParentPID=' + $metadata.ParentProcessId
                        if ($script:Config.Monitoring.CollectCommandLine -and $metadata.CommandLine) {
                            $details += ' CommandLine=' + $metadata.CommandLine
                        }

                        if ($script:Config.Monitoring.WarnOnUnusualExecutablePaths -and
                            (Test-SuspiciousPath -Path ([string]$metadata.ExecutablePath))) {
                            $level = 'WARNING'
                            $details += ' HeuristicWarning=executable is running from a user-writable or commonly abused location; investigate context.'
                        }
                    }
                }

                Write-MmoRecord -Level $level -Source $source -Target $target -Details $details
                Write-Host ('[{0}] {1}: {2}' -f $level, $source, $target)
            }
            catch {
                Write-MmoError -Source 'EventHandler' -Target 'ProcessEvent' -Details $_.Exception.Message
            }
            finally {
                Remove-Event -EventIdentifier $event.EventIdentifier -ErrorAction SilentlyContinue
            }

            if ($Once) { break }
        } while ($true)
    }
    finally {
        foreach ($sourceId in $registered) {
            Unregister-Event -SourceIdentifier $sourceId -ErrorAction SilentlyContinue
            Get-Event -SourceIdentifier $sourceId -ErrorAction SilentlyContinue |
                Remove-Event -ErrorAction SilentlyContinue
        }
        Write-MmoRecord -Level 'INFO' -Source 'Monitor' -Target 'System' -Details 'Process event monitoring stopped.'
    }
}

function Show-MmoMenu {
    while ($true) {
        Write-Host ''
        Write-Host '=== MMO — Mono Monitor Defender ===' -ForegroundColor Cyan
        Write-Host '[1] بدء المراقبة / Start monitoring'
        Write-Host '[2] فتح مجلد السجلات / Open logs folder'
        Write-Host '[3] عرض الإعدادات الحالية / Show current configuration'
        Write-Host '[0] خروج / Exit'
        $choice = Read-Host 'اختر خيارًا / Select an option'

        switch ($choice) {
            '1' { Start-MmoMonitoring }
            '2' { Start-Process -FilePath $script:LogsPath }
            '3' { $script:Config | ConvertTo-Json -Depth 8 | Write-Host }
            '0' { return }
            default { Write-Host 'خيار غير صحيح / Invalid option.' -ForegroundColor Yellow }
        }
    }
}

try {
    if (-not (Test-Path -LiteralPath $script:ConfigPath)) {
        Initialize-Mmo
    }
    else {
        foreach ($path in @($script:LogsPath, $script:ErrorsPath)) {
            if (-not (Test-Path -LiteralPath $path)) {
                New-Item -ItemType Directory -Path $path -Force | Out-Null
            }
        }
        $script:Config = Get-Content -LiteralPath $script:ConfigPath -Raw -Encoding UTF8 | ConvertFrom-Json
    }

    if ($SetupOnly) {
        Write-Host 'Setup check completed.'
        exit 0
    }

    if ($Once) {
        Start-MmoMonitoring
    }
    else {
        Show-MmoMenu
    }
}
catch {
    Write-MmoError -Source 'Application' -Target 'Startup' -Details $_.Exception.Message
    Write-Error $_
    exit 1
}
