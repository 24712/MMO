#Requires -RunAsAdministrator
#Requires -Version 5.1
[CmdletBinding()]
param(
    [switch]$SetupOnly,
    [switch]$Once,
    [switch]$Background,
    [switch]$Relocated
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$script:TargetRoot = 'C:\MMO'

$script:CurrentScriptPath = if (-not [string]::IsNullOrWhiteSpace($PSCommandPath)) {
    $PSCommandPath
} elseif ($MyInvocation.MyCommand -and ($MyInvocation.MyCommand.PSObject.Properties.Name -contains 'Path') -and -not [string]::IsNullOrWhiteSpace($MyInvocation.MyCommand.Path)) {
    $MyInvocation.MyCommand.Path
} else {
    ''
}

$script:CurrentDir = if (-not [string]::IsNullOrWhiteSpace($script:CurrentScriptPath)) {
    Split-Path -Parent $script:CurrentScriptPath
} else {
    (Get-Location).Path
}

function Write-ActionStatus {
    param(
        [string]$Message,
        [ConsoleColor]$Color = [ConsoleColor]::Gray
    )
    Write-Host ("[MMO Action] " + $Message) -ForegroundColor $Color
}

# Auto-relocate to C:\MMO on startup if not already running from C:\MMO
if (-not [string]::IsNullOrWhiteSpace($script:CurrentScriptPath) -and (Test-Path -LiteralPath $script:CurrentScriptPath)) {
    $normCurrentDir = ([System.IO.Path]::GetFullPath($script:CurrentDir)).TrimEnd('\')
    $normTargetDir  = ([System.IO.Path]::GetFullPath($script:TargetRoot)).TrimEnd('\')

    if ($normCurrentDir -ne $normTargetDir -and -not $Relocated) {
        Write-ActionStatus ("المسار الحالي ليس في C:؛ جاري نقل وتشغيل السكربت من C:\MMO ... / Relocating to C:\MMO...") Yellow
        if (-not (Test-Path -LiteralPath $script:TargetRoot)) {
            New-Item -ItemType Directory -Path $script:TargetRoot -Force | Out-Null
        }
        $destScript = Join-Path $script:TargetRoot (Split-Path -Leaf $script:CurrentScriptPath)
        Copy-Item -LiteralPath $script:CurrentScriptPath -Destination $destScript -Force

        $forwardArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $destScript, '-Relocated')
        if ($SetupOnly)  { $forwardArgs += '-SetupOnly' }
        if ($Once)       { $forwardArgs += '-Once' }
        if ($Background) { $forwardArgs += '-Background' }

        $hostExe = (Get-Process -Id $PID).Path
        if ([string]::IsNullOrWhiteSpace($hostExe)) { $hostExe = 'powershell.exe' }

        Start-Process -FilePath $hostExe -ArgumentList $forwardArgs -WorkingDirectory $script:TargetRoot -Wait
        exit 0
    }
}

$script:RootPath       = $script:TargetRoot
$script:ConfigPath     = Join-Path $script:RootPath 'config.json'
$script:LogsPath       = Join-Path $script:RootPath 'logs'
$script:ErrorsPath     = Join-Path $script:RootPath 'errors'
$script:AlertPath      = Join-Path $script:RootPath 'Alert'
$script:DocsPath       = Join-Path $script:RootPath 'MMO_Documentation.md'
$script:Config         = $null
$script:LastCertThumbprint = ''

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
        [switch]$IsError,
        [switch]$IsAlert
    )

    $directory = if ($IsError) {
        $script:ErrorsPath
    } elseif ($IsAlert -or $Level -in @('WARNING', 'ALERT', 'CRITICAL')) {
        $script:AlertPath
    } else {
        $script:LogsPath
    }

    if (-not (Test-Path -LiteralPath $directory)) {
        New-Item -ItemType Directory -Path $directory -Force | Out-Null
    }

    $prefix = if ($IsError) { 'error' } elseif ($IsAlert -or $Level -in @('WARNING', 'ALERT', 'CRITICAL')) { 'alert' } else { 'events' }
    $stamp  = Get-Date -Format 'yyyy-MM-dd_HH-mm-ss'
    $file   = Join-Path $directory ($prefix + '_' + $stamp + '.tsv')
    $line   = @(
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
        Write-Warning ('Could not write MMO error log / تعذر كتابة سجل الخطأ: ' + $_.Exception.Message)
    }
}

