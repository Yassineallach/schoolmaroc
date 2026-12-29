"""Every « mabiki », « Édo », « Gouo Djou » and « shintoïste » of the narration, to hear one after the other: out/noms.mp3"""
import json, os, re, subprocess, wave
import numpy as np
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', ''); W = json.load(open(D + 'timing/words.json')); out = []; t = 0; SR = 24000
def cut(n, a, b):
    global t
    w = wave.open(D + f'audio/{n}.wav'); x = np.frombuffer(w.readframes(w.getnframes()), '<i2').astype(np.float32); x = x[int(max(0, a - .45) * SR):int((b + .35) * SR)].copy(); f = int(.03 * SR); x[:f] *= np.linspace(0, 1, f); x[-f:] *= np.linspace(1, 0, f)
    out.extend([x, np.zeros(int(.7 * SR))]); r = t; t += len(x) / SR + .7; return r
for n in range(1, 88):
    ws = W[str(n)]
    for i, x in enumerate(ws):
        s = x['w'].lower()
        for k in ('mabiki', 'édo', 'dots', 'dôts', 'djou', 'goju', 'shinto', 'chinto'):
            if k in s: a = ws[i - 1]['s'] if k == 'djou' else x['s']; print(f'{cut(n, a, x["e"]):5.1f}s clip {n}: {x["w"]}'); break
a = np.concatenate(out); w = wave.open('/tmp/n.wav', 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(a.astype('<i2').tobytes()); w.close()
subprocess.run(['ffmpeg', '-y', '-v', 'error', '-i', '/tmp/n.wav', '-b:a', '128k', D + 'out/noms.mp3']); print(round(t), 's')
