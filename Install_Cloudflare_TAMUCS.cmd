
@echo off
setlocal
title Texas A^&M - Cloudflare One Client Installation

echo ================================================
echo Texas A^&M - Cloudflare One Client Installation
echo ================================================
echo.

set "SCRIPT=%~dp0Install_Cloudflare_TAMUCS.ps1"

if not exist "%SCRIPT%" (
    echo ERROR: PowerShell installation script not found.
    echo Make sure both files are in the same folder.
    pause
    exit /b 1
)

echo Requesting administrative privileges...
echo.

powershell.exe -NoProfile -Command "try { $a = '-NoProfile -ExecutionPolicy RemoteSigned -File ' + [char]34 + $env:SCRIPT + [char]34; $p = Start-Process -FilePath 'powershell.exe' -ArgumentList $a -Verb RunAs -Wait -PassThru -ErrorAction Stop; exit $p.ExitCode } catch { Write-Host $_.Exception.Message -ForegroundColor Red; exit 1 }"

set "RESULT=%ERRORLEVEL%"

echo.
echo ================================================

if "%RESULT%"=="0" (
    echo SUCCESS: Cloudflare One Client installed.
) else if "%RESULT%"=="3010" (
    echo SUCCESS: Installation complete.
    echo Please restart your computer.
) else if "%RESULT%"=="1641" (
    echo SUCCESS: Installation complete.
    echo Windows restart initiated.
) else (
    echo ERROR: Installation unsuccessful.
    echo Error code: %RESULT%
    echo Please contact Technology Services for assistance.
    echo https://u.tamu.edu/cloudflare
)

echo ================================================
echo.

pause
exit /b %RESULT%