function New-DefaultConfig {
    return [ordered]@{
        ProductName    = 'MMO — Mono Monitor Defender'
        ProductCode    = 'MMO'
        ConfigVersion  = 4
        SetupCompleted = $false
        Mode           = 'local'
        Monitoring     = [ordered]@{
            ProcessStartEvents           = $true
            ProcessStopEvents            = $true
            CollectCommandLine           = $true
            WarnOnUnusualExecutablePaths = $true
            PollIntervalMs               = 500
            BurstWindowSeconds           = 5
            BurstThresholdCount          = 4
            HighMemoryMbThreshold        = 800
            HighCpuSecondsThreshold      = 30
        }
        SuspiciousPathFragments = @(
            '\AppData\Local\Temp\',
            '\AppData\Roaming\',
            '\Downloads\',
            '\Users\Public\',
            '\ProgramData\',
            '\Windows\Temp\'
        )
        Lists = [ordered]@{
            AllowlistPaths = @()
            BlocklistPaths = @()
        }
        Logging = [ordered]@{
            Directory      = 'logs'
            ErrorDirectory = 'errors'
            AlertDirectory = 'Alert'
            DocFile        = 'MMO_Documentation.md'
            Encoding       = 'utf8'
        }
        ResponsePolicy = [ordered]@{
            Mode                      = 'alert-only'
            AllowAutomaticTermination = $false
            AllowAutomaticDeletion    = $false
        }
        Certificate = [ordered]@{
            Subject    = 'CN=MMO-Monitor-Defender-Local'
            Thumbprint = ''
            Trusted    = $false
            Signed     = $false
        }
        Api = [ordered]@{
            Enabled          = $false
            Provider         = 'custom'
            EndpointUrl      = ''
            ApiKeyHeader     = 'X-API-Key'
            ApiKeyValue      = ''
            TelegramBotToken = ''
            TelegramChatId   = ''
        }
    }
}

function Repair-ConfigSchema {
    param([AllowNull()][object]$LoadedConfig)

    $def = New-DefaultConfig
    if ($null -eq $LoadedConfig) { return $def }

    foreach ($key in $def.Keys) {
        if (-not ($LoadedConfig.PSObject.Properties.Name -contains $key) -or $null -eq $LoadedConfig.$key) {
            $LoadedConfig | Add-Member -NotePropertyName $key -NotePropertyValue $def[$key] -Force
        }
    }

    foreach ($subKey in @('Monitoring', 'Lists', 'Logging', 'ResponsePolicy', 'Certificate', 'Api')) {
        $subDef = $def[$subKey]
        $subCur = $LoadedConfig.$subKey
        if ($null -eq $subCur) {
            $LoadedConfig.$subKey = [PSCustomObject]$subDef
            $subCur = $LoadedConfig.$subKey
        }
        foreach ($prop in $subDef.Keys) {
            if (-not ($subCur.PSObject.Properties.Name -contains $prop)) {
                $subCur | Add-Member -NotePropertyName $prop -NotePropertyValue $subDef[$prop] -Force
            }
        }
    }

    return $LoadedConfig
}

function Save-MmoConfig {
    param([object]$ConfigObject)
    $json = $ConfigObject | ConvertTo-Json -Depth 8
    Set-Content -LiteralPath $script:ConfigPath -Value $json -Encoding UTF8
    $script:Config = Repair-ConfigSchema (Get-Content -LiteralPath $script:ConfigPath -Raw -Encoding UTF8 | ConvertFrom-Json)
    Write-ActionStatus "تم حفظ ملف الإعدادات config.json / Saved config.json" Green
}

function Send-MmoApiAlert {
    param(
        [string]$TextMessage,
        [hashtable]$Payload
    )

    if (-not $script:Config.Api.Enabled -or $script:Config.Mode -ne 'api') {
        return
    }

    try {
        if ($script:Config.Api.Provider -eq 'telegram' -and
            -not [string]::IsNullOrWhiteSpace($script:Config.Api.TelegramBotToken) -and
            -not [string]::IsNullOrWhiteSpace($script:Config.Api.TelegramChatId)) {
            $uri  = "https://api.telegram.org/bot$($script:Config.Api.TelegramBotToken)/sendMessage"
            $body = @{
                chat_id    = $script:Config.Api.TelegramChatId
                text       = $TextMessage
                parse_mode = 'HTML'
            }
            Invoke-RestMethod -Uri $uri -Method Post -Body $body -TimeoutSec 8 -ErrorAction Stop | Out-Null
            Write-ActionStatus "تم إرسال تنبيه Telegram API / Sent Telegram alert." Cyan
        }
        elseif (-not [string]::IsNullOrWhiteSpace($script:Config.Api.EndpointUrl)) {
            $headers = @{}
            if (-not [string]::IsNullOrWhiteSpace($script:Config.Api.ApiKeyValue)) {
                $headerName = if ([string]::IsNullOrWhiteSpace($script:Config.Api.ApiKeyHeader)) { 'X-API-Key' } else { [string]$script:Config.Api.ApiKeyHeader }
                $headers[$headerName] = [string]$script:Config.Api.ApiKeyValue
            }
            $jsonBody = $Payload | ConvertTo-Json -Depth 6
            Invoke-RestMethod -Uri $script:Config.Api.EndpointUrl -Method Post -Headers $headers -ContentType 'application/json' -Body $jsonBody -TimeoutSec 8 -ErrorAction Stop | Out-Null
            Write-ActionStatus "تم إرسال تنبيه API / Sent webhook alert." Cyan
        }
    }
    catch {
        Write-MmoError -Source 'ApiAlert' -Target $script:Config.Api.Provider -Details $_.Exception.Message
        Write-ActionStatus ("فشل إرسال تنبيه API / API alert error: " + $_.Exception.Message) Yellow
    }
}

