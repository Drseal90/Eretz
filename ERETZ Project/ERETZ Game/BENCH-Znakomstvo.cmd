@echo off
setlocal
cd /d "%~dp0" || exit /b 1
if not exist ".godot\global_script_class_cache.cfg" call "%~dp0IMPORT-Znakomstvo.cmd" || exit /b 1
set "APPDATA=%~dp0runs"
if not exist "%APPDATA%" mkdir "%APPDATA%"
"C:\Godot\Godot_Console.exe" --path . --windowed --disable-vsync --resolution 1920x1080 --script res://tests/storm89.gd --quit-after 3000 -- --sea-stand --nature --view --cam=42,29 --dist=96 --yaw=-60 --tilt=36 --quarter --surf86  --profile87 > "%APPDATA%\storm89.log" 2>&1
type "%APPDATA%\storm89.log"
pause
