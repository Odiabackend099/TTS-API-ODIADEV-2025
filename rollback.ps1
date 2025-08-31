# ODIADEV TTS Rollback Script
# Safely revert changes and stop services

param(
    [switch]$FullReset = $false,
    [switch]$Force = $false
)

Write-Host "🔄 ODIADEV TTS Rollback" -ForegroundColor Yellow
Write-Host "======================" -ForegroundColor Yellow

$ErrorActionPreference = "Continue"  # Continue on errors during rollback

try {
    # 1) Stop any running TTS services
    Write-Host "🛑 Stopping TTS services..." -ForegroundColor Blue
    
    # Find processes using port 8001
    $ttsProcesses = Get-NetTCPConnection -LocalPort 8001 -State Listen -ErrorAction SilentlyContinue
    if ($ttsProcesses) {
        Write-Host "   Found running TTS services on port 8001" -ForegroundColor Gray
        $ttsProcesses | Select-Object -ExpandProperty OwningProcess -Unique | 
            ForEach-Object { 
                try {
                    $processInfo = Get-Process -Id $_ -ErrorAction SilentlyContinue
                    if ($processInfo) {
                        Write-Host "   Stopping: $($processInfo.ProcessName) (PID: $_)" -ForegroundColor Gray
                        Stop-Process -Id $_ -Force -ErrorAction SilentlyContinue
                        Start-Sleep -Seconds 1
                    }
                } catch {
                    Write-Warning "   Failed to stop process ID: $_"
                }
            }
        Write-Host "✅ TTS services stopped" -ForegroundColor Green
    } else {
        Write-Host "✅ No running TTS services found" -ForegroundColor Green
    }

    # 2) Stop any background jobs
    Write-Host "🔧 Checking for background jobs..." -ForegroundColor Blue
    $jobs = Get-Job -ErrorAction SilentlyContinue | Where-Object { $_.Name -like "*uvicorn*" -or $_.Name -like "*TTS*" }
    if ($jobs) {
        Write-Host "   Stopping background jobs..." -ForegroundColor Gray
        $jobs | ForEach-Object {
            try {
                Stop-Job $_ -ErrorAction SilentlyContinue
                Remove-Job $_ -ErrorAction SilentlyContinue
                Write-Host "   Stopped job: $($_.Name) (ID: $($_.Id))" -ForegroundColor Gray
            } catch {
                Write-Warning "   Failed to stop job: $($_.Name)"
            }
        }
        Write-Host "✅ Background jobs stopped" -ForegroundColor Green
    } else {
        Write-Host "✅ No background jobs found" -ForegroundColor Green
    }

    # 3) Clean temporary files
    Write-Host "🧹 Cleaning temporary files..." -ForegroundColor Blue
    
    $tempDirs = @(
        "$env:TEMP\odiadev-tts",
        "$env:USERPROFILE\Music\ODIADEV-TTS"
    )
    
    foreach ($tempDir in $tempDirs) {
        if (Test-Path $tempDir) {
            try {
                $fileCount = (Get-ChildItem $tempDir -File).Count
                Remove-Item -Path $tempDir -Recurse -Force -ErrorAction SilentlyContinue
                Write-Host "   Cleaned: $tempDir ($fileCount files)" -ForegroundColor Gray
            } catch {
                Write-Warning "   Failed to clean: $tempDir"
            }
        }
    }
    Write-Host "✅ Temporary files cleaned" -ForegroundColor Green

    # 4) Reset virtual environment (if requested)
    if ($FullReset) {
        Write-Host "🔥 Full reset requested..." -ForegroundColor Yellow
        
        if (-not $Force) {
            $confirmation = Read-Host "This will delete the virtual environment. Continue? (y/N)"
            if ($confirmation -ne 'y' -and $confirmation -ne 'Y') {
                Write-Host "❌ Full reset cancelled by user" -ForegroundColor Red
                exit 1
            }
        }
        
        if (Test-Path ".venv") {
            Write-Host "   Removing virtual environment..." -ForegroundColor Gray
            try {
                Remove-Item -Path ".venv" -Recurse -Force -ErrorAction Stop
                Write-Host "✅ Virtual environment removed" -ForegroundColor Green
            } catch {
                Write-Warning "⚠️ Failed to remove virtual environment: $_"
            }
        } else {
            Write-Host "✅ No virtual environment to remove" -ForegroundColor Green
        }

        # Remove TestSprite temporary files
        if (Test-Path "testsprite_tests") {
            Write-Host "   Removing TestSprite files..." -ForegroundColor Gray
            try {
                Remove-Item -Path "testsprite_tests" -Recurse -Force -ErrorAction SilentlyContinue
                Write-Host "✅ TestSprite files removed" -ForegroundColor Green
            } catch {
                Write-Warning "⚠️ Failed to remove TestSprite files: $_"
            }
        }
    }

    # 5) Remove any feature flags or temporary configs
    Write-Host "⚙️ Cleaning configuration..." -ForegroundColor Blue
    
    # Remove any environment variables that might have been set
    $envVarsToRemove = @("ODIADEV_TTS_DEBUG", "ODIADEV_TTS_MODEL", "ODIADEV_TTS_SPEAKER")
    foreach ($envVar in $envVarsToRemove) {
        if ([Environment]::GetEnvironmentVariable($envVar, "Process")) {
            [Environment]::SetEnvironmentVariable($envVar, $null, "Process")
            Write-Host "   Removed env var: $envVar" -ForegroundColor Gray
        }
    }
    Write-Host "✅ Configuration cleaned" -ForegroundColor Green

    # 6) Verify rollback
    Write-Host "🔍 Verifying rollback..." -ForegroundColor Blue
    
    # Check port 8001 is free
    $portCheck = Get-NetTCPConnection -LocalPort 8001 -State Listen -ErrorAction SilentlyContinue
    if (-not $portCheck) {
        Write-Host "✅ Port 8001 is free" -ForegroundColor Green
    } else {
        Write-Warning "⚠️ Port 8001 still in use"
    }
    
    # Check no TTS processes running
    $ttsProcessCheck = Get-Process -Name "*python*" -ErrorAction SilentlyContinue | 
                       Where-Object { $_.CommandLine -like "*uvicorn*" -or $_.CommandLine -like "*TTS*" }
    if (-not $ttsProcessCheck) {
        Write-Host "✅ No TTS processes running" -ForegroundColor Green
    } else {
        Write-Warning "⚠️ Some TTS processes may still be running"
    }

    Write-Host ""
    Write-Host "🎉 Rollback Completed Successfully!" -ForegroundColor Green
    Write-Host "===================================" -ForegroundColor Green
    
    if ($FullReset) {
        Write-Host "✅ Full system reset completed" -ForegroundColor Green
        Write-Host "💡 To reinstall: .\setup_environment.ps1" -ForegroundColor Cyan
    } else {
        Write-Host "✅ Services stopped and cleaned" -ForegroundColor Green
        Write-Host "💡 To restart: .\start_server.ps1" -ForegroundColor Cyan
    }

}
catch {
    Write-Host ""
    Write-Host "❌ Rollback encountered errors: $_" -ForegroundColor Red
    Write-Host "🔧 Manual cleanup may be required" -ForegroundColor Yellow
    exit 1
}
