@echo off
title ApexDrive F1 - Install ViGEmBus Virtual Gamepad Driver
echo ========================================================
echo   ApexDrive F1 - Installing ViGEmBus Virtual Gamepad Driver
echo ========================================================
echo.
echo Windows will show a User Account Control (UAC) prompt asking:
echo "Do you want to allow this app to make changes to your device?"
echo.
echo -> Please click [YES] and follow the wizard (Next - Install - Finish).
echo.

if exist "%~dp0ViGEmBusSetup_x64.msi" (
    msiexec /i "%~dp0ViGEmBusSetup_x64.msi"
) else if exist "%~dp0windows_hub\hub\vgamepad\win\vigem\install\x64\ViGEmBusSetup_x64.msi" (
    msiexec /i "%~dp0windows_hub\hub\vgamepad\win\vigem\install\x64\ViGEmBusSetup_x64.msi"
) else (
    echo ERROR: ViGEmBusSetup_x64.msi installer file not found.
    pause
    exit /b 1
)

echo.
echo ========================================================
echo Driver installation process finished!
echo You can now start the Windows Hub using: start_hub.bat
echo ========================================================
pause
