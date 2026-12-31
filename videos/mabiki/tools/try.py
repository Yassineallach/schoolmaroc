"""One scene's moments, with the plain error if it breaks: python3 tools/try.py act4 34.0 36"""
import sys, os, importlib, traceback; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)) + '/..')
import charcoal as c, cv2, numpy as np
m = importlib.import_module(sys.argv[1]); c.setup(m.SC, m.CUTS, m.END, sys.argv[1])
for t in sys.argv[2:]:
    try: c.frame(float(t))
    except Exception: print(t, traceback.format_exc()[-700:])
