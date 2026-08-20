@echo off
REM Launcher: always invokes set_github_pat.ps1 which auto-detects
REM whether a PAT is already set and pushes accordingly.
REM Pure ASCII to avoid Windows cmd encoding issues.
setlocal
set PS_EXE=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe
set SCRIPT=%~dp0set_github_pat.ps1

if not exist "%PS_EXE%" (
    echo.
    echo ERROR: PowerShell not found at "%PS_EXE%".
    pause
    exit /b 1
)

"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT%"
exit /b %ERRORLEVEL%
