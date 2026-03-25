# Private Cloud Gateway - Vault Setup
# PowerShell script to configure encrypted storage

param(
    [string]$MasterPassword = $(Read-Host -Prompt "Enter master password for encryption")
)

Write-Host "Setting up Vault (Encrypted Storage)..." -ForegroundColor Green

# Create vault directory structure
$vaultPath = Join-Path $PSScriptRoot "..\vault"
$dataPath = Join-Path $vaultPath "data"
$logsPath = Join-Path $vaultPath "logs"
$snapshotsPath = Join-Path $vaultPath "snapshots"

New-Item -ItemType Directory -Force -Path $dataPath | Out-Null
New-Item -ItemType Directory -Force -Path $logsPath | Out-Null
New-Item -ItemType Directory -Force -Path $snapshotsPath | Out-Null

Write-Host "Vault directories created." -ForegroundColor Yellow

# Configure Rclone crypt (assuming Bridge has been run)
$rcloneConfigPath = "$env:USERPROFILE\.config\rclone\rclone.conf"

if (!(Test-Path $rcloneConfigPath)) {
    Write-Host "Rclone config not found. Please run the Bridge setup first." -ForegroundColor Red
    exit 1
}

# Update crypt password in config
$configContent = Get-Content $rcloneConfigPath -Raw
$configContent = $configContent -replace "YOUR_MASTER_PASSWORD_HERE", $MasterPassword
Set-Content $rcloneConfigPath $configContent

Write-Host "Rclone crypt configured with provided password." -ForegroundColor Yellow

# Test crypt setup
Write-Host "Testing crypt setup..." -ForegroundColor Yellow
try {
    & rclone ls gdrive_crypt: --max-depth 1 2>$null
    Write-Host "Crypt setup successful!" -ForegroundColor Green
} catch {
    Write-Host "Crypt setup failed. Check Rclone configuration." -ForegroundColor Red
    exit 1
}

# Install Restic for backups
Write-Host "Installing Restic for immutable backups..." -ForegroundColor Yellow
try {
    # Download and install Restic (assuming scoop or chocolatey is available)
    if (Get-Command scoop -ErrorAction SilentlyContinue) {
        scoop install restic
    } elseif (Get-Command choco -ErrorAction SilentlyContinue) {
        choco install restic
    } else {
        Write-Host "Please install Restic manually from https://restic.net/" -ForegroundColor Yellow
    }
} catch {
    Write-Host "Failed to install Restic. Please install manually." -ForegroundColor Red
}

Write-Host "Vault setup complete!" -ForegroundColor Green
Write-Host "Data will be stored in: $dataPath" -ForegroundColor Cyan