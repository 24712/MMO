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

$script:AppName = 'MMO — Mono Monitor Defender'
$script:AppVersion = [version]'1.0.0'
$script:AppTag = 'beta'
$script:FullVersion = "v$($script:AppVersion)-$($script:AppTag)"
$script:TargetRoot = 'C:\MMO'
$script:TargetScript = Join-Path $script:TargetRoot 'MMO.ps1'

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

# Version-aware deployment: MMO always runs from C:\MMO\MMO.ps1.
if (-not [string]::IsNullOrWhiteSpace($script:CurrentScriptPath) -and (Test-Path -LiteralPath $script:CurrentScriptPath) -and -not $Relocated) {
    $currentFullPath = [System.IO.Path]::GetFullPath($script:CurrentScriptPath)
    $targetFullPath = [System.IO.Path]::GetFullPath($script:TargetScript)
    if (-not $currentFullPath.Equals($targetFullPath, [StringComparison]::OrdinalIgnoreCase)) {
        if (-not (Test-Path -LiteralPath $script:TargetRoot)) { New-Item -ItemType Directory -Path $script:TargetRoot -Force | Out-Null }
        $targetVersion = [version]'0.0.0'
        if (Test-Path -LiteralPath $script:TargetScript) {
            $targetText = Get-Content -LiteralPath $script:TargetScript -Raw -Encoding UTF8
            if ($targetText -match '\$script:AppVersion\s*=\s*\[version\]\s*[''"]([0-9]+\.[0-9]+\.[0-9]+)[''"]') { $targetVersion = [version]$Matches[1] }
        }
        if (-not (Test-Path -LiteralPath $script:TargetScript) -or $script:AppVersion -gt $targetVersion) {
            Copy-Item -LiteralPath $script:CurrentScriptPath -Destination $script:TargetScript -Force
            Write-ActionStatus "تم نشر النسخة $($script:FullVersion) في C:\MMO\MMO.ps1 / Deployed current version." Green
        } else {
            Write-ActionStatus "نسخة C:\MMO هي الأحدث أو مساوية؛ لن يتم استبدالها / Existing target is newer or equal." Cyan
        }
        $hostExe = (Get-Process -Id $PID).Path
        if ([string]::IsNullOrWhiteSpace($hostExe)) { $hostExe = 'powershell.exe' }
        $forwardArgs = @('-NoProfile','-ExecutionPolicy','Bypass','-File',$script:TargetScript,'-Relocated')
        if ($SetupOnly) { $forwardArgs += '-SetupOnly' }
        if ($Once) { $forwardArgs += '-Once' }
        if ($Background) { $forwardArgs += '-Background' }
        Start-Process -FilePath $hostExe -ArgumentList $forwardArgs -WorkingDirectory $script:TargetRoot
        exit 0
    }
}

$script:RootPath       = $script:TargetRoot
$script:ConfigPath     = Join-Path $script:RootPath 'config.json'
$script:LogsPath       = Join-Path $script:RootPath 'logs'
$script:ErrorsPath     = Join-Path $script:RootPath 'errors'
$script:AlertPath      = Join-Path $script:RootPath 'Alert'
$script:ListsPath      = Join-Path $script:RootPath 'lists'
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

function Initialize-MmoLogStructures {
    $dateStamp = Get-Date -Format 'yyyy-MM-dd'
    $headerLine = @('Timestamp','Level','Source','"Target"','"Details"') -join ([char]9)
    $targets = @(
        @{ Dir = $script:LogsPath; File = "events_$dateStamp.tsv" },
        @{ Dir = $script:AlertPath; File = "alert_$dateStamp.tsv" },
        @{ Dir = $script:ErrorsPath; File = "error_$dateStamp.tsv" }
    )
    foreach ($item in $targets) {
        if (-not (Test-Path -LiteralPath $item.Dir)) { New-Item -ItemType Directory -Path $item.Dir -Force | Out-Null }
        $fullPath = Join-Path $item.Dir $item.File
        if (-not (Test-Path -LiteralPath $fullPath)) { Set-Content -LiteralPath $fullPath -Value $headerLine -Encoding UTF8 }
    }
    if (-not (Test-Path -LiteralPath $script:ListsPath)) { New-Item -ItemType Directory -Path $script:ListsPath -Force | Out-Null }
}

