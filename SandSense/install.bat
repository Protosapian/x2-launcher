@echo off
setlocal EnableDelayedExpansion
title X2 Menu for Garry's Mod
if not exist "%~dp0x2menu\addon.json" (
    echo The x2menu folder isn't next to this file. Extract the whole zip first, then run install.bat again.
    pause
    exit /b 1
)

set "STEAM="
set "GMOD="
for /f "tokens=2,*" %%a in ('reg query "HKCU\Software\Valve\Steam" /v SteamPath 2^>nul') do set "STEAM=%%b"
if not defined STEAM goto ask
set "STEAM=%STEAM:/=\%"
call :check "%STEAM%"
for /f "usebackq tokens=1,*" %%a in ("%STEAM%\steamapps\libraryfolders.vdf") do if %%a=="path" call :check %%b

:ask
if not defined GMOD (
    echo Couldn't find Garry's Mod. Drag your GarrysMod folder into this window and press Enter:
    set /p "GMOD="
    if defined GMOD set GMOD=!GMOD:"=!
)
if not exist "!GMOD!\garrysmod\addons" (
    echo There's no garrysmod\addons folder in "!GMOD!".
    pause
    exit /b 1
)

if exist "!GMOD!\garrysmod\addons\x2menu" rmdir /s /q "!GMOD!\garrysmod\addons\x2menu"
xcopy "%~dp0x2menu" "!GMOD!\garrysmod\addons\x2menu\" /e /i /y >nul
if errorlevel 1 (
    echo Couldn't copy the addon. Close Garry's Mod and try again.
    pause
    exit /b 1
)
echo Installed to "!GMOD!\garrysmod\addons\x2menu"
echo Start Garry's Mod, load a map and press Insert.
pause
exit /b 0

:check
if defined GMOD exit /b
set "LIB=%~1"
set "LIB=!LIB:\\=\!"
if exist "!LIB!\steamapps\appmanifest_4000.acf" if exist "!LIB!\steamapps\common\GarrysMod\garrysmod\addons" set "GMOD=!LIB!\steamapps\common\GarrysMod"
exit /b
