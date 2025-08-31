# ODIADEV TTS Quick Setup - Fixed Dependencies

Write-Host "🚀 ODIADEV TTS Quick Setup" -ForegroundColor Cyan

# Remove old environment
if (Test-Path ".venv") {
    Write-Host "Removing old environment..." -ForegroundColor Yellow
    Remove-Item -Recurse -Force ".venv" -ErrorAction SilentlyContinue
}

# Create new Python 3.10 environment
Write-Host "Creating Python 3.10 environment..." -ForegroundColor Blue
try {
    py -3.10 -m venv .venv
    $pythonExe = Join-Path (Get-Location) ".venv\Scripts\python.exe"
    
    Write-Host "Installing compatible packages..." -ForegroundColor Blue
    & $pythonExe -m pip install -U pip wheel
    & $pythonExe -m pip install "TTS==0.22.0" "trainer==0.0.36" "coqpit==0.0.17" "fastapi==0.111.0" "uvicorn[standard]==0.30.1" "soundfile==0.12.1" "numpy==1.26.4"
    
    Write-Host "Testing installation..." -ForegroundColor Blue
    & $pythonExe -c "from TTS.api import TTS; print('✅ TTS import OK')"
    & $pythonExe -c "from fastapi import FastAPI; print('✅ FastAPI import OK')"
    
    Write-Host "✅ Setup complete!" -ForegroundColor Green
    Write-Host "Start server with: .\start_server.ps1" -ForegroundColor Cyan
}
catch {
    Write-Host "❌ Setup failed: $_" -ForegroundColor Red
    exit 1
}
