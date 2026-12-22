@echo off
setlocal
cd /d "%~dp0"

where powershell >nul 2>nul
if errorlevel 1 (
    echo Windows PowerShell is required.
    pause
    exit /b 1
)

echo Starting REQVIORA Frontend on the isolated development origin.
echo Frontend: https://localhost:3011
echo Backend:  https://localhost:5266
echo Protected demo ports 3001 and 5265 are not used.

if "%~1"=="" (
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\run_frontend_web.ps1"
) else (
    if "%~2"=="" (
        echo Pass both the localhost TLS certificate path and private-key path.
        pause
        exit /b 1
    )
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\run_frontend_web.ps1" -WebTlsCertPath "%~1" -WebTlsCertKeyPath "%~2"
)

if errorlevel 1 goto fail
exit /b 0

:fail
echo Frontend startup failed. Check the first error above.
pause
exit /b 1
