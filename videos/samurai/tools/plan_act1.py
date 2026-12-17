TITLE = 'Samouraïs, act 1 (planned): G01–G10, Himiko act 1 copied'
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from himiko_spread import spread
_notes = ['the legend', 'samurai today', 'celui qui sert', 'the tax collector', 'taking up arms',
          'refusing to pay', 'the duties', 'feared, hated', 'below the court', 'the daimyo hires']
_codes = [f'G{n:02d}' for n in range(1, 11)]
PLAN = {c: v + (n,) for (c, v), n in zip(spread(_codes, (0, 0)).items(), _notes)}