function Configure-MmoApi {
    Write-ActionStatus "إعداد خيارات API والتنبيهات / Configuring API & alerts..." Cyan
    $modeInput = Read-Host 'اختر الوضع (local / api) / Select mode (local / api)'
    if ($modeInput -in @('local', 'api')) {
        $script:Config.Mode = $modeInput
    }
    $enableApi = Read-Host 'تفعيل تنبيهات API؟ Enable API alerts? [Y/N]'
    $script:Config.Api.Enabled = ($enableApi -match '^(Y|YES)$')
    $provider = Read-Host 'المزود (custom / telegram) / Provider'
    if (-not [string]::IsNullOrWhiteSpace($provider)) {
        $script:Config.Api.Provider = $provider
    }
    if ($script:Config.Api.Provider -eq 'telegram') {
        $token = Read-Host 'Telegram Bot Token (اتركه فارغاً للإبقاء)'
        if (-not [string]::IsNullOrWhiteSpace($token)) { $script:Config.Api.TelegramBotToken = $token }
        $chatId = Read-Host 'Telegram Chat ID (اتركه فارغاً للإبقاء)'
        if (-not [string]::IsNullOrWhiteSpace($chatId)) { $script:Config.Api.TelegramChatId = $chatId }
    }
    else {
        $endpoint = Read-Host 'Endpoint URL (اتركه فارغاً للإبقاء)'
        if (-not [string]::IsNullOrWhiteSpace($endpoint)) { $script:Config.Api.EndpointUrl = $endpoint }
        $apiKey = Read-Host 'API Key (اتركه فارغاً للإبقاء)'
        if (-not [string]::IsNullOrWhiteSpace($apiKey)) { $script:Config.Api.ApiKeyValue = $apiKey }
    }
    Save-MmoConfig -ConfigObject $script:Config
}

function Step-CreateConfig {
    Write-ActionStatus "[1/4] إنشاء/تحديث ملف التكوين config.json / Step 1: Config file..." Cyan
    if ($null -eq $script:Config) {
        $script:Config = New-DefaultConfig
    }
    else {
        $script:Config = Repair-ConfigSchema $script:Config
    }
    Save-MmoConfig -ConfigObject $script:Config
    Write-MmoRecord -Level 'INFO' -Source 'SetupStep1' -Target $script:ConfigPath -Details 'Config file created or verified.'
}

function Step-CreateCertificate {
    Write-ActionStatus "[2/4] إنشاء الشهادة المحلية / Step 2: Creating local certificate..." Cyan
    $subj = if ($script:Config -and $script:Config.Certificate.Subject) { [string]$script:Config.Certificate.Subject } else { 'CN=MMO-Monitor-Defender-Local' }
    $cert = New-SelfSignedCertificate -Subject $subj -Type CodeSigningCert -CertStoreLocation 'Cert:\LocalMachine\My'
    $script:LastCertThumbprint = [string]$cert.Thumbprint
    if ($script:Config) {
        $script:Config.Certificate.Thumbprint = $script:LastCertThumbprint
        Save-MmoConfig -ConfigObject $script:Config
    }
    Write-MmoRecord -Level 'INFO' -Source 'SetupStep2' -Target $script:LastCertThumbprint -Details 'Self-signed certificate created.'
    Write-ActionStatus ("تم إنشاء الشهادة / Certificate Thumbprint: " + $script:LastCertThumbprint) Green
}

