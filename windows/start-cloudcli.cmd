@echo off
setlocal
rem Starts CloudCLI bound to this PC's Tailscale address, so only devices on your tailnet can reach it.
rem   start-cloudcli.cmd        interactive: server output stays in this window
rem   start-cloudcli.cmd /log   unattended: server output goes to logs\cloudcli.log
set "PORT=3001"
rem This script lives in the repo's windows folder; CloudCLI itself and logs are shared at the repo root.
set "ROOT=%~dp0..\
set "APP=%ROOT%cloudcli\node_modules\@cloudcli-ai\cloudcli\dist-server\server\modules\cli\cli.js"
if not exist "%APP%" (
  echo [ERROR] CloudCLI is not installed: %APP%
  exit /b 1
)

netstat -ano -p TCP | findstr /r /c:":%PORT% .*LISTENING" >nul 2>&1
if not errorlevel 1 (
  echo CloudCLI is already running on port %PORT%.
  exit /b 0
)

rem Wait up to about 2 minutes for Tailscale to come up and assign this PC's address.
set "HOST="
for /l %%n in (1,1,40) do (
  if not defined HOST (
    for /f "usebackq delims=" %%i in (`powershell -NoProfile -Command "(Get-NetIPAddress -InterfaceAlias Tailscale -AddressFamily IPv4 -ErrorAction SilentlyContinue).IPAddress"`) do if not defined HOST set "HOST=%%i"
    if not defined HOST ping -n 4 127.0.0.1 >nul
  )
)
if not defined HOST (
  echo [ERROR] Tailscale is not connected on this PC, so its Tailscale address is unknown.
  exit /b 1
)

set "HOST=%HOST%"
set "SERVER_PORT=%PORT%"

if /i "%~1"=="/log" (
  if not exist "%ROOT%logs" mkdir "%ROOT%logs"
  node "%APP%" > "%ROOT%logs\cloudcli.log" 2>&1
) else (
  echo CloudCLI is starting at http://%HOST%:%PORT%
  echo Keep this window open while you need it. Close it or run stop-cloudcli.cmd to stop.
  echo.
  node "%APP%"
  if errorlevel 1 pause
)
exit /b %ERRORLEVEL%
