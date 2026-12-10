# MMO - Read-only Windows system inventory
# Collects startup commands, scheduled tasks and services. Makes no system changes.
#Requires -Version 5.1
[CmdletBinding()]
param([string]$OutputDirectory = (Join-Path (Split-Path -Parent $PSScriptRoot) 'reports'))

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Export-Inventory {
    param([Parameter(Mandatory)][string]$Name, [Parameter(Mandatory)][object[]]$Rows)
    $path = Join-Path $OutputDirectory ($Name + '.csv')
    $Rows | Export-Csv -LiteralPath $path -NoTypeInformation -Encoding UTF8
    Write-Host ("Saved {0} record(s): {1}" -f $Rows.Count, $path)
}

try {
    if (-not (Test-Path -LiteralPath $OutputDirectory)) {
        New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
    }
    $startup = @(Get-CimInstance Win32_StartupCommand | Select-Object Name, Command, Location, User)
    $tasks = @(Get-ScheduledTask | ForEach-Object {
        [pscustomobject]@{
            TaskName = $_.TaskName
            TaskPath = $_.TaskPath
            State = [string]$_.State
            Actions = (($_.Actions | ForEach-Object { "$($_.Execute) $($_.Arguments)" }) -join ' | ')
        }
    })
    $services = @(Get-CimInstance Win32_Service | Select-Object Name, DisplayName, State, StartMode, StartName, PathName)

    Export-Inventory -Name 'startup-inventory' -Rows $startup
    Export-Inventory -Name 'scheduled-task-inventory' -Rows $tasks
    Export-Inventory -Name 'service-inventory' -Rows $services
    Write-Host 'Read-only audit completed. No system settings were changed.' -ForegroundColor Green
}
catch {
    Write-Error ("Read-only audit failed: " + $_.Exception.Message)
    exit 1
}
