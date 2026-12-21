@echo off
setlocal
cd /d "%~dp0" || exit /b 1
if not exist ".godot\global_script_class_cache.cfg" call "%~dp0IMPORT-Znakomstvo.cmd" || exit /b 1
if not exist "C:\Godot\Godot.exe" (
 echo Missing C:\Godot\Godot.exe
 pause
 exit /b 1
)
start "" "C:\Godot\Godot.exe" --path . --windowed --resolution 1920x1080 -- --sea-stand --nature --view --iso --cam=49,68 --dist=30 --yaw=-42 --tilt=38 --quarter --weather=calm --ship82 --wake84
