# ODIADEV TTS Server Startup Script

param(
    [string]$App = "app_min",  # Default to minimal app
    [int]$Port = 8001,
    [string]$Host = "127.0.0.1",
    [switch]$Background = $false
)

Write-Host "🚀 Starting ODIADEV TTS Server" -ForegroundColor Cyan
Write-Host "==============================" -ForegroundColor Cyan

$ErrorActionPreference = "Stop"

try {
    # Check if virtual environment exists
    $pythonExe = Join-Path (Get-Location) ".venv\Scripts\python.exe"
    
    if (-not (Test-Path $pythonExe)) {
        Write-Error "❌ Virtual environment not found. Run .\setup_environment.ps1 first"
        exit 1
    }

    # Validate app selection
    $validApps = @("app", "app_min")
    if ($App -notin $validApps) {
        Write-Error "❌ Invalid app selection. Choose from: $($validApps -join ', ')"
        exit 1
    }

    $appFile = "$App.py"
    if (-not (Test-Path $appFile)) {
        Write-Error "❌ App file not found: $appFile"
        exit 1
    }

    # Check for existing processes on the port
    Write-Host "🔌 Checking port $Port..." -ForegroundColor Blue
    $existingProcesses = Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue
    
    if ($existingProcesses) {
        Write-Host "⚠️ Port $Port is already in use by process(es):" -ForegroundColor Yellow
        $existingProcesses | Select-Object -ExpandProperty OwningProcess -Unique | 
            ForEach-Object { 
                $processInfo = Get-Process -Id $_ -ErrorAction SilentlyContinue
                if ($processInfo) {
                    Write-Host "   PID $($_): $($processInfo.ProcessName)" -ForegroundColor Gray
                }
            }
        
        $response = Read-Host "Kill existing processes? (y/N)"
        if ($response -eq 'y' -or $response -eq 'Y') {
            $existingProcesses | Select-Object -ExpandProperty OwningProcess -Unique | 
                ForEach-Object { 
                    try { 
                        Stop-Process -Id $_ -Force -ErrorAction SilentlyContinue 
                        Write-Host "   Stopped process ID: $_" -ForegroundColor Green
                    } catch {
                        Write-Warning "   Failed to stop process ID: $_"
                    }
                }
            Start-Sleep -Seconds 2
        } else {
            Write-Host "❌ Cannot start server while port is in use" -ForegroundColor Red
            exit 1
        }
    }

    # Display startup information
    Write-Host ""
    Write-Host "📋 Server Configuration:" -ForegroundColor Blue
    Write-Host "   App: $App" -ForegroundColor Gray
    Write-Host "   Host: $Host" -ForegroundColor Gray  
    Write-Host "   Port: $Port" -ForegroundColor Gray
    Write-Host "   URL: http://$Host`:$Port" -ForegroundColor Gray
    Write-Host "   Python: $pythonExe" -ForegroundColor Gray
    Write-Host ""

    # Pre-flight checks
    Write-Host "🔍 Pre-flight checks..." -ForegroundColor Blue
    
    # Test TTS import
    try {
        & $pythonExe -c "from TTS.api import TTS; print('✅ TTS import OK')" 2>&1 | Out-Host
    }
    catch {
        Write-Error "❌ TTS import failed. Check your installation."
        exit 1
    }

    # Test FastAPI import  
    try {
        & $pythonExe -c "from fastapi import FastAPI; print('✅ FastAPI import OK')" 2>&1 | Out-Host
    }
    catch {
        Write-Error "❌ FastAPI import failed. Check your installation."
        exit 1
    }

    Write-Host ""

    # Start the server
    if ($Background) {
        Write-Host "🌐 Starting server in background..." -ForegroundColor Green
        $serverJob = Start-Job -ScriptBlock {
            param($pythonPath, $appName, $hostAddr, $portNum)
            Set-Location $using:PWD
            & $pythonPath -m uvicorn "$($appName):app" --host $hostAddr --port $portNum --log-level info
        } -ArgumentList $pythonExe, $App, $Host, $Port
        
        Write-Host "✅ Server started in background (Job ID: $($serverJob.Id))" -ForegroundColor Green
        Write-Host ""
        Write-Host "To check status: Get-Job $($serverJob.Id)" -ForegroundColor Cyan
        Write-Host "To stop server: Stop-Job $($serverJob.Id); Remove-Job $($serverJob.Id)" -ForegroundColor Cyan
    } else {
        Write-Host "🌐 Starting server in foreground..." -ForegroundColor Green
        Write-Host "   Press Ctrl+C to stop" -ForegroundColor Gray
        Write-Host ""
        
        # Start uvicorn in foreground
        & $pythonExe -m uvicorn "$($App):app" --host $Host --port $Port --log-level info --reload
    }

    Write-Host ""
    Write-Host "🎯 Quick Test Commands:" -ForegroundColor Cyan
    Write-Host "   Health: Invoke-WebRequest http://$Host`:$Port/health" -ForegroundColor White
    Write-Host "   Speak:  .\test_tts.ps1" -ForegroundColor White

}
catch {
    Write-Host ""
    Write-Host "❌ Server startup failed: $_" -ForegroundColor Red
    Write-Host "Check the error messages above for details." -ForegroundColor Yellow
    exit 1
}
