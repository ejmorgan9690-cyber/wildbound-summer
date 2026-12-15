@echo off
title Wildbound: Chronicles of Solara (Summer Engine)
set "PROJ_DIR=%~dp0"
if "%PROJ_DIR:~-1%"=="\" set "PROJ_DIR=%PROJ_DIR:~0,-1%"
set "ENG_EXE="
for /d %%D in ("%LOCALAPPDATA%\Summer\engines\summerengine-*") do (
    if exist "%%D\summerengine.exe" set "ENG_EXE=%%D\summerengine.exe"
)
if "%ENG_EXE%"=="" (
    echo Could not find summerengine.exe in %LOCALAPPDATA%\Summer\engines\
    echo Please install Summer Engine first, then double-click Play_Wildbound.bat again.
    pause
    exit /b 1
)
start "" "%ENG_EXE%" --path "%PROJ_DIR%"
