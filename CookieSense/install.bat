@echo off
setlocal EnableDelayedExpansion
title X2 Bakery for Cookie Clicker
if not exist "%~dp0x2menu\main.js" (
    echo The x2menu folder isn't next to this file. Extract the whole zip first, then run install.bat again.
    pause
    exit /b 1
)

set "STEAM="
set "GAME="
for /f "tokens=2,*" %%a in ('reg query "HKCU\Software\Valve\Steam" /v SteamPath 2^>nul') do set "STEAM=%%b"
if not defined STEAM goto ask
set "STEAM=%STEAM:/=\%"
call :check "%STEAM%"
for /f "usebackq tokens=1,*" %%a in ("%STEAM%\steamapps\libraryfolders.vdf") do if %%a=="path" call :check %%b

:ask
if not defined GAME (
    echo Couldn't find Cookie Clicker. Drag your Cookie Clicker folder into this window and press Enter:
    set /p "GAME="
    if defined GAME set GAME=!GAME:"=!
)
if not exist "!GAME!\resources\app\mods\local" (
    echo There's no resources\app\mods\local folder in "!GAME!".
    pause
    exit /b 1
)

if exist "!GAME!\resources\app\mods\local\x2menu" rmdir /s /q "!GAME!\resources\app\mods\local\x2menu"
xcopy "%~dp0x2menu" "!GAME!\resources\app\mods\local\x2menu\" /e /i /y >nul
if errorlevel 1 (
    echo Couldn't copy the mod. Close Cookie Clicker and try again.
    pause
    exit /b 1
)
echo Installed to "!GAME!\resources\app\mods\local\x2menu"
echo Restart Cookie Clicker. The menu opens by itself the first time, after that press Insert or click X2 in the bottom left.
pause
exit /b 0

:check
if defined GAME exit /b
set "LIB=%~1"
set "LIB=!LIB:\\=\!"
if exist "!LIB!\steamapps\appmanifest_1454400.acf" if exist "!LIB!\steamapps\common\Cookie Clicker\resources\app\mods\local" set "GAME=!LIB!\steamapps\common\Cookie Clicker"
exit /b
