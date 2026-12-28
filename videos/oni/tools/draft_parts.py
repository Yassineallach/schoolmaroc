"""One act's draft with the voice, drawn in parts at the same time: python3 tools/draft_parts.py 2 [4]   (after . ./env.sh)
Same frames and same sound as tools/draft.py; the parts are joined without being encoded again."""
import os, subprocess, sys, importlib
import vox

n = sys.argv[1]; k = int(sys.argv[2]) if len(sys.argv) > 2 else 4
work = f'out/draft/_work{n}'; os.makedirs(work, exist_ok=True)
crf, preset = os.environ.get('VOX_CRF', '18'), os.environ.get('VOX_PRESET', 'medium')
m = importlib.import_module('act' + n)
N = int(round(m.END * vox.FPS))
cut = [N * i // k for i in range(k + 1)]

if len(sys.argv) > 3:                                   # one part
    i = int(sys.argv[3])
    p = subprocess.Popen(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{vox.W}x{vox.H}',
                          '-r', str(vox.FPS), '-i', '-', '-c:v', 'libx264', '-preset', preset, '-crf', crf, '-tune', 'animation',
                          '-profile:v', 'high', '-pix_fmt', 'yuv420p', f'{work}/part{i}.mp4'], stdin=subprocess.PIPE)
    for f in range(cut[i], cut[i + 1]):
        p.stdin.write(m.frame(f / vox.FPS).tobytes())
    p.stdin.close(); sys.exit(p.wait())

only = os.environ.get('DRAFT_ONLY')                     # DRAFT_ONLY=0,2: redraw these parts, keep the others from the last run
jobs = [subprocess.Popen([sys.executable, sys.argv[0], n, str(k), str(i)]) for i in range(k) if not only or str(i) in only.split(',')]
wav, full = f'{work}/mastered.wav', f'{work}/mastered_full.wav'
vox.master_audio(m.CLIPS, wav)
subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', wav, '-af', f'apad=whole_dur={m.END + 0.5:.3f}', full], check=True)
wav = vox._with_sfx(m.frame, m.END, full, work)
if any([j.wait() for j in jobs]): sys.exit('a part failed')
open(f'{work}/parts.txt', 'w').write(''.join(f"file 'part{i}.mp4'\n" for i in range(k)))
subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'concat', '-safe', '0', '-i', f'{work}/parts.txt', '-i', wav, '-c:v', 'copy',
                '-c:a', 'aac', '-b:a', os.environ.get('VOX_ABR', '192k'), '-shortest', '-movflags', '+faststart', f'out/draft/act{n}.mp4'], check=True)
print('done', N, 'frames')
