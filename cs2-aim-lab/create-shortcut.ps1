# Creates a "CS2 AIM LAB" shortcut on the Desktop.
$target = Join-Path $PSScriptRoot 'launch.ps1'
$lnk = Join-Path ([Environment]::GetFolderPath('Desktop')) 'CS2 AIM LAB.lnk'
$shell = New-Object -ComObject WScript.Shell
$s = $shell.CreateShortcut($lnk)
$s.TargetPath = "$env:WINDIR\System32\WindowsPowerShell\v1.0\powershell.exe"
$s.Arguments = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$target`""
$s.WorkingDirectory = $PSScriptRoot
$edge = "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe"
if (Test-Path $edge) { $s.IconLocation = "$edge,0" }
$s.Save()
Write-Host "Shortcut created: $lnk"
