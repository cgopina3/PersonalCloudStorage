# Private Cloud Gateway - Test Suite
# PowerShell script to validate the entire setup

Write-Host "Running Private Cloud Gateway Tests..." -ForegroundColor Green
Write-Host "=====================================" -ForegroundColor Green

$testsPassed = 0
$totalTests = 0

function Test-Component {
    param([string]$Name, [scriptblock]$TestScript)
    $script:totalTests++
    Write-Host "Testing $Name..." -NoNewline
    try {
        $result = & $TestScript
        if ($result) {
            Write-Host " PASSED" -ForegroundColor Green
            $script:testsPassed++
        } else {
            Write-Host " FAILED" -ForegroundColor Red
        }
    } catch {
        Write-Host " ERROR: $_" -ForegroundColor Red
    }
}

# Test 1: Rclone availability
Test-Component "Rclone Installation" {
    Get-Command rclone -ErrorAction Stop | Out-Null
    return $true
}

# Test 2: Rclone config
Test-Component "Rclone Configuration" {
    $configPath = "$env:USERPROFILE\.config\rclone\rclone.conf"
    if (!(Test-Path $configPath)) { return $false }
    $config = Get-Content $configPath -Raw
    return ($config -match "\[gdrive\]" -and $config -match "\[gdrive_crypt\]")
}

# Test 3: Rclone connection
Test-Component "Rclone Connection" {
    try {
        $result = & rclone ls gdrive_crypt: --max-depth 1 2>$null
        return $true
    } catch {
        return $false
    }
}

# Test 4: Docker availability
Test-Component "Docker Installation" {
    Get-Command docker -ErrorAction Stop | Out-Null
    return $true
}

# Test 5: Nextcloud container
Test-Component "Nextcloud Deployment" {
    $gatewayPath = Join-Path $PSScriptRoot "..\gateway"
    Push-Location $gatewayPath
    try {
        $containers = docker ps -a --filter "name=private-cloud-nextcloud" --format "{{.Names}}"
        return ($containers -match "private-cloud-nextcloud")
    } finally {
        Pop-Location
    }
}

# Test 6: Vault directories
Test-Component "Vault Structure" {
    $vaultPath = Join-Path $PSScriptRoot "..\vault"
    $dataPath = Join-Path $vaultPath "data"
    $logsPath = Join-Path $vaultPath "logs"
    $snapshotsPath = Join-Path $vaultPath "snapshots"
    return ((Test-Path $dataPath) -and (Test-Path $logsPath) -and (Test-Path $snapshotsPath))
}

# Test 7: Automation task
Test-Component "Scheduled Task" {
    $task = Get-ScheduledTask -TaskName "PrivateCloudGateway-DailySync" -ErrorAction SilentlyContinue
    return ($task -ne $null)
}

# Test 8: Dry run sync
Test-Component "Sync Dry Run" {
    $syncScript = Join-Path $PSScriptRoot "sync.ps1"
    try {
        $result = & powershell.exe -ExecutionPolicy Bypass -File $syncScript -DryRun
        return ($LASTEXITCODE -eq 0)
    } catch {
        return $false
    }
}
# Test 9: Shutdown Script
Test-Component "Shutdown Script" {
    $shutdownScript = Join-Path $PSScriptRoot "shutdown.ps1"
    try {
        $result = & powershell.exe -ExecutionPolicy Bypass -File $shutdownScript
        return ($LASTEXITCODE -eq 0)
    } catch {
        return $false
    }
}

# Test 10: Startup Script
Test-Component "Startup Script" {
    $startupScript = Join-Path $PSScriptRoot "startup.ps1"
    try {
        $result = & powershell.exe -ExecutionPolicy Bypass -File $startupScript
        return ($LASTEXITCODE -eq 0)
    } catch {
        return $false
    }
}
Write-Host "`nTest Results: $testsPassed / $totalTests passed" -ForegroundColor $(if ($testsPassed -eq $totalTests) { "Green" } else { "Yellow" })

if ($testsPassed -eq $totalTests) {
    Write-Host "All tests passed! Your Private Cloud Gateway is ready." -ForegroundColor Green
} else {
    Write-Host "Some tests failed. Please check the setup and run tests again." -ForegroundColor Yellow
}