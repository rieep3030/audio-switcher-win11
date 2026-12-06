@echo off
setlocal

rem Removes what Setup.bat installed:
rem   - the folder %LOCALAPPDATA%\audio-switcher-win11
rem   - desktop shortcuts that point to Set-AudioOutput.ps1 in that folder
rem Shortcuts created by a manual installation (pointing to other folders) are not removed.

set "DEST=%LOCALAPPDATA%\audio-switcher-win11"
set "PSFIND=$ErrorActionPreference = 'Stop'; $dir = $env:DEST; $target = Join-Path $dir 'Set-AudioOutput.ps1'; $sh = New-Object -ComObject WScript.Shell; $desk = [Environment]::GetFolderPath('Desktop'); $lnks = @(Get-ChildItem -LiteralPath $desk -Filter '*.lnk' -File | Where-Object { try { $sh.CreateShortcut($_.FullName).Arguments.IndexOf($target, [StringComparison]::OrdinalIgnoreCase) -ge 0 } catch { $false } }); $hasDir = Test-Path -LiteralPath $dir"

powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "try { %PSFIND%; if (-not $hasDir -and $lnks.Count -eq 0) { exit 2 }; Write-Host 'The following items will be deleted:'; if ($hasDir) { Write-Host ('  [Folder]   ' + $dir) }; foreach ($l in $lnks) { Write-Host ('  [Shortcut] ' + $l.FullName) }; exit 0 } catch { Write-Host ('Error: ' + $_.Exception.Message) -ForegroundColor Red; exit 1 }"
if errorlevel 2 goto nothing
if errorlevel 1 goto failed

echo.
choice /c yn /n /m "Delete these items? (y/n): "
if errorlevel 2 goto cancel
if not errorlevel 1 goto cancel

echo.
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "try { %PSFIND%; foreach ($l in $lnks) { Remove-Item -LiteralPath $l.FullName -Force; Write-Host ('Deleted: ' + $l.FullName) }; if ($hasDir) { Remove-Item -LiteralPath $dir -Recurse -Force; Write-Host ('Deleted: ' + $dir) }; Write-Host 'Uninstall complete.' -ForegroundColor Green; exit 0 } catch { Write-Host ('Error: ' + $_.Exception.Message) -ForegroundColor Red; exit 1 }"
if errorlevel 1 goto failed
goto end

:nothing
echo Nothing to uninstall. Neither the folder nor matching shortcuts were found.
echo   Folder: %DEST%
goto end

:failed
echo Uninstall aborted.
goto end

:cancel
echo Cancelled. Nothing was deleted.

:end
pause
