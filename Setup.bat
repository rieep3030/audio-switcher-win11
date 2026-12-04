@echo off
setlocal

rem Downloads the scripts from GitHub (main branch) to %LOCALAPPDATA%\audio-switcher-win11
rem and runs Install-AudioShortcuts.ps1 to create the desktop shortcuts.

set "DEST=%LOCALAPPDATA%\audio-switcher-win11"
set "BASEURL=https://raw.githubusercontent.com/rieep3030/audio-switcher-win11/main"

echo This will download the following files from GitHub (main branch):
echo   - Set-AudioOutput.ps1
echo   - Install-AudioShortcuts.ps1
echo Destination: %DEST%
echo After downloading, a desktop shortcut is created for each output device.
echo.
choice /c yn /n /m "Download and install? (y/n): "
if errorlevel 2 goto cancel
if not errorlevel 1 goto cancel

echo.
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference = 'Stop'; $files = 'Set-AudioOutput.ps1', 'Install-AudioShortcuts.ps1'; try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12; New-Item -ItemType Directory -Force -Path $env:DEST | Out-Null; foreach ($f in $files) { Write-Host ('Downloading ' + $f + ' ...'); Invoke-WebRequest -UseBasicParsing -Uri ($env:BASEURL + '/' + $f) -OutFile (Join-Path $env:DEST ($f + '.download')) }; foreach ($f in $files) { $out = Join-Path $env:DEST $f; Move-Item -Force -LiteralPath ($out + '.download') -Destination $out }; exit 0 } catch { Write-Host ('Download failed: ' + $_.Exception.Message) -ForegroundColor Red; foreach ($f in $files) { Remove-Item -Force -ErrorAction SilentlyContinue -LiteralPath (Join-Path $env:DEST ($f + '.download')) }; exit 1 }"
if errorlevel 1 goto failed

echo.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%DEST%\Install-AudioShortcuts.ps1"
goto end

:failed
echo Setup aborted. Check your network connection and try again.
goto end

:cancel
echo Cancelled. Nothing was downloaded.

:end
pause
