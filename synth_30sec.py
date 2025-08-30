from pathlib import Path
from TTS.api import TTS
import numpy as np, soundfile as sf
MODEL="tts_models/en/vctk/vits"; SPEAKER="p225"; SECONDS=30
t=TTS(MODEL, gpu=False)
txt=("This is ODIADEV speaking with a clear, friendly American voice. "*20)
wav=t.tts(text=txt, speaker=SPEAKER); sr=t.synthesizer.output_sample_rate
target=int(sr*SECONDS)
out = wav[:target] if len(wav)>=target else np.concatenate([wav, np.zeros(target-len(wav), dtype=wav.dtype)])
out_path=Path.home()/ "Music" / "ODIADEV-Coqui-30s.wav"
sf.write(out_path, out, sr, format="WAV"); print(out_path)
