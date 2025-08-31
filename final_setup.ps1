# ODIADEV TTS Final Setup - All Compatible Versions

Write-Host "🚀 ODIADEV TTS Final Setup" -ForegroundColor Cyan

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
    
    Write-Host "Installing compatible packages from requirements.txt..." -ForegroundColor Blue
    & $pythonExe -m pip install -U pip wheel
    & $pythonExe -m pip install -r requirements.txt
    
    Write-Host "Testing TTS installation..." -ForegroundColor Blue
    & $pythonExe -c "from TTS.api import TTS; print('✅ TTS import OK')"
    
    Write-Host "Testing FastAPI installation..." -ForegroundColor Blue  
    & $pythonExe -c "from fastapi import FastAPI; print('✅ FastAPI import OK')"
    
    Write-Host "✅ Setup complete! Dependencies fixed." -ForegroundColor Green
    Write-Host ""
    Write-Host "Next steps:" -ForegroundColor Cyan
    Write-Host "1. Start server: .\start_server.ps1" -ForegroundColor White
    Write-Host "2. Test TTS: .\test_tts.ps1" -ForegroundColor White
}
catch {
    Write-Host "❌ Setup failed: $_" -ForegroundColor Red
    Write-Host "Check requirements.txt for compatible versions" -ForegroundColor Yellow
    exit 1
}
