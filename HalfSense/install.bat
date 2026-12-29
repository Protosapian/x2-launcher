@echo off
setlocal
title X2 HL2 installer
set "DEST=%LOCALAPPDATA%\X2HL2"

if not exist "%~dp0X2HL2.exe" (
    echo X2HL2.exe isn't next to this file. Extract the whole zip first, then run install.bat again.
    pause
    exit /b 1
)

taskkill /im X2HL2.exe /f >nul 2>&1
timeout /t 1 /nobreak >nul 2>&1
if not exist "%DEST%" mkdir "%DEST%"
copy /y "%~dp0X2HL2.exe" "%DEST%\X2HL2.exe" >nul
if errorlevel 1 (
    echo Couldn't copy the menu to "%DEST%".
    pause
    exit /b 1
)

powershell -NoProfile -Command "$s=(New-Object -ComObject WScript.Shell).CreateShortcut([Environment]::GetFolderPath('Desktop')+'\X2 HL2.lnk'); $s.TargetPath=$env:LOCALAPPDATA+'\X2HL2\X2HL2.exe'; $s.WorkingDirectory=$env:LOCALAPPDATA+'\X2HL2'; $s.Save()"
if errorlevel 1 echo Couldn't make the desktop shortcut. The menu is at "%DEST%\X2HL2.exe"

echo Installed. Opening the menu...
start "" "%DEST%\X2HL2.exe"
timeout /t 3 >nul
