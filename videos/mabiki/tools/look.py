"""Full-size frames of an act: python3 tools/look.py act1 47 50.2 -> out/look_*.png"""
import sys, os, importlib; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)) + '/..')
import charcoal as c, cv2
from multiprocessing import Pool
m = importlib.import_module(sys.argv[1]); c.setup(m.SC, m.CUTS, m.END, sys.argv[1])
def f(t): cv2.imwrite(f'{c.OUT}/look_{t}.png', c.frame(float(t))[..., ::-1])
if __name__ == '__main__':
    with Pool(4) as p: p.map(f, sys.argv[2:], 1)
