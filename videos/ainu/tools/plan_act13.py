TITLE = 'Aïnous, act 13 (planned): G111–G117, Himiko act 1 copied'
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from himiko_spread import spread
_notes = ['Sakhalin survivors', 'asking Russia', '25 000 · 5 millions', 'juin 2008', 'salmon ceremony',
          'the embroidery', 'shared future']
_codes = [f'G{n}' for n in range(111, 118)]
# starts one Himiko act 1 first step (1950, -300) ×1.1 after act 12's last painting G110 (131744, 6705)
PLAN = {c: v + (n,) for (c, v), n in zip(spread(_codes, (133889, 6375)).items(), _notes)}
