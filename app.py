import io, os
from fastapi import FastAPI, Body, HTTPException
from fastapi.responses import StreamingResponse
from typing import Optional
import logging

# Support both install names with better error handling
try:
    from coqui_tts.api import TTS  # some wheels expose this
except ModuleNotFoundError:
    try:
        from TTS.api import TTS        # coqui-tts usually installs as TTS
    except ModuleNotFoundError as e:
        logging.error(f"TTS module not found: {e}")
        raise ImportError("Neither coqui_tts.api nor TTS.api could be imported. Please check your TTS installation.")

MODEL_ID = os.getenv("MODEL_ID", "tts_models/en/vctk/vits")
DEFAULT_SPEAKER = os.getenv("SPEAKER", "p225")

app = FastAPI(title="ODIADEV Coqui TTS", version="1.0.0", description="Nigeria-focused TTS API")
_tts = None

def get_tts():
    global _tts
    if _tts is None:
        try:
            _tts = TTS(MODEL_ID, gpu=False)
            logging.info(f"TTS model loaded: {MODEL_ID}")
        except Exception as e:
            logging.error(f"Failed to load TTS model: {e}")
            raise HTTPException(status_code=500, detail=f"TTS model loading failed: {str(e)}")
    return _tts

@app.get("/health")
def health():
    try:
        tts = get_tts()
        return {
            "ok": True, 
            "engine": "coqui-tts", 
            "model": MODEL_ID, 
            "speaker": DEFAULT_SPEAKER,
            "status": "ready"
        }
    except Exception as e:
        logging.error(f"Health check failed: {e}")
        return {
            "ok": False,
            "error": str(e),
            "status": "unhealthy"
        }

@app.post("/api/speak")
def speak(payload: dict = Body(...)):
    try:
        txt = payload.get("text", "").strip()
        if not txt:
            raise HTTPException(status_code=400, detail="Text parameter is required and cannot be empty")
        
        speaker = payload.get("speaker", DEFAULT_SPEAKER)
        
        # Validate text length (reasonable limit for TTS)
        if len(txt) > 5000:
            raise HTTPException(status_code=400, detail="Text too long. Maximum 5000 characters allowed.")
        
        tts = get_tts()
        wav = tts.tts(text=txt, speaker=speaker)
        
        import soundfile as sf
        buf = io.BytesIO()
        
        # Get sample rate with fallback
        try:
            sample_rate = tts.synthesizer.output_sample_rate
        except AttributeError:
            sample_rate = 22050  # fallback
            
        sf.write(buf, wav, sample_rate, format="WAV")
        buf.seek(0)
        
        return StreamingResponse(
            buf, 
            media_type="audio/wav",
            headers={
                "Content-Disposition": "attachment; filename=odiadev_tts.wav",
                "X-Sample-Rate": str(sample_rate),
                "X-Speaker": speaker
            }
        )
    except HTTPException:
        raise
    except Exception as e:
        logging.error(f"TTS synthesis failed: {e}")
        raise HTTPException(status_code=500, detail=f"TTS synthesis failed: {str(e)}")

@app.on_event("startup")
async def startup_event():
    logging.info("ODIADEV TTS API starting up...")
    try:
        get_tts()  # Pre-load model on startup
        logging.info("TTS model pre-loaded successfully")
    except Exception as e:
        logging.error(f"Startup failed: {e}")

@app.on_event("shutdown")
async def shutdown_event():
    logging.info("ODIADEV TTS API shutting down...")

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s'
)