@echo off
setlocal
cd /d "%~dp0" || exit /b 1
if not exist ".godot\global_script_class_cache.cfg" call "%~dp0IMPORT-Znakomstvo.cmd" || exit /b 1
set "APPDATA=%~dp0runs"
if not exist "%APPDATA%" mkdir "%APPDATA%"
for %%T in (coast80 audit80 isolated80 angles80 weather81 controls82 city80 settlement82 harbor83 water84 hydro85 surge86) do (
 "C:\Godot\Godot_Console.exe" --path . --windowed --resolution 1920x1080 --script res://tests/%%T.gd --quit-after 800 -- --sea-stand --nature --view --cam=42,29 --dist=96 --yaw=-60 --tilt=36 --quarter > "%APPDATA%\%%T.log" 2>&1
 if errorlevel 1 goto failed
 findstr /c:"ERROR:" "%APPDATA%\%%T.log" && goto failed
 findstr /c:"SHORE AND ROUTES VERIFIED" /c:"DONE" /c:"VERIFIED" "%APPDATA%\%%T.log" || goto failed
)
echo %APPDATA%\Godot\app_userdata\ERETZ_HOUSING_87
pause
exit /b 0
:failed
echo Check logs in %APPDATA%
pause
exit /b 1
