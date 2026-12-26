"""Levels of the chapter-card cues: whole mix, and what a phone speaker plays (above 250 Hz)."""
import subprocess, sys, re
import numpy as np
for f in sys.argv[1:]:
    r = []
    for af in ('ebur128=peak=true', 'highpass=f=250,highpass=f=250,ebur128'):
        e = subprocess.run(['ffmpeg', '-i', f, '-af', af, '-f', 'null', '-'], capture_output=True, text=True).stderr
        r.append(float(re.findall(r'I:\s+(-?[\d.]+) LUFS', e)[-1]))
        if 'peak' in af: pk = re.findall(r'Peak:\s+(-?[\d.]+)', e)[-1]
    a = np.frombuffer(subprocess.run(['ffmpeg', '-loglevel', 'error', '-i', f, '-af', 'highpass=f=250,highpass=f=250', '-ac', '1', '-ar', '22050', '-f', 'f32le', '-'], capture_output=True).stdout, np.float32)
    h = 11025; env = [round(20 * np.log10(np.sqrt((a[i:i + h] ** 2).mean()) + 1e-6)) for i in range(0, min(len(a), 22050 * 10) - h + 1, h)]
    print(f, 'LUFS', r[0], 'phone', r[1], 'peak', pk, '\n   phone, every 0.5 s:', env)
