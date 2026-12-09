@echo off
setlocal
cd /d "%~dp0"
set PORT=5311
if not "%~1"=="" set PORT=%~1
where flutter >nul 2>nul
if errorlevel 1 (echo Flutter SDK not found on PATH. & pause & exit /b 1)
call flutter pub get
if errorlevel 1 goto fail
call flutter run -d chrome --web-port %PORT% --dart-define=REQVIORA_API_BASE_URL=http://localhost:5264 --dart-define=REQVIORA_LOCAL_DEMO=false
if errorlevel 1 goto fail
exit /b 0
:fail
echo Check the first error above. Port in use? Run this script with another port.
pause
exit /b 1
