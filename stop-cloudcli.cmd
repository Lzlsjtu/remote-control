@echo off
setlocal
rem Stops the CloudCLI server (and any agent processes it started).
set "PORT=3001"
set "PID="
for /f "tokens=5" %%p in ('netstat -ano -p TCP ^| findstr /r /c:":%PORT% .*LISTENING"') do if not defined PID set "PID=%%p"
if not defined PID (
  echo CloudCLI is not running on port %PORT%.
  exit /b 0
)
echo Stopping CloudCLI (PID %PID%)...
taskkill /PID %PID% /T /F
exit /b %ERRORLEVEL%
