"""The channel's end screen on the black ground of the film.   python3 endscreen.py OUT.mp4 | still t t ... OUT.png"""
import os, sys, subprocess; CWD = os.getcwd()
R = '/home/user/schoolmaroc/videos/oni'; SK = '/home/user/schoolmaroc/.claude/skills/paper-explainer-video/scripts'; os.environ.update(VOX_PROJECT=R, VOX_LANG='fr', VOX_LOOK='aquarelle'); sys.path[:0] = [SK, R]; os.chdir(R)
import numpy as np, cv2
import vox, brand, style as st
brand.CFG['outro']['env'] = 'charcoal'
OUTF = os.path.join(CWD, sys.argv[1]); D = 10.0; g = cv2.imread('/home/user/schoolmaroc/videos/oni_fusain/img/E00.png')[..., ::-1].astype(np.float32)
def frame(t):
    a = np.asarray(st.make_frame([(0.0, brand.outro_scene)], D, t, (45,)), np.float32)[..., :3]
    k = np.clip((np.abs(a - np.median(a.reshape(-1, 3), 0)).max(-1) - 14) / 26, 0, 1)[..., None]; k = cv2.GaussianBlur(k, (0, 0), .6)[..., None]; f = min(1, t / .5) * min(1, (D - t) / .5); return ((g * (1 - k) + a * k) * f).clip(0, 255).astype(np.uint8)
if sys.argv[1] == 'still':
    F = [cv2.resize(frame(float(x)), (640, 360), interpolation=cv2.INTER_AREA) for x in sys.argv[2:-1]]; cv2.imwrite(sys.argv[-1], np.hstack(F)[..., ::-1]); sys.exit()
q = subprocess.Popen(['ffmpeg', '-y', '-v', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', '1920x1080', '-r', '30', '-i', '-', '-c:v', 'libx264', '-crf', '14', '-preset', 'fast', '-pix_fmt', 'yuv420p', OUTF], stdin=subprocess.PIPE)
for i in range(300): q.stdin.write(frame(i / 30).tobytes())
q.stdin.close(); q.wait()
