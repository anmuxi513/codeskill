@echo off
rem aadmin prod package builder (works around PowerShell execution policy)
setlocal
set "PS=powershell.exe"
where pwsh.exe >nul 2>nul && set "PS=pwsh.exe"
"%PS%" -NoProfile -ExecutionPolicy Bypass -File "%~dp0build-prod.ps1" %*
exit /b %ERRORLEVEL%
