@echo off
setlocal
cd /d "%~dp0" || exit /b 1
if not exist ".godot\global_script_class_cache.cfg" call "%~dp0IMPORT-Znakomstvo.cmd" || exit /b 1
if not exist "C:\Godot\Godot.exe" (
 echo Missing C:\Godot\Godot.exe
 pause
 exit /b 1
)
start "" "C:\Godot\Godot.exe" --path . --windowed --resolution 1920x1080 -- --sea-stand --nature --view --cam=85,23 --dist=34 --yaw=71 --tilt=39 --quarter
