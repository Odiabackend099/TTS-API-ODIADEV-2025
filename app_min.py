from fastapi import FastAPI, Body, Response, HTTPException
from typing import Optional
import io, numpy as np, soundfile as sf
import logging

app = FastAPI(title="ODIADEV TTS Minimal", version="1.0.0")
_tts = None

def get_tts():
    global _tts
    if _tts is None:
        try:
            from TTS.api import TTS
            # Use the compatible model version
            _tts = TTS('tts_models/en/vctk/vits', gpu=False)
            logging.info("TTS model loaded successfully")
        except Exception as e:
            logging.error(f"Failed to load TTS model: {e}")
            raise HTTPException(status_code=500, detail=f"TTS initialization failed: {str(e)}")
    return _tts

@app.on_event('startup')
async def startup_event():
    logging.info("ODIADEV TTS Minimal starting up...")
    try:
        get_tts()  # Pre-load model
        logging.info("Model pre-loaded successfully")
    except Exception as e:
        logging.error(f"Startup failed: {e}")

@app.get('/health')
def health():
    try:
        tts = get_tts()
        return {'ok': True, 'status': 'ready', 'engine': 'coqui-tts-minimal'}
    except Exception as e:
        logging.error(f"Health check failed: {e}")
        return {'ok': False, 'error': str(e), 'status': 'unhealthy'}

@app.post('/api/speak')
def speak(payload: dict = Body(...)):
    try:
        text: str = payload.get('text', '').strip()
        speaker: Optional[str] = payload.get('speaker')
        
        if not text:
            return Response(status_code=400, content=b'Text parameter is required and cannot be empty')
        
        # Validate text length
        if len(text) > 5000:
            return Response(status_code=400, content=b'Text too long. Maximum 5000 characters allowed.')
        
        tts = get_tts()
        # Use default speaker if none provided for multi-speaker models
        default_speaker = "p225"
        actual_speaker = speaker if speaker else default_speaker
        wav = tts.tts(text=text, speaker=actual_speaker)
        
        buf = io.BytesIO()
        # Sample rate with robust fallback handling
        sr = 22050  # default fallback
        try:
            sr = getattr(tts, 'output_sample_rate', None) or getattr(tts.synthesizer, 'output_sample_rate', 22050)
        except Exception:
            pass
        
        # Ensure wav is properly formatted
        wav_array = np.asarray(wav, dtype=np.float32)
        sf.write(buf, wav_array, sr, format='WAV')
        
        return Response(
            content=buf.getvalue(), 
            media_type='audio/wav',
            headers={
                'X-Sample-Rate': str(sr),
                'Content-Disposition': 'attachment; filename=odiadev_minimal.wav'
            }
        )
    except Exception as e:
        logging.error(f"TTS synthesis failed: {e}")
        return Response(status_code=500, content=f'TTS synthesis failed: {str(e)}'.encode())

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(levelname)s - %(message)s'
)