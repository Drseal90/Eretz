@echo off
setlocal
cd /d "%~dp0" || exit /b 1
if not exist ".godot\global_script_class_cache.cfg" call "%~dp0IMPORT-Znakomstvo.cmd" || exit /b 1
set "display=--fullscreen --max-fps 112"
if /i "%~1"=="uncapped" set "display=--fullscreen"
if /i "%~1"=="1080p" set "display=--windowed --resolution 1920x1080"
set "runtime=%~dp0windows_release_x86_64.exe"
set "options=--rendering-method mobile %display% --disable-vsync -- --sea-stand --nature --view --quarter --weather=rain"
if exist "%runtime%" (
 start "" "%runtime%" %options%
 exit /b 0
)
if not exist "C:\Godot\Godot.exe" (
 echo Missing Godot 4.7.2 runtime
 pause
 exit /b 1
)
start "" "C:\Godot\Godot.exe" --path . %options%
