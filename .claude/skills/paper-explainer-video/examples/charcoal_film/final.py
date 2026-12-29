"""The whole film: logo intro + acts 1-4 + the ending + end screen, one continuous score.   python3 final.py sound | join"""
import os, sys, subprocess, wave, numpy as np
from film_sound import HERE, O, SR, rd
INTRO, N = 127, [1228, 2377, 2309, 1818, 951, 300]; OUT = HERE + '/out'; ff = lambda *a: subprocess.run(['ffmpeg', '-y', '-v', 'error', *a], check=True); TOT = INTRO + sum(N)
if sys.argv[1] == 'sound':
    for f in ('sound', 'act2_sound', 'act3_sound', 'act4_sound', 'act5_sound'): subprocess.run([sys.executable, f'{HERE}/{f}.py'], check=True, env={**os.environ, 'STEMS': '1'})
    L = round(TOT / 30 * SR); v = np.zeros((L, 2), np.float32); s = np.zeros((L, 2), np.float32); k = int(1.1 * SR); f = np.linspace(1, 0, k)[:, None] ** 1.3
    i0 = rd(f'{O}/out/final/act0.mp4', 0, INTRO / 30).copy() * .55; q = int(.3 * SR); i0[-q:] *= np.linspace(1, 0, q)[:, None]; s[:len(i0)] += i0; p = INTRO
    for n in range(1, 6):
        z = np.load(f'{OUT}/act{n}_stems.npz'); i = round(p / 30 * SR); e = np.repeat(z['s'][:, None], 2, 1); e[-k:] *= f; m = min(len(e), L - i); v[i:i + m] += z['v'][:m]; s[i:i + m] += e[:m]; print('act', n, 'starts at', round(p / 30, 3)); p += N[n - 1]
    b = rd(f'{O}/out/score/bed.wav', 0, TOT / 30)[:L]; m = np.zeros((L, 2), np.float32); m[:len(b)] = b; env = np.convolve(np.pad(np.cumsum(np.abs(v).mean(1), dtype=np.float64), (4800, 4800), 'edge'), [1], 'same'); env = (env[9600:] - env[:-9600]) / 9600; m *= (1 - .45 * np.clip(env / .03, 0, 1))[:, None]
    x = np.tanh(v + m + s); q = int(.6 * SR); x[-q:] *= np.linspace(1, 0, q)[:, None]
    w = wave.open(f'{OUT}/film_raw.wav', 'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x.clip(-.99, .99) * 32767).astype('<i2').tobytes()); w.close()
    ff('-i', f'{OUT}/film_raw.wav', '-af', 'volume=5.2dB,alimiter=limit=0.76:level=false:attack=4:release=80', '-ar', '48000', '-c:a', 'pcm_s16le', f'{OUT}/film.wav'); os.remove(f'{OUT}/film_raw.wav')
else:
    ff('-i', f'{O}/out/final/act0.mp4', '-frames:v', str(INTRO), '-an', '-vf', 'fade=t=out:st=3.83:d=0.38', '-r', '30', '-c:v', 'libx264', '-crf', '14', '-preset', 'slow', '-pix_fmt', 'yuv420p', f'{OUT}/intro.mp4')
    F = [f'{OUT}/{n}.mp4' for n in ('intro', 'Acte1_fusain', 'act2', 'act3', 'act4', 'act5', 'end')]; g = ''.join(f'[{i}:v]setsar=1,fps=30,scale=in_color_matrix=bt601:out_color_matrix=bt709:flags=accurate_rnd+full_chroma_int,format=yuv420p[v{i}];' for i in range(7)) + ''.join(f'[v{i}]' for i in range(7)) + 'concat=n=7:v=1:a=0[v]'
    ff(*sum((['-i', f] for f in F), []), '-i', f'{OUT}/film.wav', '-filter_complex', g, '-map', '[v]', '-map', '7:a', '-c:v', 'libx264', '-crf', '15', '-preset', 'medium', '-maxrate', '45M', '-bufsize', '60M', '-pix_fmt', 'yuv420p', '-color_primaries', 'bt709', '-color_trc', 'bt709', '-colorspace', 'bt709', '-c:a', 'aac', '-b:a', '320k', '-movflags', '+faststart', f'{OUT}/film.mp4')
