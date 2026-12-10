@echo off
setlocal
cd /d "%~dp0"

set PORT=5310
if not "%~1"=="" set PORT=%~1

where flutter >nul 2>nul
if errorlevel 1 (
    echo Flutter SDK not found on PATH.
    pause
    exit /b 1
)

call flutter pub get
if errorlevel 1 goto fail

echo Starting REQVIORA Frontend...
echo Frontend: http://localhost:%PORT%
echo Backend: http://127.0.0.1:5265

call flutter run -d chrome --web-port %PORT% --dart-define=REQVIORA_API_BASE_URL=http://127.0.0.1:5265 --dart-define=REQVIORA_LOCAL_DEMO=false

if errorlevel 1 goto fail
exit /b 0

:fail
echo Startup failed. Check the error above.
pause
exit /b 1
