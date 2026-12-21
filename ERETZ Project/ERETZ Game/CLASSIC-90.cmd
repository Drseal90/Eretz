@echo off
setlocal
cd /d "%~dp0compat\classic90" || exit /b 1
if not exist ".godot\global_script_class_cache.cfg" call "IMPORT-Znakomstvo.cmd" || exit /b 1
if not exist "C:\Godot\Godot.exe" (
 echo Missing C:\Godot\Godot.exe
 pause
 exit /b 1
)
start "" "C:\Godot\Godot.exe" --path . --windowed --resolution 1600x900 --disable-vsync --max-fps 100 -- --sea-stand --nature --view --quarter --weather=rain --continue115
