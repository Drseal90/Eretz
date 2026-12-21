@echo off
setlocal
cd /d "%~dp0" || exit /b 1
if not exist "C:\Godot\Godot_Console.exe" (
 echo Install Godot 4.7.2 in C:\Godot first.
 exit /b 1
)
"C:\Godot\Godot_Console.exe" --path . --headless --import
exit /b %errorlevel%
