"""When each word is said.   python3 tools/words.py 81 87"""
import sys, subprocess, numpy as np
from faster_whisper import WhisperModel
m = WhisperModel('large-v3-turbo', device='cpu', compute_type='int8', cpu_threads=4)
for k in range(int(sys.argv[1]), int(sys.argv[2]) + 1):
    a = np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', f'audio/{k}.wav', '-ac', '1', '-ar', '16000', '-f', 'f32le', '-'], capture_output=True).stdout, np.float32)
    s, _ = m.transcribe(a, language='fr', beam_size=5, word_timestamps=True); print(k, ' '.join(f'{w.word.strip()}@{w.start:.2f}' for x in s for w in x.words))
