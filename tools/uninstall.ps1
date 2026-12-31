# Removes Fast Explorer: both programs, the Start menu entry, the scheduled task and the index files,
# and what it kept for your account: its settings, its start with Windows, and the list of what was
# opened with quick search.
# The change journal that Windows keeps for each drive is left on; other programs may use it.
param([string]$Report)
$ErrorActionPreference = 'Stop'
$folder = Join-Path ([Environment]::GetFolderPath('ProgramFiles')) 'Fast Explorer'
$task = 'Fast Explorer indexer'

function Say($text) { if ($Report) { Add-Content -Path $Report -Value $text -Encoding UTF8 } else { $text } }
# Not as administrator, who may be another account with other settings.
function Remove-Own {
    $run = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
    if (Get-ItemProperty $run -Name 'Fast Explorer' -ErrorAction SilentlyContinue) { Remove-ItemProperty $run -Name 'Fast Explorer' }
    if (Test-Path 'HKCU:\Software\Fast Explorer') { Remove-Item 'HKCU:\Software\Fast Explorer' -Recurse }
    $own = Join-Path $env:LOCALAPPDATA 'Fast Explorer'
    foreach ($name in 'recent.txt', 'recent.txt.new', 'rates.txt', 'rates.txt.new') { if (Test-Path (Join-Path $own $name)) { Remove-Item (Join-Path $own $name) } }
    if ((Test-Path $own) -and -not (Get-ChildItem $own -Force)) { Remove-Item $own }
}
$me = [Security.Principal.WindowsIdentity]::GetCurrent()
$admin = ([Security.Principal.WindowsPrincipal]$me).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $admin) {
    $report = Join-Path $env:TEMP "fast-explorer-uninstall-$PID.txt"
    $call = "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`" -Report `"$report`""
    try { $p = Start-Process powershell.exe -Verb RunAs -ArgumentList $call -WindowStyle Hidden -Wait -PassThru }
    catch { 'The administrator prompt was not accepted. Nothing was changed.'; exit 1 }
    if (Test-Path $report) { Get-Content $report; Remove-Item $report }
    if ($p.ExitCode -eq 0) { Remove-Own }
    exit $p.ExitCode
}

trap { Say "Uninstall failed: $_"; exit 1 }
$window = Join-Path $folder 'fx.exe'
if (Get-Process fx -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $window }) { throw 'Close Fast Explorer first. If it stays in the background, right-click its icon next to the clock and choose Exit.' }
if (Get-ScheduledTask -TaskName $task -ErrorAction SilentlyContinue) {
    Stop-ScheduledTask -TaskName $task
    Unregister-ScheduledTask -TaskName $task -Confirm:$false
}
$exe = Join-Path $folder 'fx-indexer.exe'
Get-Process fx-indexer -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $exe } | Stop-Process -Force
Start-Sleep -Milliseconds 500
$link = Join-Path ([Environment]::GetFolderPath('CommonPrograms')) 'Fast Explorer.lnk'
foreach ($path in $exe, $window, $link, (Join-Path $folder 'data')) { if (Test-Path $path) { Remove-Item $path -Recurse -Force } }
if ((Test-Path $folder) -and -not (Get-ChildItem $folder)) { Remove-Item $folder }
if (-not $Report) { Remove-Own }
Say 'Fast Explorer removed.'
exit 0
