"""
ODIADEV TTS 30-Second Demo Generator
Generates 30-second audio samples for testing and demo purposes
"""
from pathlib import Path
import numpy as np
import soundfile as sf
import logging

# Robust TTS import with error handling
try:
    from coqui_tts.api import TTS
except ModuleNotFoundError:
    try:
        from TTS.api import TTS
    except ModuleNotFoundError as e:
        print(f"ERROR: TTS module not found: {e}")
        print("Please install TTS with: pip install TTS==0.22.0")
        exit(1)

MODEL = "tts_models/en/vctk/vits"
SPEAKER = "p225"
SECONDS = 30

def generate_demo_audio():
    """Generate 30-second demo audio with error handling"""
    try:
        print(f"Loading TTS model: {MODEL}")
        tts = TTS(MODEL, gpu=False)
        
        # Generate demo text for Nigeria-focused content
        demo_texts = [
            "Welcome to ODIADEV TTS, your voice solution for Nigeria.",
            "Create professional audio content for WhatsApp, TikTok, and business.",
            "Support for multiple languages and clear, natural voices.",
            "Perfect for SMEs, content creators, and digital marketing.",
            "Transform your text to speech with studio-quality results.",
            "ODIADEV TTS - empowering Nigerian businesses with voice technology."
        ]
        
        full_text = " ".join(demo_texts)
        
        print(f"Synthesizing text: {len(full_text)} characters")
        wav = tts.tts(text=full_text, speaker=SPEAKER)
        
        # Get sample rate
        try:
            sr = tts.synthesizer.output_sample_rate
        except AttributeError:
            sr = 22050  # fallback
            
        print(f"Audio generated: {len(wav)} samples at {sr} Hz")
        
        # Convert wav to numpy array if it isn't already
        wav_array = np.asarray(wav, dtype=np.float32)
        
        # Prepare 30-second output
        target_samples = int(sr * SECONDS)
        
        if len(wav_array) >= target_samples:
            # Truncate to exactly 30 seconds
            output_wav = wav_array[:target_samples]
        else:
            # Pad with silence to reach 30 seconds
            padding = np.zeros(target_samples - len(wav_array), dtype=wav_array.dtype)
            output_wav = np.concatenate([wav_array, padding])
        
        # Create output directory if it doesn't exist
        output_dir = Path.home() / "Music" / "ODIADEV-TTS"
        output_dir.mkdir(parents=True, exist_ok=True)
        
        out_path = output_dir / "ODIADEV-Coqui-30s-Demo.wav"
        
        print(f"Writing audio to: {out_path}")
        sf.write(out_path, output_wav, sr, format="WAV")
        
        print(f"✅ Success! Demo audio saved to: {out_path}")
        print(f"Duration: {len(output_wav)/sr:.1f} seconds")
        print(f"Sample rate: {sr} Hz")
        print(f"File size: {out_path.stat().st_size / 1024:.1f} KB")
        
        return str(out_path)
        
    except Exception as e:
        print(f"❌ Error generating demo audio: {e}")
        logging.error(f"Demo generation failed: {e}")
        return None

if __name__ == "__main__":
    # Configure logging
    logging.basicConfig(
        level=logging.INFO,
        format='%(asctime)s - %(levelname)s - %(message)s'
    )
    
    print("🎵 ODIADEV TTS Demo Generator")
    print("=" * 40)
    
    result = generate_demo_audio()
    
    if result:
        print("\n🎉 Demo generation completed successfully!")
        print(f"Play the file: {result}")
    else:
        print("\n💥 Demo generation failed. Check the error messages above.")
        exit(1)