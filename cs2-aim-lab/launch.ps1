# CS2 AIM LAB launcher: opens the app in its own Edge/Chrome window (app mode, offline).
# Stats and settings are stored in a separate local browser profile:
#   %LOCALAPPDATA%\CS2AimLab\BrowserProfile
$ErrorActionPreference = 'Stop'

$index = Join-Path $PSScriptRoot 'app\index.html'
if (-not (Test-Path $index)) { Write-Host "app\index.html not found next to launch.ps1"; exit 1 }
$url = ([System.Uri]$index).AbsoluteUri
$profileDir = Join-Path $env:LOCALAPPDATA 'CS2AimLab\BrowserProfile'
New-Item -ItemType Directory -Force -Path $profileDir | Out-Null

$candidates = @(
  "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe",
  "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe",
  "$env:LOCALAPPDATA\Microsoft\Edge\Application\msedge.exe",
  "$env:ProgramFiles\Google\Chrome\Application\chrome.exe",
  "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe",
  "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe"
)
$browser = $candidates | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
if (-not $browser) {
  Add-Type -AssemblyName PresentationFramework
  [System.Windows.MessageBox]::Show('Microsoft Edge or Google Chrome is required to run CS2 AIM LAB.', 'CS2 AIM LAB') | Out-Null
  exit 1
}

$browserArgs = @(
  "--app=$url",
  "--user-data-dir=`"$profileDir`"",
  '--no-first-run',
  '--no-default-browser-check',
  '--disable-features=Translate',
  '--window-size=1920,1080',
  '--start-maximized'
)
Start-Process -FilePath $browser -ArgumentList $browserArgs
