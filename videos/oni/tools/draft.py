"""One act's draft with the voice: python3 tools/draft.py 1   (after . ./env.sh)"""
import sys, importlib, vox
n = sys.argv[1]; m = importlib.import_module('act' + n)
vox.render_video(m.frame, m.END, m.CLIPS, f'out/draft/act{n}.mp4', f'out/draft/_work{n}')
