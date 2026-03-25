# Private Cloud Gateway - Startup Script
# PowerShell script to securely start all services

Write-Host "Starting Private Cloud Gateway..." -ForegroundColor Green

# Start Nextcloud containers
Write-Host "Starting Nextcloud containers..." -ForegroundColor Cyan
$gatewayPath = Join-Path $PSScriptRoot "..\gateway"
if (Test-Path $gatewayPath) {
    Push-Location $gatewayPath
    try {
        if (Get-Command docker -ErrorAction SilentlyContinue) {
            docker-compose up -d
            Write-Host "Nextcloud containers started." -ForegroundColor Green
            Write-Host "Access Nextcloud at: http://localhost:8080" -ForegroundColor Yellow
        } else {
            Write-Host "Docker not available. Please install Docker Desktop." -ForegroundColor Red
            exit 1
        }
    } finally {
        Pop-Location
    }
}

# Verify Tailscale connection
Write-Host "Verifying Tailscale connection..." -ForegroundColor Cyan
if (Get-Command tailscale -ErrorAction SilentlyContinue) {
    $status = & tailscale status 2>$null
    if ($status -match "Tailscale is stopped") {
        Write-Host "Tailscale is not running. Please start Tailscale." -ForegroundColor Yellow
    } else {
        Write-Host "Tailscale is active. Remote access available." -ForegroundColor Green
    }
} else {
    Write-Host "Tailscale not installed. Install from https://tailscale.com/download" -ForegroundColor Yellow
}

# Log startup
$logFile = Join-Path $PSScriptRoot "..\vault\logs\startup_$(Get-Date -Format 'yyyyMMdd_HHmmss').log"
"Startup completed at $(Get-Date)" | Out-File $logFile

Write-Host "Private Cloud Gateway startup complete." -ForegroundColor Green
Write-Host "Remember to run shutdown script when done: .\scripts\shutdown.ps1" -ForegroundColor Cyan