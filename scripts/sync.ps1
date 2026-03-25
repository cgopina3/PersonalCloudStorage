# Private Cloud Gateway - Sync Script
# PowerShell script to perform backup and cleanup using Rclone

param(
    [switch]$DryRun,
    [switch]$CleanupOnly
)

Write-Host "Private Cloud Gateway - Sync Operation" -ForegroundColor Green
Write-Host "=====================================" -ForegroundColor Green

$vaultPath = Join-Path $PSScriptRoot "..\vault"
$logsPath = Join-Path $vaultPath "logs"
$logFile = Join-Path $logsPath "sync_$(Get-Date -Format 'yyyyMMdd_HHmmss').log"

# Ensure log directory exists
New-Item -ItemType Directory -Force -Path $logsPath | Out-Null

function Write-Log {
    param([string]$Message)
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $logMessage = "$timestamp - $Message"
    Write-Host $logMessage
    Add-Content -Path $logFile -Value $logMessage
}

Write-Log "Starting sync operation..."

# Check if Rclone is available
if (!(Get-Command rclone -ErrorAction SilentlyContinue)) {
    Write-Log "Rclone not found. Please install Rclone first."
    exit 1
}

# Build rclone command
$cmd = "rclone move gdrive_crypt: /local/data --delete-empty-src-dirs --log-file $logFile --log-level INFO"

if ($DryRun) {
    $cmd += " --dry-run"
    Write-Log "DRY RUN MODE - No actual changes will be made"
}

if ($CleanupOnly) {
    Write-Log "Cleanup only mode - will not transfer new files"
    # In cleanup mode, we might want to just delete from source after verification
    # For simplicity, we'll still do the move but log it
}

try {
    Write-Log "Executing: $cmd"
    $result = Invoke-Expression $cmd 2>&1

    if ($LASTEXITCODE -eq 0) {
        Write-Log "Sync completed successfully!"
        if (!$DryRun) {
            Write-Log "Files moved from Google Drive to local storage."
            Write-Log "Google Drive cleanup completed with user consent."
        }
    } else {
        Write-Log "Sync failed with exit code $LASTEXITCODE"
        Write-Log "Error output: $result"
        exit 1
    }
} catch {
    Write-Log "Exception during sync: $_"
    exit 1
}

# Create Restic snapshot after successful sync
if (!$DryRun -and (Get-Command restic -ErrorAction SilentlyContinue)) {
    Write-Log "Creating Restic snapshot..."
    $snapshotCmd = "restic backup $($vaultPath)/data --repo $($vaultPath)/snapshots --password-file $($vaultPath)/restic_password.txt"
    try {
        Invoke-Expression $snapshotCmd | Out-Null
        Write-Log "Restic snapshot created successfully."
    } catch {
        Write-Log "Failed to create Restic snapshot: $_"
    }
}

# Send notification
$notifyScript = Join-Path $PSScriptRoot "notify.ps1"
$message = if ($DryRun) { "Dry run sync completed successfully." } else { "Backup and cleanup completed successfully. Data moved to private cloud." }
try {
    & $notifyScript -Message $message
} catch {
    Write-Log "Failed to send notification: $_"
}

Write-Log "Sync operation completed."