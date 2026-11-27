@echo off
echo ========================================================
echo   Building Compact ApexDrive Release APKs (--split-per-abi)
echo ========================================================
echo.

set FLUTTER_CMD=flutter
where flutter >nul 2>&1
if %ERRORLEVEL% NEQ 0 (
    if exist "%LOCALAPPDATA%\flutter\bin\flutter.bat" (
        set FLUTTER_CMD=%LOCALAPPDATA%\flutter\bin\flutter.bat
    ) else if exist "C:\flutter\bin\flutter.bat" (
        set FLUTTER_CMD=C:\flutter\bin\flutter.bat
    )
)

cd /d "%~dp0mobile"

call %FLUTTER_CMD% build apk --release --split-per-abi --target-platform android-arm64,android-arm

if %ERRORLEVEL% EQU 0 (
    copy /Y "build\app\outputs\flutter-apk\app-arm64-v8a-release.apk" "%~dp0ApexDrive.apk"
    copy /Y "build\app\outputs\flutter-apk\app-armeabi-v7a-release.apk" "%~dp0ApexDrive-armeabi-v7a.apk"
    echo.
    echo ========================================================
    echo   SUCCESS: Compact release APKs ready:
    echo   %~dp0ApexDrive.apk (arm64-v8a - modern Android phones)
    echo   %~dp0ApexDrive-armeabi-v7a.apk (older 32-bit Android phones)
    echo ========================================================
) else (
    echo.
    echo ERROR: Flutter build failed.
)

pause
