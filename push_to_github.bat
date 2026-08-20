@echo off
REM Launch the PowerShell push script.
REM Pure ASCII to avoid Windows cmd encoding issues.
setlocal
set PS_EXE=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe
set SCRIPT=%~dp0push_to_github.ps1

if not exist "%PS_EXE%" (
    echo.
    echo ERROR: PowerShell not found at "%PS_EXE%".
    echo Please open push_log.txt manually in the same folder after this window closes.
    pause
    exit /b 1
)

"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT%"
exit /b %ERRORLEVEL%
