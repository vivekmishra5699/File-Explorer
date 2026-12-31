# Installs the Fast Explorer indexer. Windows asks for administrator rights once.
#
# What it does:
#   - copies fx-indexer.exe to C:\Program Files\Fast Explorer, where only administrators can change it
#   - creates the index folder there: administrators can write, only your account can read
#   - adds a scheduled task that runs the indexer when you sign in, and starts it now
#
# tools\uninstall.ps1 undoes all of it.
param([string]$UserSid, [string]$Report)
$ErrorActionPreference = 'Stop'
$source = Join-Path (Split-Path $PSScriptRoot) 'dist\fx-indexer.exe'
$folder = Join-Path ([Environment]::GetFolderPath('ProgramFiles')) 'Fast Explorer'
$data = Join-Path $folder 'data'
$task = 'Fast Explorer indexer'

$me = [Security.Principal.WindowsIdentity]::GetCurrent()
$admin = ([Security.Principal.WindowsPrincipal]$me).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $admin) {
    if (-not (Test-Path $source)) { throw "Build it first: $source is missing." }
    $report = Join-Path $env:TEMP "fast-explorer-install-$PID.txt"
    $call = "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`" -UserSid $($me.User.Value) -Report `"$report`""
    $p = Start-Process powershell.exe -Verb RunAs -ArgumentList $call -WindowStyle Hidden -Wait -PassThru
    if (Test-Path $report) { Get-Content $report; Remove-Item $report }
    exit $p.ExitCode
}

function Say($text) { if ($Report) { Add-Content -Path $Report -Value $text -Encoding UTF8 } else { $text } }
trap { Say "Install failed: $_"; exit 1 }
if (-not $UserSid) { $UserSid = $me.User.Value }

# Stop an older copy. Only the one this script installed is touched.
if (Get-ScheduledTask -TaskName $task -ErrorAction SilentlyContinue) { Stop-ScheduledTask -TaskName $task }
$exe = Join-Path $folder 'fx-indexer.exe'
Get-Process fx-indexer -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $exe } | Stop-Process -Force
Start-Sleep -Milliseconds 500

New-Item -ItemType Directory -Force $folder, $data | Out-Null
Copy-Item $source $exe -Force
& icacls.exe $data /inheritance:r /grant '*S-1-5-18:(OI)(CI)F' '*S-1-5-32-544:(OI)(CI)F' "*${UserSid}:(OI)(CI)RX" /Q | Out-Null
if ($LASTEXITCODE -ne 0) { throw 'the index folder could not be protected' }

$action = New-ScheduledTaskAction -Execute $exe -Argument "--follow `"$data`""
$trigger = New-ScheduledTaskTrigger -AtLogOn
$principal = New-ScheduledTaskPrincipal -UserId 'S-1-5-18' -LogonType ServiceAccount -RunLevel Highest
$settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -Priority 5 `
    -ExecutionTimeLimit ([TimeSpan]::Zero) -RestartCount 3 -RestartInterval (New-TimeSpan -Minutes 1) -MultipleInstances IgnoreNew
Register-ScheduledTask -TaskName $task -Action $action -Trigger $trigger -Principal $principal -Settings $settings `
    -Description 'Keeps the Fast Explorer file name index up to date.' -Force | Out-Null

$before = if (Test-Path "$data\current") { Get-Content "$data\current" -Raw } else { '' }
Start-ScheduledTask -TaskName $task
Say "Installed in $folder."
for ($i = 0; $i -lt 180; $i++) {
    Start-Sleep -Milliseconds 500
    if ((Test-Path "$data\current") -and ($before -or (Get-Content "$data\current" -Raw))) { break }
}
if (Test-Path "$data\indexer.txt") { Get-Content "$data\indexer.txt" -Tail 5 | ForEach-Object { Say $_ } }
if (Test-Path "$data\current") { Say 'The index is ready.' } else { Say 'The index is still being built.' }
exit 0
