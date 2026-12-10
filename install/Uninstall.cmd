@echo off
rem Removes the Kafka voice (and puts back the voicepack's Piper Kafka if it was replaced).
rem   Uninstall.cmd -KeepFiles     keeps the install folder
setlocal
set "KTTS_PS=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
if exist "%SystemRoot%\Sysnative\cmd.exe" set "KTTS_PS=%SystemRoot%\Sysnative\WindowsPowerShell\v1.0\powershell.exe"
rem fltmc only works elevated (unlike "net session", it needs no Server service).
"%SystemRoot%\System32\fltmc.exe" >nul 2>&1
if errorlevel 1 (
    rem Not elevated: start an elevated PowerShell running uninstall.ps1 with the same options.
    set "KTTS_SCRIPT=%~dp0uninstall.ps1"
    set "KTTS_ARGS=%*"
    "%KTTS_PS%" -NoProfile -ExecutionPolicy Bypass -Command "$a = '-NoProfile -ExecutionPolicy Bypass -NoExit -File \"' + $env:KTTS_SCRIPT + '\"'; if ($env:KTTS_ARGS) { $a += ' ' + $env:KTTS_ARGS }; Start-Process (Join-Path $PSHOME 'powershell.exe') -Verb RunAs -ArgumentList $a"
    exit /b
)
"%KTTS_PS%" -NoProfile -ExecutionPolicy Bypass -File "%~dp0uninstall.ps1" %*
pause
