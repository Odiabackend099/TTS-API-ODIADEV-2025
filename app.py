import io, os
from fastapi import FastAPI, Body
from fastapi.responses import StreamingResponse
from TTS.api import TTS
MODEL=os.getenv("MODEL_ID","tts_models/en/vctk/vits"); SPK=os.getenv("SPEAKER","p225")
app=FastAPI(title="ODIADEV Coqui TTS"); inst=None
def get():
    global inst
    if inst is None: inst=TTS(MODEL, gpu=False)
    return inst
@app.get("/health")
def health(): return {"ok": True, "engine":"coqui-tts", "model": MODEL, "speaker": SPK}
@app.post("/api/speak")
def speak(payload: dict = Body(...)):
    txt = payload.get("text","Hello from ODIADEV.")
    spk = payload.get("speaker", SPK)
    t=get(); wav=t.tts(text=txt, speaker=spk)
    import soundfile as sf, io
    buf=io.BytesIO(); sf.write(buf, wav, t.synthesizer.output_sample_rate, format="WAV"); buf.seek(0)
    return StreamingResponse(buf, media_type="audio/wav")
