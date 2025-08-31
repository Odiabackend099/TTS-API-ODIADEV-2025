# ODIADEV TTS Testing Script with Auto-Play

param(
    [string]$Text = "ODIADEV TTS is live and working perfectly!",
    [string]$ApiHost = "127.0.0.1",
    [int]$ApiPort = 8001,
    [string]$Speaker = "",
    [string]$OutDir = "$env:TEMP\odiadev-tts",
    [switch]$SkipPlay = $false,
    [switch]$Verbose = $false
)

Write-Host "🎵 ODIADEV TTS Test & Auto-Play" -ForegroundColor Cyan
Write-Host "===============================" -ForegroundColor Cyan

$ErrorActionPreference = "Stop"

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
            if ($Verbose) {
                Write-Warning "Attempt $($i + 1) failed: $_. Retrying in $($Delays[$i])ms..."
            }
            Start-Sleep -Milliseconds $Delays[$i]
        }
    }
}

try {
    # 1) Check API availability
    Write-Host "🔍 Checking API availability..." -ForegroundColor Blue
    $apiUrl = "http://$ApiHost`:$ApiPort"
    
    $connectionTest = Test-NetConnection -ComputerName $ApiHost -Port $ApiPort -InformationLevel Quiet -WarningAction SilentlyContinue
    if (-not $connectionTest) {
        Write-Error "❌ ODIADEV TTS API not reachable at $apiUrl"
        Write-Host "💡 Make sure the server is running with: .\start_server.ps1" -ForegroundColor Yellow
        exit 1
    }
    
    Write-Host "✅ API is reachable at $apiUrl" -ForegroundColor Green

    # 2) Test health endpoint
    Write-Host "🏥 Testing health endpoint..." -ForegroundColor Blue
    
    $healthResponse = Invoke-WithRetry {
        Invoke-WebRequest -UseBasicParsing -Uri "$apiUrl/health" -TimeoutSec 10
    }
    
    $healthData = $healthResponse.Content | ConvertFrom-Json
    
    if ($healthData.ok -eq $true) {
        Write-Host "✅ Health check passed!" -ForegroundColor Green
        if ($Verbose) {
            Write-Host "   Status: $($healthData.status)" -ForegroundColor Gray
            if ($healthData.engine) { Write-Host "   Engine: $($healthData.engine)" -ForegroundColor Gray }
            if ($healthData.model) { Write-Host "   Model: $($healthData.model)" -ForegroundColor Gray }
        }
    } else {
        Write-Warning "⚠️ Health check failed: $($healthData.error)"
        exit 1
    }

    # 3) Prepare output directory
    Write-Host "📁 Preparing output directory..." -ForegroundColor Blue
    New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
    Write-Host "✅ Output directory: $OutDir" -ForegroundColor Green

    # 4) Generate filename with timestamp
    $timestamp = Get-Date -Format "yyyyMMdd_HHmmss_fff"
    $fileName = "odiadev_tts_$timestamp.wav"
    $filePath = Join-Path $OutDir $fileName

    # 5) Prepare request payload
    Write-Host "🎯 Preparing TTS request..." -ForegroundColor Blue
    Write-Host "   Text: $Text" -ForegroundColor Gray
    Write-Host "   Length: $($Text.Length) characters" -ForegroundColor Gray
    if ($Speaker) {
        Write-Host "   Speaker: $Speaker" -ForegroundColor Gray
    }

    $bodyObj = if ($Speaker) { 
        @{ text = $Text; speaker = $Speaker } 
    } else { 
        @{ text = $Text } 
    }
    $requestBody = $bodyObj | ConvertTo-Json -Compress

    # 6) Make TTS request
    Write-Host "🗣️ Generating speech..." -ForegroundColor Blue
    
    $speakUrl = "$apiUrl/api/speak"
    $startTime = Get-Date
    
    $audioResponse = Invoke-WithRetry {
        Invoke-WebRequest -UseBasicParsing -Uri $speakUrl -Method POST -ContentType "application/json" -Body $requestBody -OutFile $filePath -TimeoutSec 600
    }
    
    $endTime = Get-Date
    $duration = ($endTime - $startTime).TotalSeconds

    if (Test-Path $filePath) {
        $fileSize = (Get-Item $filePath).Length
        Write-Host "✅ Audio generated successfully!" -ForegroundColor Green
        Write-Host "   File: $filePath" -ForegroundColor Gray
        Write-Host "   Size: $([math]::Round($fileSize / 1024, 1)) KB" -ForegroundColor Gray
        Write-Host "   Generation time: $([math]::Round($duration, 2)) seconds" -ForegroundColor Gray
        
        # Check response headers for additional info
        if ($audioResponse.Headers -and $Verbose) {
            if ($audioResponse.Headers['X-Sample-Rate']) {
                Write-Host "   Sample rate: $($audioResponse.Headers['X-Sample-Rate']) Hz" -ForegroundColor Gray
            }
            if ($audioResponse.Headers['X-Speaker']) {
                Write-Host "   Speaker used: $($audioResponse.Headers['X-Speaker'])" -ForegroundColor Gray
            }
        }
    } else {
        Write-Error "❌ Audio file was not created"
        exit 1
    }

    # 7) Auto-play the audio (unless skipped)
    if (-not $SkipPlay) {
        Write-Host "🔊 Playing audio..." -ForegroundColor Blue
        
        try {
            # Use .NET SoundPlayer for reliable playback
            Add-Type -AssemblyName System.Windows.Forms
            $player = New-Object System.Media.SoundPlayer $filePath
            $player.PlaySync()
            Write-Host "✅ Audio playback completed!" -ForegroundColor Green
        }
        catch {
            Write-Warning "⚠️ Audio playback failed: $_"
            Write-Host "💡 You can manually play: $filePath" -ForegroundColor Yellow
        }
    } else {
        Write-Host "⏭️ Audio playback skipped" -ForegroundColor Yellow
        Write-Host "💡 To play manually: $filePath" -ForegroundColor Cyan
    }

    # 8) Summary
    Write-Host ""
    Write-Host "🎉 TTS Test Completed Successfully!" -ForegroundColor Green
    Write-Host "===================================" -ForegroundColor Green
    Write-Host "✅ API Health: OK" -ForegroundColor Green
    Write-Host "✅ Speech Generation: OK" -ForegroundColor Green
    if (-not $SkipPlay) {
        Write-Host "✅ Audio Playback: OK" -ForegroundColor Green
    }
    Write-Host ""
    Write-Host "Generated file: $filePath" -ForegroundColor Cyan

}
catch {
    Write-Host ""
    Write-Host "❌ TTS test failed: $_" -ForegroundColor Red
    
    # Provide helpful troubleshooting info
    Write-Host ""
    Write-Host "🔧 Troubleshooting:" -ForegroundColor Yellow
    Write-Host "   1. Check if server is running: .\start_server.ps1" -ForegroundColor Gray
    Write-Host "   2. Test health endpoint: Invoke-WebRequest http://$ApiHost`:$ApiPort/health" -ForegroundColor Gray
    Write-Host "   3. Check server logs for errors" -ForegroundColor Gray
    Write-Host "   4. Verify dependencies: .\setup_environment.ps1 -TestOnly" -ForegroundColor Gray
    
    exit 1
}

