@echo off
setlocal
cd /d "%~dp0" || exit /b 1
if not exist ".godot\global_script_class_cache.cfg" call "%~dp0IMPORT-Znakomstvo.cmd" || exit /b 1
set "APPDATA=%~dp0runs"
if not exist "%APPDATA%" mkdir "%APPDATA%"
"C:\Godot\Godot_Console.exe" --path . --windowed --disable-vsync --resolution 1920x1080 --script res://tests/bench87.gd --quit-after 2550 -- --sea-stand --nature --view --cam=42,29 --dist=96 --yaw=-60 --tilt=36 --quarter --surf86 --day87 --dump87 --profile87 > "%APPDATA%\bench87.log" 2>&1
type "%APPDATA%\bench87.log"
pause
