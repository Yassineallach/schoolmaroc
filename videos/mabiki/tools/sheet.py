"""A sheet of a rendered film: python3 tools/sheet.py out/act1.mp4 1.5 [from to] -> out/sheet.png, five across, the time under each."""
import sys, os, subprocess, numpy as np, cv2
f, st = sys.argv[1], float(sys.argv[2]); a, b = (float(sys.argv[3]), float(sys.argv[4])) if len(sys.argv) > 4 else (0, 9999)
r = subprocess.run(['ffmpeg', '-v', 'error', '-ss', str(a), '-i', f] + (['-t', str(b - a)] if b < 9999 else []) + ['-vf', f'fps=1/{st}:start_time=0:round=up,scale=480:270', '-f', 'rawvideo', '-pix_fmt', 'bgr24', '-'], capture_output=True).stdout
F = np.frombuffer(r, np.uint8).reshape(-1, 270, 480, 3); n = 4; S = np.zeros((270 * -(-len(F) // n), 480 * n, 3), np.uint8)
for i, p in enumerate(F): p = p.copy(); cv2.putText(p, f'{a + i * st:.1f}', (6, 262), 0, .55, (0, 255, 255), 1, cv2.LINE_AA); S[i // n * 270:i // n * 270 + 270, i % n * 480:i % n * 480 + 480] = p
cv2.imwrite(os.path.dirname(f) + '/sheet.png', S)
