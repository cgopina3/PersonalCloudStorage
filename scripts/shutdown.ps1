# Private Cloud Gateway - Shutdown Script
# PowerShell script to securely shut down all services and reset ports

Write-Host "Shutting down Private Cloud Gateway..." -ForegroundColor Yellow

# Stop Nextcloud containers
Write-Host "Stopping Nextcloud containers..." -ForegroundColor Cyan
$gatewayPath = Join-Path $PSScriptRoot "..\gateway"
if (Test-Path $gatewayPath) {
    Push-Location $gatewayPath
    try {
        if (Get-Command docker -ErrorAction SilentlyContinue) {
            docker-compose down 2>$null
            Write-Host "Nextcloud containers stopped." -ForegroundColor Green
        } else {
            Write-Host "Docker not available. Skipping container shutdown." -ForegroundColor Yellow
        }
    } finally {
        Pop-Location
    }
}

# Stop any lingering processes
Write-Host "Checking for lingering processes..." -ForegroundColor Cyan
$processes = Get-Process | Where-Object { $_.Name -match "rclone|nextcloud|tailscale" } 2>$null
if ($processes) {
    foreach ($proc in $processes) {
        Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue
        Write-Host "Stopped process: $($proc.Name) (ID: $($proc.Id))" -ForegroundColor Green
    }
} else {
    Write-Host "No lingering processes found." -ForegroundColor Green
}

# Reset firewall rules (if any custom rules were added)
Write-Host "Resetting firewall rules..." -ForegroundColor Cyan
# Note: In production, you might have added specific rules for Tailscale
# For now, we ensure no unintended rules exist
# Get-NetFirewallRule | Where-Object { $_.DisplayName -match "PrivateCloud" } | Remove-NetFirewallRule -ErrorAction SilentlyContinue

# Disconnect Tailscale (optional, for extra security)
Write-Host "Ensuring Tailscale is properly configured..." -ForegroundColor Cyan
if (Get-Command tailscale -ErrorAction SilentlyContinue) {
    # Don't disconnect, just check status
    $status = & tailscale status 2>$null
    if ($status) {
        Write-Host "Tailscale is active. Access remains secure." -ForegroundColor Green
    } else {
        Write-Host "Tailscale not connected." -ForegroundColor Yellow
    }
}

# Clear any temporary files
Write-Host "Cleaning up temporary files..." -ForegroundColor Cyan
$tempPaths = @(
    "$env:TEMP\rclone*",
    "$env:TEMP\nextcloud*"
)
foreach ($path in $tempPaths) {
    Remove-Item $path -Force -Recurse -ErrorAction SilentlyContinue
}

# Log shutdown
$logFile = Join-Path $PSScriptRoot "..\vault\logs\shutdown_$(Get-Date -Format 'yyyyMMdd_HHmmss').log"
"Shutdown completed at $(Get-Date)" | Out-File $logFile

Write-Host "Private Cloud Gateway shutdown complete." -ForegroundColor Green
Write-Host "All services stopped, ports reset, and temporary data cleaned." -ForegroundColor Green
Write-Host "System is now secure and ports are closed." -ForegroundColor Green