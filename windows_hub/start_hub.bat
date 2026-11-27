@echo off
:: ApexDrive - Start Universal PC Controller Hub
echo ==========================================
echo   ApexDrive Universal PC Controller Hub
echo ==========================================
echo.

:: Check Python
set PYTHON_CMD=python
python --version >nul 2>&1
if errorlevel 1 (
    if exist "%LOCALAPPDATA%\Programs\Python\Python312\python.exe" (
        set PYTHON_CMD="%LOCALAPPDATA%\Programs\Python\Python312\python.exe"
    ) else if exist "%LOCALAPPDATA%\Programs\Python\Python311\python.exe" (
        set PYTHON_CMD="%LOCALAPPDATA%\Programs\Python\Python311\python.exe"
    )
)

%PYTHON_CMD% --version >nul 2>&1
if errorlevel 1 (
    if exist "%~dp0..\ApexDrive.exe" (
        echo Launching standalone ApexDrive.exe...
        "%~dp0..\ApexDrive.exe" %*
        pause
        exit /b 0
    )
    echo ERROR: Python not found and ApexDrive.exe missing.
    pause
    exit /b 1
)

:: Install dependencies
%PYTHON_CMD% -m pip install -r requirements.txt --quiet

echo Starting hub on ws://0.0.0.0:9731
echo Press Ctrl+C to stop.
echo.
%PYTHON_CMD% hub\main.py %*
pause