# Define the auto-play function for future use
Write-Host ""
Write-Host "💡 Auto-play function defined as: Invoke-ODIATTSPlay" -ForegroundColor Cyan
Write-Host "   Usage: Invoke-ODIATTSPlay -Text 'Your text here'" -ForegroundColor Gray

# Clean re-define to avoid conflicts
Remove-Item Function:\Invoke-ODIATTSPlay -Force -ErrorAction SilentlyContinue

function Global:Invoke-ODIATTSPlay {
    param(
        [Parameter(Mandatory=$true)][string]$Text,
        [string]$ApiHost = "127.0.0.1",
        [int]$ApiPort = 8001,
        [string]$OutDir = "$env:TEMP\odiadev-tts",
        [string]$Speaker = ""
    )
    
    if (-not (Test-NetConnection -ComputerName $ApiHost -Port $ApiPort -InformationLevel Quiet -WarningAction SilentlyContinue)) {
        Write-Error "ODIADEV TTS API not reachable at http://$ApiHost`:$ApiPort"
        return
    }
    
    New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
    $file = Join-Path $OutDir ("odiadev_clip_{0:yyyyMMdd_HHmmss_fff}.wav" -f (Get-Date))
    $bodyObj = if ($Speaker) { @{ text = $Text; speaker = $Speaker } } else { @{ text = $Text } }
    $body = $bodyObj | ConvertTo-Json -Compress
    $uri = "http://$ApiHost`:$ApiPort/api/speak"
    
    try {
        Invoke-WebRequest -UseBasicParsing -Uri $uri -Method POST -ContentType "application/json" -Body $body -OutFile $file -TimeoutSec 600
        $player = New-Object System.Media.SoundPlayer $file
        $player.PlaySync()
        Write-Host "🔊 Played -> $file" -ForegroundColor Green
    }
    catch {
        Write-Error "Failed to generate or play audio: $_"
    }
}
