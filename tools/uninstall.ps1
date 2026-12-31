# Removes the Fast Explorer indexer: its scheduled task, its program and the index files.
# The change journal that Windows keeps for each drive is left on; other programs may use it.
param([string]$Report)
$ErrorActionPreference = 'Stop'
$folder = Join-Path ([Environment]::GetFolderPath('ProgramFiles')) 'Fast Explorer'
$task = 'Fast Explorer indexer'

$me = [Security.Principal.WindowsIdentity]::GetCurrent()
$admin = ([Security.Principal.WindowsPrincipal]$me).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $admin) {
    $report = Join-Path $env:TEMP "fast-explorer-uninstall-$PID.txt"
    $call = "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`" -Report `"$report`""
    $p = Start-Process powershell.exe -Verb RunAs -ArgumentList $call -WindowStyle Hidden -Wait -PassThru
    if (Test-Path $report) { Get-Content $report; Remove-Item $report }
    exit $p.ExitCode
}

function Say($text) { if ($Report) { Add-Content -Path $Report -Value $text -Encoding UTF8 } else { $text } }
trap { Say "Uninstall failed: $_"; exit 1 }
if (Get-ScheduledTask -TaskName $task -ErrorAction SilentlyContinue) {
    Stop-ScheduledTask -TaskName $task
    Unregister-ScheduledTask -TaskName $task -Confirm:$false
}
$exe = Join-Path $folder 'fx-indexer.exe'
Get-Process fx-indexer -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $exe } | Stop-Process -Force
Start-Sleep -Milliseconds 500
foreach ($path in $exe, (Join-Path $folder 'data')) { if (Test-Path $path) { Remove-Item $path -Recurse -Force } }
if ((Test-Path $folder) -and -not (Get-ChildItem $folder)) { Remove-Item $folder }
Say 'Fast Explorer indexer removed.'
exit 0
