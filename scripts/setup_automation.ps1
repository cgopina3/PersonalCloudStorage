# Private Cloud Gateway - Automation Setup
# PowerShell script to set up scheduled tasks for daily backup

Write-Host "Setting up automated backup and cleanup..." -ForegroundColor Green

$scriptPath = Join-Path $PSScriptRoot "sync.ps1"
$taskName = "PrivateCloudGateway-DailySync"

# Check if task already exists
$existingTask = Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
if ($existingTask) {
    Write-Host "Scheduled task already exists. Removing old task..." -ForegroundColor Yellow
    Unregister-ScheduledTask -TaskName $taskName -Confirm:$false
}

# Create new scheduled task to run daily at 2:00 AM
$action = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-ExecutionPolicy Bypass -File `"$scriptPath`""
$trigger = New-ScheduledTaskTrigger -Daily -At "02:00"
$settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable
$principal = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive

Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $trigger -Settings $settings -Principal $principal -Description "Daily backup and cleanup of Google Drive data to private cloud"

Write-Host "Scheduled task created successfully!" -ForegroundColor Green
Write-Host "Task will run daily at 2:00 AM." -ForegroundColor Cyan

# Optional: Set up notification (placeholder for Gotify/Signal integration)
Write-Host "For notifications, integrate with Gotify or Signal API in the sync script." -ForegroundColor Yellow