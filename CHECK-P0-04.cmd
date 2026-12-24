@echo off
setlocal
cd /d "%~dp0" || exit /b 1
powershell.exe -NoLogo -NoProfile -NonInteractive -ExecutionPolicy RemoteSigned -File "%~dp0tools\audit-004.ps1" %*
set "rc=%errorlevel%"
if "%~1"=="" pause
exit /b %rc%
