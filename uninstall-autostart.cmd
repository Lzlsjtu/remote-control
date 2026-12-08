@echo off
rem Removes the sign-in task created by install-autostart.cmd.
schtasks /delete /tn "CloudCLI Remote" /f
pause
