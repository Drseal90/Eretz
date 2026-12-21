@echo off
setlocal
cd /d "%~dp0compat\megiddo01" || exit /b 1
if not exist ".godot\global_script_class_cache.cfg" "C:\Godot\Godot_Console.exe" --path . --headless --import || exit /b 1
if not exist "C:\Godot\Godot.exe" (
 echo Missing C:\Godot\Godot.exe
 pause
 exit /b 1
)
start "" "C:\Godot\Godot.exe" --path . --windowed --resolution 1600x900 --disable-vsync --max-fps 100 -- --map=megiddo --settle --quarter --view --cam=48,50 --dist=9 --yaw=0 --tilt=30 --classic --wind=30,35