function Write-MmoRecord {
    param(
        [ValidateSet('INFO','WARNING','ALERT','CRITICAL','ERROR')]
        [string]$Level,[string]$Source,[string]$Target,[string]$Details,
        [switch]$IsError,[switch]$IsAlert
    )
    Initialize-MmoLogStructures
    $dateStamp = Get-Date -Format 'yyyy-MM-dd'
    if ($IsError -or $Level -eq 'ERROR') {
        $file = Join-Path $script:ErrorsPath "error_$dateStamp.tsv"
    } elseif ($IsAlert -or $Level -in @('WARNING','ALERT','CRITICAL')) {
        $file = Join-Path $script:AlertPath "alert_$dateStamp.tsv"
    } else {
        $file = Join-Path $script:LogsPath "events_$dateStamp.tsv"
    }
    $line = @(
        (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'),$Level,
        (Write-TsvField $Source),(Write-TsvField $Target),(Write-TsvField $Details)
    ) -join ([char]9)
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
            AllowlistPaths   = @()
            BlocklistPaths   = @()
            AllowlistHashes  = @()
            BlocklistHashes  = @()
            AllowlistIPs     = @()
            BlocklistIPs     = @()
            AllowlistDomains = @()
            BlocklistDomains = @()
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
            InteractiveFreezeEnabled  = $false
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
                disable_notification = $false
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

function Get-FileSha256Safe {
    param([string]$FilePath)
    if ([string]::IsNullOrWhiteSpace($FilePath) -or -not (Test-Path -LiteralPath $FilePath -PathType Leaf)) { return '' }
    try { return (Get-FileHash -LiteralPath $FilePath -Algorithm SHA256 -ErrorAction Stop).Hash.ToLowerInvariant() }
    catch { return '' }
}

function Test-ProcessLists {
    param([string]$ProcessName,[string]$ExecutablePath)
    $name = [System.IO.Path]::GetFileNameWithoutExtension([string]$ProcessName)
    $path = [string]$ExecutablePath
    foreach ($item in @($script:Config.Lists.AllowlistPaths)) {
        if (-not [string]::IsNullOrWhiteSpace([string]$item) -and ($name -ieq [string]$item -or $path.IndexOf([string]$item,[StringComparison]::OrdinalIgnoreCase) -ge 0)) { return 'WHITELISTED' }
    }
    foreach ($item in @($script:Config.Lists.BlocklistPaths)) {
        if (-not [string]::IsNullOrWhiteSpace([string]$item) -and ($name -ieq [string]$item -or $path.IndexOf([string]$item,[StringComparison]::OrdinalIgnoreCase) -ge 0)) { return 'BLOCKLISTED' }
    }
    $hash = Get-FileSha256Safe -FilePath $path
    if ($hash -and (@($script:Config.Lists.AllowlistHashes) -contains $hash)) { return 'WHITELISTED_HASH' }
    if ($hash -and (@($script:Config.Lists.BlocklistHashes) -contains $hash)) { return 'BLOCKLISTED_HASH' }
    return 'NEUTRAL'
}

function Export-ProcessSnapshotNow {
    Write-ActionStatus "جاري أخذ لقطة فورية للعمليات بصيغة TSV / Taking process snapshot (TSV)..." Cyan
    Initialize-MmoLogStructures
    $cimMap = @{}
    foreach ($c in @(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue)) { $cimMap[[int]$c.ProcessId] = $c }
    $rows = foreach ($p in @(Get-Process -ErrorAction SilentlyContinue)) {
        $pidVal = [int]$p.Id
        $cim = if ($cimMap.ContainsKey($pidVal)) { $cimMap[$pidVal] } else { $null }
        $pathVal = if ($cim -and $cim.ExecutablePath) { [string]$cim.ExecutablePath } else { 'N/A' }
        $cmdVal = if ($cim -and $cim.CommandLine) { ([string]$cim.CommandLine -replace '[\r\n\t]+',' ') } else { 'N/A' }
        [PSCustomObject]@{
            ProcessId = $pidVal
            ParentProcessId = if ($cim) { [int]$cim.ParentProcessId } else { 'N/A' }
            Name = [string]$p.ProcessName
            SessionId = if ($cim) { [int]$cim.SessionId } else { 'N/A' }
            WorkingSet64 = [int64]$p.WorkingSet64
            ExecutablePath = $pathVal
            CommandLine = $cmdVal
            ListStatus = Test-ProcessLists -ProcessName $p.ProcessName -ExecutablePath $pathVal
            SuspiciousPath = Test-SuspiciousPath -Path $pathVal
        }
    }
    $outTsv = Join-Path $script:LogsPath ('Snapshot_Processes_' + (Get-Date -Format 'yyyy-MM-dd_HH-mm-ss') + '.tsv')
    $tempTsv = $outTsv + '.tmp'
    try {
        @($rows) | Export-Csv -LiteralPath $tempTsv -Delimiter ([char]9) -NoTypeInformation -Encoding UTF8
        Move-Item -LiteralPath $tempTsv -Destination $outTsv -Force
        $rowCount = @($rows).Count
        Write-MmoRecord -Level 'INFO' -Source 'SnapshotTSV' -Target $outTsv -Details ("Exported TSV process count: " + $rowCount)
        Write-ActionStatus ("تم حفظ اللقطة بصيغة TSV (" + $rowCount + " عملية) / Snapshot saved: " + $outTsv) Green
    } catch {
        if (Test-Path -LiteralPath $tempTsv) { Remove-Item -LiteralPath $tempTsv -Force -ErrorAction SilentlyContinue }
        Write-MmoError -Source 'SnapshotTSV' -Target $outTsv -Details $_.Exception.Message
        throw
    }
}



function Get-LightweightProcessMap {
    $cimMap = @{}
    foreach ($c in @(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue)) { $cimMap[[int]$c.ProcessId] = $c }
    $map = @{}
    foreach ($p in @(Get-Process -ErrorAction SilentlyContinue)) {
        $pidVal = [int]$p.Id
        $cim = if ($cimMap.ContainsKey($pidVal)) { $cimMap[$pidVal] } else { $null }
        $path = if ($cim -and $cim.ExecutablePath) { [string]$cim.ExecutablePath } else { '' }
        $commandLine = if ($cim -and $cim.CommandLine) { ([string]$cim.CommandLine -replace '[\r\n\t]+',' ') } else { '' }
        $owner = 'N/A'
        if ($cim) {
            try {
                $ownerInfo = Invoke-CimMethod -InputObject $cim -MethodName GetOwner -ErrorAction Stop
                if ($ownerInfo.ReturnValue -eq 0) { $owner = "$($ownerInfo.Domain)\$($ownerInfo.User)" }
            } catch {}
        }
        $cpuSec = 0.0
        $memMb = 0.0
        try { $memMb = [math]::Round(([double]$p.WorkingSet64 / 1MB),2) } catch {}
        try { $cpuSec = [math]::Round([double]$p.CPU,2) } catch {}
        $map[$pidVal] = [PSCustomObject]@{
            Pid=$pidVal; ParentPid=if ($cim) {[int]$cim.ParentProcessId} else {-1}
            SessionId=if ($cim) {[int]$cim.SessionId} else {-1}
            Name=[string]$p.ProcessName; Owner=$owner; Path=$path
            CommandLine=$commandLine; MemMb=$memMb; CpuSec=$cpuSec
        }
    }
    return $map
}




if (-not ('MmoNativeProcessControl' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class MmoNativeProcessControl {
    [DllImport("kernel32.dll", SetLastError=true)] public static extern IntPtr OpenProcess(uint access, bool inherit, int processId);
    [DllImport("ntdll.dll")] public static extern int NtSuspendProcess(IntPtr processHandle);
    [DllImport("ntdll.dll")] public static extern int NtResumeProcess(IntPtr processHandle);
    [DllImport("kernel32.dll", SetLastError=true)] public static extern bool CloseHandle(IntPtr handle);
    public const uint PROCESS_SUSPEND_RESUME = 0x0800;
    public static bool Suspend(int pid) { IntPtr h=OpenProcess(PROCESS_SUSPEND_RESUME,false,pid); if(h==IntPtr.Zero)return false; try{return NtSuspendProcess(h)==0;}finally{CloseHandle(h);} }
    public static bool Resume(int pid) { IntPtr h=OpenProcess(PROCESS_SUSPEND_RESUME,false,pid); if(h==IntPtr.Zero)return false; try{return NtResumeProcess(h)==0;}finally{CloseHandle(h);} }
}
'@
}
function Invoke-MmoLoudAlarm {
    try { [System.Media.SystemSounds]::Hand.Play(); foreach ($tone in @(1400,950,1400,950,1750)) { [Console]::Beep($tone,240) } }
    catch { Write-Host (([char]7).ToString()*3) -NoNewline }
}
function Send-MmoCriticalTelegramAlert {
    param([string]$ProcessName,[int]$TargetPid,[string]$ExecutablePath,[string]$Reason,[string]$Status)
    if (-not $script:Config.Api.Enabled -or $script:Config.Mode -ne 'api') { return }
    if ($script:Config.Api.Provider -ne 'telegram' -or [string]::IsNullOrWhiteSpace($script:Config.Api.TelegramBotToken) -or [string]::IsNullOrWhiteSpace($script:Config.Api.TelegramChatId)) { return }
    try {
        $uri="https://api.telegram.org/bot$($script:Config.Api.TelegramBotToken)/sendMessage"
        $safeName=[System.Net.WebUtility]::HtmlEncode($ProcessName); $safePath=[System.Net.WebUtility]::HtmlEncode($ExecutablePath)
        $safeReason=[System.Net.WebUtility]::HtmlEncode($Reason); $safeStatus=[System.Net.WebUtility]::HtmlEncode($Status)
        $nl=[Environment]::NewLine
        $message="🚨🔔🚨 <b>[MMO CRITICAL SIREN]</b>$nl<b>MMO $($script:FullVersion)</b>$nlHost: <code>$env:COMPUTERNAME</code>$nlProcess: <code>$safeName</code> (PID: <code>$TargetPid</code>)$nlPath: <code>$safePath</code>$nlStatus: <code>$safeStatus</code>$nlReason: <code>$safeReason</code>"
        $body=@{chat_id=$script:Config.Api.TelegramChatId;text=$message;parse_mode='HTML';disable_notification=$false}
        $response=Invoke-RestMethod -Uri $uri -Method Post -Body $body -TimeoutSec 8 -ErrorAction Stop
        if($response.ok -ne $true){throw 'Telegram API did not confirm delivery.'}
    } catch { Write-MmoError -Source 'TelegramCritical' -Target 'TelegramAPI' -Details $_.Exception.Message }
}
function Invoke-MmoFreezeAndDecision {
    param([int]$TargetPid,[string]$ProcessName,[string]$ExecutablePath,[string]$Reason)
    $suspended=$false
    try{$suspended=[MmoNativeProcessControl]::Suspend($TargetPid)}catch{}
    $status=if($suspended){'SUSPENDED'}else{'SUSPEND_FAILED'}
    Invoke-MmoLoudAlarm
    Write-MmoRecord -Level 'CRITICAL' -Source 'ImmediateFreeze' -Target "$ProcessName ($TargetPid)" -Details "Status=$status; Reason=$Reason" -IsAlert
    Write-ActionStatus "MMO CRITICAL: $ProcessName (PID $TargetPid) | $status | $Reason" Red
    Send-MmoCriticalTelegramAlert -ProcessName $ProcessName -TargetPid $TargetPid -ExecutablePath $ExecutablePath -Reason $Reason -Status $status
    if(-not $suspended){Write-ActionStatus "تعذر تجميد العملية؛ لن يتم إنهاؤها تلقائياً / Suspend failed; no automatic termination." Yellow;return}
    $decision=''
    while($decision -notin @('R','P','K','I')){
        $decision=(Read-Host "اختر الإجراء / Choose action: [R] استكمال (Resume) | [P] إبقاء مجمدة (Pause) | [K] إنهاء نهائي (Kill) | [I] تجاهل واستئناف (Ignore)").Trim().ToUpperInvariant()
        if($decision -notin @('R','P','K','I')){Write-Host "اختيار غير صحيح / Invalid choice." -ForegroundColor Yellow}
    }
    switch($decision){
        'R' {$ok=[MmoNativeProcessControl]::Resume($TargetPid);$detail=if($ok){'RESUMED'}else{'RESUME_FAILED'};Write-MmoRecord -Level 'INFO' -Source 'UserDecision' -Target "$ProcessName ($TargetPid)" -Details "User selected R / Resume; result=$detail" -IsAlert;Write-ActionStatus "Resume: $detail" Green}
        'P' {Write-MmoRecord -Level 'WARNING' -Source 'UserDecision' -Target "$ProcessName ($TargetPid)" -Details 'User selected P / Keep process suspended.' -IsAlert;Write-ActionStatus "العملية ما زالت مجمدة / Process remains suspended. PID=$TargetPid" Yellow}
        'K' {try{Stop-Process -Id $TargetPid -Force -ErrorAction Stop;$detail='KILLED'}catch{$detail='KILL_FAILED: '+$_.Exception.Message};Write-MmoRecord -Level 'ALERT' -Source 'UserDecision' -Target "$ProcessName ($TargetPid)" -Details "User selected K / Kill; result=$detail" -IsAlert;Write-ActionStatus "Kill: $detail" Red}
        'I' {$ok=[MmoNativeProcessControl]::Resume($TargetPid);$detail=if($ok){'IGNORED_AND_RESUMED'}else{'IGNORE_RESUME_FAILED'};Write-MmoRecord -Level 'WARNING' -Source 'UserDecision' -Target "$ProcessName ($TargetPid)" -Details "User selected I / Ignore; result=$detail" -IsAlert;Write-ActionStatus "Ignore & Resume: $detail" Cyan}
    }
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
                    $listStatus = Test-ProcessLists -ProcessName $procItem.Name -ExecutablePath $procItem.Path
                    $isSuspicious = Test-SuspiciousPath -Path $procItem.Path
                    $recentStarts.Enqueue($now)
                    $startDetails = "Process=" + $procItem.Name + " PID=" + $procItem.Pid + " PPID=" + $procItem.ParentPid + " Session=" + $procItem.SessionId + " User=" + $procItem.Owner + " MemMB=" + $procItem.MemMb + " CPU_s=" + $procItem.CpuSec + " ListStatus=" + $listStatus + " Cmd=" + $procItem.CommandLine + " started."
                    Write-MmoRecord -Level 'INFO' -Source 'ProcessStart' -Target $targetStr -Details $startDetails
                    Write-ActionStatus ("[REAL LOG - START] " + $startDetails) Green

                    $isBurst = ($recentStarts.Count -ge $burstThreshold)
                    $isWhitelisted = $listStatus -like 'WHITELISTED*'
                    $shouldAlert = (($isSuspicious -or $isBurst) -and -not $isWhitelisted) -or ($listStatus -like 'BLOCKLISTED*')
                    if ($shouldAlert) {
                        $reasons = @()
                        if ($isSuspicious) { $reasons += 'SuspiciousPath' }
                        if ($isBurst) { $reasons += ("IntensiveBurst=" + $recentStarts.Count + "_in_" + $burstWindowSec + "s") }
                        if ($listStatus -like 'BLOCKLISTED*') { $reasons += $listStatus }
                        $alertDetails = "Process=" + $procItem.Name + " PID=" + $procItem.Pid + " Warning=" + ($reasons -join '; ')
                        Write-MmoRecord -Level 'ALERT' -Source 'ProcessWarning' -Target $targetStr -Details $alertDetails -IsAlert
                        Write-ActionStatus ("[ALERT -> Alert Folder] " + $alertDetails) Red

                        $criticalReason = ($reasons -join '; ')
                        if ($isBurst -or ($listStatus -like 'BLOCKLISTED*')) {
                            Invoke-MmoFreezeAndDecision -TargetPid $procItem.Pid -ProcessName $procItem.Name -ExecutablePath $procItem.Path -Reason $criticalReason
                        } else {
                            Send-MmoApiAlert -TextMessage ("🚨 <b>MMO Alert</b>`nHost: <code>$env:COMPUTERNAME</code>`nTarget: <code>$targetStr</code>`nDetails: <code>$alertDetails</code>") -Payload @{
                                product='MMO'; level='ALERT'; timestamp=($now.ToString('yyyy-MM-dd HH:mm:ss'))
                                host=$env:COMPUTERNAME; target=$targetStr; details=$alertDetails
                            }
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

                    Invoke-MmoFreezeAndDecision -TargetPid $procItem.Pid -ProcessName $procItem.Name -ExecutablePath $procItem.Path -Reason ($loadReasons -join '; ')
                }
            }

            foreach ($oldPid in $known.Keys) {
                if (-not $current.ContainsKey($oldPid)) {
                    $oldItem = $known[$oldPid]
                    $targetStr = if (-not [string]::IsNullOrWhiteSpace($oldItem.Path)) { $oldItem.Path } else { ($oldItem.Name + ' (PID ' + $oldItem.Pid + ')') }
                    $exitDetails = "Process=" + $oldItem.Name + " PID=" + $oldItem.Pid + " PPID=" + $oldItem.ParentPid + " Session=" + $oldItem.SessionId + " User=" + $oldItem.Owner + " MemMB=" + $oldItem.MemMb + " CPU_s=" + $oldItem.CpuSec + " Cmd=" + $oldItem.CommandLine + " exited."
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

function Test-MmoApiConnection {
    Write-ActionStatus "اختبار الاتصال بالـ API / Testing API connection..." Cyan
    if (-not $script:Config.Api.Enabled -or $script:Config.Mode -ne 'api') {
        Write-ActionStatus "فعّل وضع API أولاً من إعدادات الربط / Enable API mode first." Yellow
        return
    }
    try {
        if ($script:Config.Api.Provider -eq 'telegram' -and
            -not [string]::IsNullOrWhiteSpace($script:Config.Api.TelegramBotToken) -and
            -not [string]::IsNullOrWhiteSpace($script:Config.Api.TelegramChatId)) {
            $uri = "https://api.telegram.org/bot$($script:Config.Api.TelegramBotToken)/sendMessage"
            $testText = "MMO API Test ($($script:FullVersion))" + [Environment]::NewLine + "Host: $env:COMPUTERNAME" + [Environment]::NewLine + "Time: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
            $body = @{ chat_id=$script:Config.Api.TelegramChatId; text=$testText; disable_notification=$false }
            $response = Invoke-RestMethod -Uri $uri -Method Post -Body $body -TimeoutSec 10 -ErrorAction Stop
            if ($response.ok -ne $true) { throw 'Telegram API returned an unsuccessful response.' }
            Write-MmoRecord -Level 'INFO' -Source 'ApiTest' -Target 'Telegram' -Details 'Telegram API test succeeded.'
        } elseif (-not [string]::IsNullOrWhiteSpace($script:Config.Api.EndpointUrl)) {
            $headers = @{}
            if (-not [string]::IsNullOrWhiteSpace($script:Config.Api.ApiKeyValue)) {
                $headerName = if ([string]::IsNullOrWhiteSpace($script:Config.Api.ApiKeyHeader)) { 'X-API-Key' } else { [string]$script:Config.Api.ApiKeyHeader }
                $headers[$headerName] = [string]$script:Config.Api.ApiKeyValue
            }
            $payload = @{ product=$script:AppName; version=$script:FullVersion; event='API_TEST'; host=$env:COMPUTERNAME; timestamp=(Get-Date -Format 'o') } | ConvertTo-Json -Depth 4
            Invoke-RestMethod -Uri $script:Config.Api.EndpointUrl -Method Post -Headers $headers -ContentType 'application/json' -Body $payload -TimeoutSec 10 -ErrorAction Stop | Out-Null
            Write-MmoRecord -Level 'INFO' -Source 'ApiTest' -Target $script:Config.Api.EndpointUrl -Details 'Webhook API test succeeded.'
        } else { throw 'API provider or credentials are incomplete.' }
        Write-ActionStatus "نجح اختبار API / API test succeeded." Green
    } catch {
        Write-MmoError -Source 'ApiTest' -Target $script:Config.Api.Provider -Details $_.Exception.Message
        Write-ActionStatus ("فشل اختبار API / API test failed: " + $_.Exception.Message) Red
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
        Write-Host '[5] أخذ لقطة فورية للعمليات / Start Take Snapshot Now (TSV)'
        Write-Host '[6] إعداد API والتنبيهات / Configure API & Alerts'
        Write-Host '[7] تشغيل الإعداد الأولي (4 خطوات) / Run 4-Step Setup'
        Write-Host '[8] إنهاء جميع العمليات الخاصة بالبرنامج السابق / Stop previous monitor processes'
        Write-Host '[9] حذف ملفات الكونفج والإعداد / Delete config & setup files'
        Write-Host '[10] فتح مجلد الأخطاء / Open errors folder'
        Write-Host '[11] اختبار API / Test API'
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
            '10' {
                if (-not (Test-Path -LiteralPath $script:ErrorsPath)) { New-Item -ItemType Directory -Path $script:ErrorsPath -Force | Out-Null }
                Start-Process -FilePath $script:ErrorsPath
            }
            '11' { Test-MmoApiConnection }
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
    foreach ($dir in @($script:LogsPath, $script:ErrorsPath, $script:AlertPath, $script:ListsPath)) {
        if (-not (Test-Path -LiteralPath $dir)) {
            New-Item -ItemType Directory -Path $dir -Force | Out-Null
            Write-ActionStatus ("تم إنشاء المجلد / Created folder: " + $dir) Green
        }
    }

    Initialize-MmoLogStructures
    Write-MmoRecord -Level 'INFO' -Source 'Startup' -Target 'MMO' -Details ("Startup " + $script:FullVersion)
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
