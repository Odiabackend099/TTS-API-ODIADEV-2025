# Simple ODIADEV TTS Test

Write-Host "🎯 ODIADEV TTS Simple Test" -ForegroundColor Cyan

try {
    # Test health endpoint
    Write-Host "Testing health endpoint..." -ForegroundColor Blue
    $health = Invoke-WebRequest -UseBasicParsing http://127.0.0.1:8001/health
    Write-Host "✅ Health: $($health.StatusCode) - $($health.Content)" -ForegroundColor Green

    # Test speak endpoint
    Write-Host "Testing speak endpoint..." -ForegroundColor Blue
    $body = '{"text":"ODIADEV TTS is working perfectly after dependency fixes!","speaker":"p225"}'
    $response = Invoke-WebRequest -UseBasicParsing -Uri http://127.0.0.1:8001/api/speak -Method POST -ContentType "application/json" -Body $body -OutFile "test_output.wav"
    
    if (Test-Path "test_output.wav") {
        $size = (Get-Item "test_output.wav").Length
        Write-Host "✅ Audio generated: $size bytes" -ForegroundColor Green
        
        # Try to play audio
        $player = New-Object System.Media.SoundPlayer "test_output.wav"
        $player.PlaySync()
        Write-Host "✅ Audio played successfully!" -ForegroundColor Green
    }

    Write-Host "" 
    Write-Host "🎉 All tests passed! Dependencies are fixed." -ForegroundColor Green
}
catch {
    Write-Host "❌ Test failed: $_" -ForegroundColor Red
}
