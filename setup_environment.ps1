# ODIADEV TTS Environment Setup Script
# Fixes coqpit dependency conflict and sets up compatible Python 3.10 environment

param(
    [switch]$Clean = $false,
    [switch]$TestOnly = $false
)

Write-Host "🚀 ODIADEV TTS Environment Setup" -ForegroundColor Cyan
Write-Host "=================================" -ForegroundColor Cyan

$ErrorActionPreference = "Stop"
$WarningPreference = "Continue"

# Helper function for retries
function Invoke-WithRetry {
    param(
        [ScriptBlock]$Action,
        [int]$Retries = 3,
        [int[]]$Delays = @(250, 500, 1000)
    )
    
    for ($i = 0; $i -lt $Retries; $i++) {
        try {
            return & $Action
        }
        catch {
            if ($i -eq ($Retries - 1)) { 
                throw 
            }
            Write-Warning "Attempt $($i + 1) failed: $_. Retrying in $($Delays[$i])ms..."
            Start-Sleep -Milliseconds $Delays[$i]
        }
    }
}

try {
    # 1) Clean old environment if requested
    if ($Clean) {
        Write-Host "🧹 Cleaning old virtual environment..." -ForegroundColor Yellow
        if (Test-Path ".venv") {
            Remove-Item -Recurse -Force ".venv" -ErrorAction SilentlyContinue
            Write-Host "✅ Old .venv removed" -ForegroundColor Green
        }
    }

    # 2) Check for Python 3.10
    Write-Host "🐍 Checking Python 3.10 availability..." -ForegroundColor Blue
    
    $python310 = $null
    try {
        $python310 = & py -3.10 --version 2>&1
        Write-Host "✅ Found Python 3.10: $python310" -ForegroundColor Green
    }
    catch {
        Write-Error "❌ Python 3.10 not found. Please install Python 3.10 from python.org"
        exit 1
    }

    # 3) Create Python 3.10 virtual environment
    if (-not (Test-Path ".venv")) {
        Write-Host "📦 Creating Python 3.10 virtual environment..." -ForegroundColor Blue
        Invoke-WithRetry {
            & py -3.10 -m venv .venv
        }
        Write-Host "✅ Virtual environment created" -ForegroundColor Green
    }

    # 4) Set up Python executable path
    $pythonExe = Join-Path (Get-Location) ".venv\Scripts\python.exe"
    
    if (-not (Test-Path $pythonExe)) {
        Write-Error "❌ Python executable not found at: $pythonExe"
        exit 1
    }

    Write-Host "🔧 Python executable: $pythonExe" -ForegroundColor Blue

    # 5) Upgrade pip and install wheel
    Write-Host "⬆️ Upgrading pip and installing wheel..." -ForegroundColor Blue
    Invoke-WithRetry {
        & $pythonExe -m pip install -U pip wheel
    }

    # 6) Install compatible versions (the key fix for coqpit conflict)
    Write-Host "📚 Installing compatible TTS stack..." -ForegroundColor Blue
    Write-Host "   - TTS==0.22.0 (compatible version)" -ForegroundColor Gray
    Write-Host "   - trainer==0.0.36 (required by TTS)" -ForegroundColor Gray
    Write-Host "   - coqpit==0.0.17 (old version, compatible with trainer)" -ForegroundColor Gray
    
    $packages = @(
        "TTS==0.22.0",
        "trainer==0.0.36", 
        "coqpit==0.0.17",
        "fastapi==0.111.0",
        "uvicorn[standard]==0.30.1",
        "soundfile==0.12.1",
        "numpy==1.26.4"
    )

    foreach ($package in $packages) {
        Write-Host "   Installing $package..." -ForegroundColor Gray
        Invoke-WithRetry {
            & $pythonExe -m pip install $package
        }
    }

    Write-Host "✅ All packages installed successfully" -ForegroundColor Green

    # 7) Verification checks
    Write-Host "🔍 Running verification checks..." -ForegroundColor Blue
    
    # Check package versions
    Write-Host "   Checking installed versions..." -ForegroundColor Gray
    & $pythonExe -m pip show TTS trainer coqpit fastapi | Out-Host

    # Test TTS import
    Write-Host "   Testing TTS import..." -ForegroundColor Gray
    Invoke-WithRetry {
        & $pythonExe -c "from TTS.api import TTS; print('✅ TTS import successful')"
    }

    # Test FastAPI import
    Write-Host "   Testing FastAPI import..." -ForegroundColor Gray
    & $pythonExe -c "from fastapi import FastAPI; print('✅ FastAPI import successful')"

    Write-Host "" 
    Write-Host "🎉 ODIADEV TTS Setup Complete!" -ForegroundColor Green
    Write-Host "================================" -ForegroundColor Green
    Write-Host ""
    Write-Host "To start the server:" -ForegroundColor Cyan
    Write-Host "  .\start_server.ps1" -ForegroundColor White
    Write-Host ""
    Write-Host "To test voice synthesis:" -ForegroundColor Cyan
    Write-Host "  .\test_tts.ps1" -ForegroundColor White
    Write-Host ""

}
catch {
    Write-Host "" 
    Write-Host "❌ Setup failed: $_" -ForegroundColor Red
    Write-Host "Check the error messages above for details." -ForegroundColor Yellow
    exit 1
}