function Step-FixAndTrustCertificate {
    Write-ActionStatus "[3/4] تصحيح وتثبيت الشهادة في المخزن الموثوق / Step 3: Fixing & trusting certificate..." Cyan
    $thumb = if (-not [string]::IsNullOrWhiteSpace($script:LastCertThumbprint)) {
        $script:LastCertThumbprint
    } elseif ($script:Config -and -not [string]::IsNullOrWhiteSpace($script:Config.Certificate.Thumbprint)) {
        [string]$script:Config.Certificate.Thumbprint
    } else {
        ''
    }

    if ([string]::IsNullOrWhiteSpace($thumb)) {
        Step-CreateCertificate
        $thumb = $script:LastCertThumbprint
    }

    $certObj = Get-ChildItem -Path ("Cert:\LocalMachine\My\" + $thumb) -ErrorAction SilentlyContinue
    if ($null -ne $certObj) {
        $rootStore = New-Object System.Security.Cryptography.X509Certificates.X509Store('Root', 'LocalMachine')
        $rootStore.Open('ReadWrite')
        $rootStore.Add($certObj)
        $rootStore.Close()

        $signedOk = $false
        if (-not [string]::IsNullOrWhiteSpace($script:CurrentScriptPath) -and (Test-Path -LiteralPath $script:CurrentScriptPath)) {
            try {
                Set-AuthenticodeSignature -FilePath $script:CurrentScriptPath -Certificate $certObj -ErrorAction Stop | Out-Null
                $signedOk = $true
            }
            catch {
                Write-ActionStatus ("تنبيه أثناء توقيع السكربت / Signing notice: " + $_.Exception.Message) Yellow
            }
        }

        if ($script:Config) {
            $script:Config.Certificate.Trusted = $true
            $script:Config.Certificate.Signed  = $signedOk
            Save-MmoConfig -ConfigObject $script:Config
        }
        Write-MmoRecord -Level 'INFO' -Source 'SetupStep3' -Target $thumb -Details ("Certificate trusted=True, signed=" + $signedOk)
        Write-ActionStatus "تم تصحيح وتثبيت الشهادة في LocalMachine\Root / Certificate fixed & trusted." Green
    }
    else {
        Write-ActionStatus "لم يتم العثور على الشهادة لتثبيتها / Certificate not found in My store." Yellow
    }
}

function Step-DocumentCertificateAndSetup {
    Write-ActionStatus "[4/4] توثيق الشهادة والإعداد المحلي / Step 4: Documenting certificate & setup..." Cyan
    if ($script:Config) {
        $script:Config.SetupCompleted = $true
        Save-MmoConfig -ConfigObject $script:Config
    }

    $doc = @"
# MMO — Mono Monitor Defender

- **Root Path:** $($script:RootPath)
- **Mode / الوضع:** $($script:Config.Mode)
- **API Enabled / تفعيل API:** $($script:Config.Api.Enabled)
- **Setup Completed / اكتمال الإعداد:** $($script:Config.SetupCompleted)
- **Certificate Subject:** $($script:Config.Certificate.Subject)
- **Certificate Thumbprint:** $($script:Config.Certificate.Thumbprint)
- **Certificate Trusted:** $($script:Config.Certificate.Trusted)
- **Script Signed:** $($script:Config.Certificate.Signed)
- **Generated At / تاريخ التوليد:** $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')

## Directories / المجلدات
- Logs: $($script:LogsPath)
- Alerts / Warnings / High Load & Intensive Activity: $($script:AlertPath)
- Errors: $($script:ErrorsPath)
"@
    Set-Content -LiteralPath $script:DocsPath -Value $doc -Encoding UTF8
    Write-MmoRecord -Level 'INFO' -Source 'SetupStep4' -Target $script:DocsPath -Details 'Certificate and setup documented.'
    Write-ActionStatus ("تم توثيق الشهادة والإعداد في / Documented at: " + $script:DocsPath) Green
}

function Run-FourStepSetup {
    Write-Host ''
    Write-Host '=== MMO — الإعداد الأولي (4 خطوات متسلسلة) / 4-Step Setup ===' -ForegroundColor Cyan

    $ans1 = Read-Host '[الخطوة 1/4] إنشاء/تحديث الكونفيج config.json؟ [yes / no]'
    if ($ans1 -match '^(Y|YES|نعم)$') { Step-CreateConfig } else { Write-ActionStatus "تخطي الخطوة 1 / Skipped step 1." Yellow }

    $ans2 = Read-Host '[الخطوة 2/4] إنشاء الشهادة المحلية؟ [yes / no]'
    if ($ans2 -match '^(Y|YES|نعم)$') { Step-CreateCertificate } else { Write-ActionStatus "تخطي الخطوة 2 / Skipped step 2." Yellow }

    $ans3 = Read-Host '[الخطوة 3/4] تصحيح وتثبيت الشهادة في المخزن الموثوق؟ [yes / no]'
    if ($ans3 -match '^(Y|YES|نعم)$') { Step-FixAndTrustCertificate } else { Write-ActionStatus "تخطي الخطوة 3 / Skipped step 3." Yellow }

    $ans4 = Read-Host '[الخطوة 4/4] توثيق الشهادة وإتمام الإعداد؟ [yes / no]'
    if ($ans4 -match '^(Y|YES|نعم)$') { Step-DocumentCertificateAndSetup } else { Write-ActionStatus "تخطي الخطوة 4 / Skipped step 4." Yellow }

    Write-ActionStatus "انتهت خطوات الإعداد؛ الانتقال إلى القائمة الرئيسية / Setup finished; opening menu." Green
}

function Stop-OldMonitorProcesses {
    Write-ActionStatus "جاري إنهاء جميع العمليات الخاصة بالبرنامج السابق / Stopping previous monitor processes..." Yellow
    $currentPid = $PID
    $stopped = 0
    $procs = @(Get-CimInstance Win32_Process -Filter "Name LIKE 'powershell%' OR Name LIKE 'pwsh%'" -ErrorAction SilentlyContinue)
    foreach ($p in $procs) {
        $pIdNum = [int]$p.ProcessId
        if ($pIdNum -ne $currentPid -and $p.CommandLine -match 'MMO|Monitor|Defender|Sentinel|Watcher|AFT_Watcher|FT_Monitor') {
            Stop-Process -Id $pIdNum -Force -ErrorAction SilentlyContinue
            $stopped++
            Write-ActionStatus ("تم إنهاء عملية سابقة / Stopped PID: " + $pIdNum) Yellow
        }
    }
    Write-MmoRecord -Level 'INFO' -Source 'Cleanup' -Target 'PreviousProcesses' -Details ("Stopped count: " + $stopped)
    Write-ActionStatus ("اكتمل فحص وإنهاء العمليات السابقة (العدد: " + $stopped + ") / Done.") Green
}

function Remove-ConfigAndSetupFiles {
    Write-Host ''
    Write-Host 'تنبيه: سيتم حذف ملفات الكونفج والإعداد (ويمكن حذف مجلدات السجلات/التنبيهات/الأخطاء).' -ForegroundColor Red
    $confirm = Read-Host 'هل تريد حذف ملفات الكونفج والإعداد؟ Delete config & setup files? [yes / no]'
    if ($confirm -notmatch '^(Y|YES|نعم)$') {
        Write-ActionStatus "تم إلغاء الحذف / Deletion cancelled." Yellow
        return
    }

    foreach ($file in @($script:ConfigPath, $script:DocsPath)) {
        if (Test-Path -LiteralPath $file) {
            Remove-Item -LiteralPath $file -Force -ErrorAction SilentlyContinue
            Write-ActionStatus ("تم حذف / Removed: " + $file) Yellow
        }
    }

    $delDirs = Read-Host 'حذف مجلدات logs و Alert و errors أيضاً؟ Delete logs, Alert & errors folders? [yes / no]'
    if ($delDirs -match '^(Y|YES|نعم)$') {
        foreach ($dir in @($script:LogsPath, $script:AlertPath, $script:ErrorsPath)) {
            if (Test-Path -LiteralPath $dir) {
                Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
                Write-ActionStatus ("تم حذف المجلد / Removed folder: " + $dir) Yellow
            }
        }
    }

    $script:Config = $null
    Write-ActionStatus "تم حذف ملفات الإعداد والكونفج / Config & setup files removed." Green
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

function Export-ProcessSnapshotNow {
    Write-ActionStatus "جاري أخذ لقطة فورية للعمليات وتصديرها إلى CSV / Taking immediate process snapshot..." Cyan
    $procs = @(Get-Process -ErrorAction SilentlyContinue)
    $cimMap = @{}
    foreach ($c in @(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue)) {
        $cimMap[[int]$c.ProcessId] = $c
    }

    $rows = foreach ($p in $procs) {
        $pidVal = [int]$p.Id
        $cim = if ($cimMap.ContainsKey($pidVal)) { $cimMap[$pidVal] } else { $null }
        $pathVal = if ($cim -and $cim.ExecutablePath) { [string]$cim.ExecutablePath } else { 'N/A' }

        [PSCustomObject]@{
            ProcessId       = $pidVal
            ParentProcessId = if ($cim) { $cim.ParentProcessId } else { 'N/A' }
            Name            = $p.ProcessName
            SessionId       = if ($cim) { $cim.SessionId } else { 'N/A' }
            WorkingSetMb    = [math]::Round(($p.WorkingSet64 / 1MB), 2)
            ExecutablePath  = $pathVal
            CommandLine     = if ($cim -and $cim.CommandLine) { $cim.CommandLine } else { 'N/A' }
            SuspiciousPath  = (Test-SuspiciousPath -Path $pathVal)
        }
    }

    if (-not (Test-Path -LiteralPath $script:LogsPath)) {
        New-Item -ItemType Directory -Path $script:LogsPath -Force | Out-Null
    }
    $outCsv = Join-Path $script:LogsPath ('Snapshot_Processes_' + (Get-Date -Format 'yyyy-MM-dd_HH-mm-ss') + '.csv')
    $rows | Export-Csv -Path $outCsv -NoTypeInformation -Encoding UTF8
    $rowCount = @($rows).Count
    Write-MmoRecord -Level 'INFO' -Source 'Snapshot' -Target $outCsv -Details ("Exported process count: " + $rowCount)
    Write-ActionStatus ("تم حفظ اللقطة الفورية (" + $rowCount + " عملية) / Snapshot saved: " + $outCsv) Green
}

function Get-LightweightProcessMap {
    $map = @{}
    foreach ($p in @(Get-Process -ErrorAction SilentlyContinue)) {
        $pidVal = [int]$p.Id
        $exePath = ''
        $cpuSec = 0.0
        $memMb = 0.0
        try {
            if ($p.Path) { $exePath = [string]$p.Path }
        } catch {
            $exePath = ''
        }
        try {
            $memMb = [math]::Round(([double]$p.WorkingSet64 / 1MB), 2)
        } catch {
            $memMb = 0.0
        }
        try {
            $cpuSec = [math]::Round([double]$p.CPU, 2)
        } catch {
            $cpuSec = 0.0
        }
        $map[$pidVal] = [PSCustomObject]@{
            Pid   = $pidVal
            Name  = [string]$p.ProcessName
            Path  = $exePath
            MemMb = $memMb
            CpuSec = $cpuSec
        }
    }
    return $map
}

function Start-MmoMonitoring {
    Write-Host ''
    Write-Host 'مراقبة العمليات الفورية والسحب العالي والتشغيل المكثف. اضغط Ctrl+C للإيقاف. / Real-time process, high-load & burst monitoring. Press Ctrl+C to stop.' -ForegroundColor Cyan
    Write-ActionStatus "بدء المراقبة وتسجيل كل عملية فوراً + رصد السحب العالي / Starting real-time monitoring..." Cyan
    Write-MmoRecord -Level 'INFO' -Source 'Monitor' -Target 'System' -Details 'Process monitoring started.'

    $known = Get-LightweightProcessMap
    $recentStarts = [System.Collections.Generic.Queue[datetime]]::new()
    $alertedHighLoad = @{}
    $intervalMs = if ($script:Config -and $script:Config.Monitoring.PollIntervalMs -ge 200) { [int]$script:Config.Monitoring.PollIntervalMs } else { 500 }
    $burstWindowSec = if ($script:Config -and $script:Config.Monitoring.BurstWindowSeconds -ge 1) { [int]$script:Config.Monitoring.BurstWindowSeconds } else { 5 }
    $burstThreshold = if ($script:Config -and $script:Config.Monitoring.BurstThresholdCount -ge 2) { [int]$script:Config.Monitoring.BurstThresholdCount } else { 4 }
    $highMemMb = if ($script:Config -and $script:Config.Monitoring.HighMemoryMbThreshold -ge 50) { [double]$script:Config.Monitoring.HighMemoryMbThreshold } else { 800 }
    $highCpuSec = if ($script:Config -and $script:Config.Monitoring.HighCpuSecondsThreshold -ge 1) { [double]$script:Config.Monitoring.HighCpuSecondsThreshold } else { 30 }

    try {
        do {
            Start-Sleep -Milliseconds $intervalMs
            $current = Get-LightweightProcessMap
            $now = Get-Date

            while ($recentStarts.Count -gt 0 -and (($now - $recentStarts.Peek()).TotalSeconds -gt $burstWindowSec)) {
                [void]$recentStarts.Dequeue()
            }

            foreach ($pidKey in $current.Keys) {
                $procItem = $current[$pidKey]
                $targetStr = if (-not [string]::IsNullOrWhiteSpace($procItem.Path)) { $procItem.Path } else { ($procItem.Name + ' (PID ' + $procItem.Pid + ')') }

                if (-not $known.ContainsKey($pidKey)) {
                    $recentStarts.Enqueue($now)
                    $startDetails = "Process=" + $procItem.Name + " PID=" + $procItem.Pid + " MemMB=" + $procItem.MemMb + " CPU_s=" + $procItem.CpuSec + " started."
                    Write-MmoRecord -Level 'INFO' -Source 'ProcessStart' -Target $targetStr -Details $startDetails
                    Write-ActionStatus ("[REAL LOG - START] " + $startDetails) Green

                    $isSuspicious = Test-SuspiciousPath -Path $procItem.Path
                    $isBurst = ($recentStarts.Count -ge $burstThreshold)
                    if ($isSuspicious -or $isBurst) {
                        $reasons = @()
                        if ($isSuspicious) { $reasons += 'SuspiciousPath' }
                        if ($isBurst) { $reasons += ("IntensiveBurst=" + $recentStarts.Count + "_in_" + $burstWindowSec + "s") }
                        $alertDetails = "Process=" + $procItem.Name + " PID=" + $procItem.Pid + " Warning=" + ($reasons -join '; ')
                        Write-MmoRecord -Level 'ALERT' -Source 'ProcessWarning' -Target $targetStr -Details $alertDetails -IsAlert
                        Write-ActionStatus ("[ALERT -> Alert Folder] " + $alertDetails) Red

                        Send-MmoApiAlert -TextMessage ("🚨 <b>MMO Alert</b>`nHost: <code>$env:COMPUTERNAME</code>`nTarget: <code>$targetStr</code>`nDetails: <code>$alertDetails</code>") -Payload @{
                            product   = 'MMO'
                            level     = 'ALERT'
                            timestamp = ($now.ToString('yyyy-MM-dd HH:mm:ss'))
                            host      = $env:COMPUTERNAME
                            target    = $targetStr
                            details   = $alertDetails
                        }
                    }
                }

                # High resource load check (High RAM or High CPU usage)
                $loadReasons = @()
                if ($procItem.MemMb -ge $highMemMb)  { $loadReasons += ("HighMemoryMB=" + $procItem.MemMb) }
                if ($procItem.CpuSec -ge $highCpuSec) { $loadReasons += ("HighCpuSec=" + $procItem.CpuSec) }

                if ($loadReasons.Count -gt 0 -and -not $alertedHighLoad.ContainsKey($pidKey)) {
                    $alertedHighLoad[$pidKey] = $true
                    $loadDetails = "Process=" + $procItem.Name + " PID=" + $procItem.Pid + " HighLoadWarning=" + ($loadReasons -join '; ')
                    Write-MmoRecord -Level 'WARNING' -Source 'HighResourceLoad' -Target $targetStr -Details $loadDetails -IsAlert
                    Write-ActionStatus ("[HIGH LOAD WARNING -> Alert Folder] " + $loadDetails) Yellow

                    Send-MmoApiAlert -TextMessage ("⚠️ <b>MMO High Load Warning</b>`nHost: <code>$env:COMPUTERNAME</code>`nTarget: <code>$targetStr</code>`nDetails: <code>$loadDetails</code>") -Payload @{
                        product   = 'MMO'
                        level     = 'WARNING'
                        timestamp = ($now.ToString('yyyy-MM-dd HH:mm:ss'))
                        host      = $env:COMPUTERNAME
                        target    = $targetStr
                        details   = $loadDetails
                    }
                }
            }

            foreach ($oldPid in $known.Keys) {
                if (-not $current.ContainsKey($oldPid)) {
                    $oldItem = $known[$oldPid]
                    $targetStr = if (-not [string]::IsNullOrWhiteSpace($oldItem.Path)) { $oldItem.Path } else { ($oldItem.Name + ' (PID ' + $oldItem.Pid + ')') }
                    $exitDetails = "Process=" + $oldItem.Name + " PID=" + $oldItem.Pid + " exited."
                    Write-MmoRecord -Level 'INFO' -Source 'ProcessStop' -Target $targetStr -Details $exitDetails
                    Write-ActionStatus ("[REAL LOG - EXIT] " + $exitDetails) DarkGray
                    if ($alertedHighLoad.ContainsKey($oldPid)) { [void]$alertedHighLoad.Remove($oldPid) }
                }
            }

            $known = $current
            if ($Once) { break }
        } while ($true)
    }
    finally {
        Write-MmoRecord -Level 'INFO' -Source 'Monitor' -Target 'System' -Details 'Process monitoring stopped.'
        Write-ActionStatus "تم إيقاف المراقبة وحفظ السجل / Monitoring stopped." Yellow
    }
}

function Show-MmoMenu {
    while ($true) {
        Write-Host ''
        Write-Host '=== MMO — Mono Monitor Defender ===' -ForegroundColor Cyan
        Write-Host ("المسار / Root: {0} | الوضع / Mode: {1} | API: {2}" -f $script:RootPath, $script:Config.Mode, $script:Config.Api.Enabled)
        Write-Host '[1] بدء المراقبة / Start monitoring'
        Write-Host '[2] فتح مجلد السجلات / Open logs folder'
        Write-Host '[3] فتح مجلد التنبيهات / Open Alert folder'
        Write-Host '[4] عرض الإعدادات الحالية / Show current configuration'
        Write-Host '[5] أخذ لقطة فورية للعمليات / Start Take Snapshot Now (CSV)'
        Write-Host '[6] إعداد API والتنبيهات / Configure API & Alerts'
        Write-Host '[7] تشغيل الإعداد الأولي (4 خطوات) / Run 4-Step Setup'
        Write-Host '[8] إنهاء جميع العمليات الخاصة بالبرنامج السابق / Stop previous monitor processes'
        Write-Host '[9] حذف ملفات الكونفج والإعداد / Delete config & setup files'
        Write-Host '[0] خروج / Exit'
        $choice = Read-Host 'اختر خيارًا / Select an option'

        switch ($choice) {
            '1' { Start-MmoMonitoring }
            '2' {
                if (-not (Test-Path -LiteralPath $script:LogsPath)) { New-Item -ItemType Directory -Path $script:LogsPath -Force | Out-Null }
                Write-ActionStatus ("فتح مجلد السجلات / Opening logs folder: " + $script:LogsPath) Cyan
                Start-Process -FilePath $script:LogsPath
            }
            '3' {
                if (-not (Test-Path -LiteralPath $script:AlertPath)) { New-Item -ItemType Directory -Path $script:AlertPath -Force | Out-Null }
                Write-ActionStatus ("فتح مجلد التنبيهات / Opening Alert folder: " + $script:AlertPath) Cyan
                Start-Process -FilePath $script:AlertPath
            }
            '4' {
                Write-ActionStatus "عرض الإعدادات الحالية / Current configuration:" Cyan
                $script:Config | ConvertTo-Json -Depth 8 | Write-Host
            }
            '5' { Export-ProcessSnapshotNow }
            '6' { Configure-MmoApi }
            '7' { Run-FourStepSetup }
            '8' { Stop-OldMonitorProcesses }
            '9' {
                Remove-ConfigAndSetupFiles
                if ($null -eq $script:Config) {
                    Run-FourStepSetup
                }
            }
            '0' {
                Write-ActionStatus "خروج من البرنامج / Exiting MMO..." Gray
                return
            }
            default { Write-Host 'خيار غير صحيح / Invalid option.' -ForegroundColor Yellow }
        }
    }
}

try {
    Write-ActionStatus "[1/4] التحقق من مجلدات العمل (logs / Alert / errors) / Step 1: Checking folders..." Cyan
    foreach ($dir in @($script:LogsPath, $script:ErrorsPath, $script:AlertPath)) {
        if (-not (Test-Path -LiteralPath $dir)) {
            New-Item -ItemType Directory -Path $dir -Force | Out-Null
            Write-ActionStatus ("تم إنشاء المجلد / Created folder: " + $dir) Green
        }
    }

    Write-ActionStatus "[2/4] فحص ملف التكوين config.json / Step 2: Checking config.json..." Cyan
    if (Test-Path -LiteralPath $script:ConfigPath) {
        $script:Config = Repair-ConfigSchema (Get-Content -LiteralPath $script:ConfigPath -Raw -Encoding UTF8 | ConvertFrom-Json)
        Write-ActionStatus "ملف config.json موجود وتم التحقق منه / config.json verified." Green
    }
    else {
        $script:Config = New-DefaultConfig
        Write-ActionStatus "ملف config.json غير موجود؛ سيتم إنشاؤه / config.json missing; creating..." Yellow
    }

    Write-ActionStatus "[3/4] فحص التوثيق والشهادة والإعداد / Step 3: Checking setup, cert & docs..." Cyan
    $needsSetup = (-not (Test-Path -LiteralPath $script:ConfigPath)) -or
                  (-not [bool]$script:Config.SetupCompleted) -or
                  (-not (Test-Path -LiteralPath $script:DocsPath)) -or
                  ([string]::IsNullOrWhiteSpace([string]$script:Config.Certificate.Thumbprint))

    if ($needsSetup) {
        Run-FourStepSetup
    }
    else {
        Write-ActionStatus "الإعداد والشهادة والتوثيق مكتملون / Setup, certificate & docs are ready." Green
    }

    Write-ActionStatus "[4/4] تجهيز واجهة التشغيل / Step 4: Preparing runtime mode..." Cyan
    if ($SetupOnly) {
        Write-ActionStatus 'تم التحقق من الإعداد / Setup check completed.' Green
        exit 0
    }

    if ($Once -or $Background) {
        Start-MmoMonitoring
    }
    else {
        Show-MmoMenu
    }
}
catch {
    Write-MmoError -Source 'Application' -Target 'Startup' -Details $_.Exception.Message
    Write-ActionStatus ("حدث خطأ أثناء التشغيل / Startup error: " + $_.Exception.Message) Red
}
