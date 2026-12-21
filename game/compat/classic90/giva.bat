@echo off
chcp 65001 >nul
rem Запуск карты Гивы с пробным поселением двойным щелчком (сама карта остаётся пустой).
rem Сначала переходим в папку игры, чтобы не передавать движку путь с ивритскими буквами.
cd /d "%~dp0"
if errorlevel 1 goto no_folder
if not exist "C:\Godot\Godot.exe" goto no_godot
if not exist "project.godot" goto no_project

echo Запускаю ERETZ: Гива с пробным поселением. Первые секунды игра проживает 54 месяца...
start "" "C:\Godot\Godot.exe" --path . -- --map=giva_relief --settle --months=54

rem Через несколько секунд проверяем, что игра действительно открылась.
timeout /t 12 /nobreak >nul
tasklist /fi "imagename eq Godot.exe" | find /i "Godot.exe" >nul
if errorlevel 1 goto not_started
exit /b 0

:no_folder
echo ОШИБКА: не удалось перейти в папку игры: %~dp0
goto fail
:no_godot
echo ОШИБКА: не найден движок C:\Godot\Godot.exe
goto fail
:no_project
echo ОШИБКА: в папке нет файла project.godot: %cd%
goto fail
:not_started
echo ОШИБКА: движок запустился и сразу закрылся. Его журнал:
echo ------------------------------------------------------------
type "%APPDATA%\Godot\app_userdata\ERETZ\logs\godot.log"
echo ------------------------------------------------------------
echo Пробую ещё раз, с подробным выводом. Если игра откроется - играйте,
echo а это окно закройте после игры.
"C:\Godot\Godot_Console.exe" --path . -- --map=giva_relief --settle --months=54
goto fail
:fail
echo.
echo Сделайте снимок этого окна и покажите его помощнику.
pause
exit /b 1
