@echo off
title ApexDrive — Universal PC Controller Hub
echo ========================================================
echo   ApexDrive Universal PC Controller Hub
echo ========================================================
echo.

set PYTHON_CMD=python
python --version >nul 2>&1
if %ERRORLEVEL% NEQ 0 (
    if exist "%LOCALAPPDATA%\Programs\Python\Python312\python.exe" (
        set PYTHON_CMD="%LOCALAPPDATA%\Programs\Python\Python312\python.exe"
    ) else if exist "%LOCALAPPDATA%\Programs\Python\Python311\python.exe" (
        set PYTHON_CMD="%LOCALAPPDATA%\Programs\Python\Python311\python.exe"
    )
)

%PYTHON_CMD% --version >nul 2>&1
if %ERRORLEVEL% EQU 0 (
    cd /d "%~dp0windows_hub"
    %PYTHON_CMD% hub\main.py %*
) else (
    if exist "%~dp0ApexDrive.exe" (
        echo Launching standalone ApexDrive.exe...
        "%~dp0ApexDrive.exe" %*
    ) else (
        echo ERROR: Python is not installed and ApexDrive.exe was not found.
        echo Please install Python 3.10+ or place ApexDrive.exe next to start_hub.bat.
    )
)
pause
