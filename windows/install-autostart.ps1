# Registers a sign-in task that starts CloudCLI hidden in the background.
# Run it through install-autostart.cmd (double-click). No administrator rights needed.
$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$script = Join-Path $root 'start-cloudcli.cmd'
$name = 'CloudCLI Remote'
$user = [System.Security.Principal.WindowsIdentity]::GetCurrent().Name

$trigger = New-ScheduledTaskTrigger -AtLogOn -User $user
$settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries `
  -StartWhenAvailable -MultipleInstances IgnoreNew -ExecutionTimeLimit ([TimeSpan]::Zero) `
  -RestartCount 10 -RestartInterval (New-TimeSpan -Minutes 1)
$description = 'Starts CloudCLI (phone access over Tailscale) hidden at sign-in.'

# Preferred: runs in a non-interactive session, so no window appears.
$action = New-ScheduledTaskAction -Execute "$env:SystemRoot\System32\cmd.exe" `
  -Argument "/c `"$script`" /log" -WorkingDirectory $root
$principal = New-ScheduledTaskPrincipal -UserId $user -LogonType S4U -RunLevel Limited
try {
  Register-ScheduledTask -TaskName $name -Action $action -Trigger $trigger -Principal $principal `
    -Settings $settings -Force -Description $description | Out-Null
} catch {
  # Fallback: an ordinary sign-in task. The console window is only hidden after it appears,
  # so a brief flash is possible at sign-in.
  Write-Host "Hidden registration was refused ($($_.Exception.Message)). Using a normal sign-in task instead."
  $action = New-ScheduledTaskAction -Execute "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" `
    -Argument "-NoProfile -WindowStyle Hidden -Command `"& '$script' /log`"" -WorkingDirectory $root
  $principal = New-ScheduledTaskPrincipal -UserId $user -LogonType Interactive -RunLevel Limited
  Register-ScheduledTask -TaskName $name -Action $action -Trigger $trigger -Principal $principal `
    -Settings $settings -Force -Description $description | Out-Null
}

Write-Host "Installed scheduled task '$name'. It runs at every sign-in."
Write-Host 'Start it right now with:  schtasks /run /tn "CloudCLI Remote"'
