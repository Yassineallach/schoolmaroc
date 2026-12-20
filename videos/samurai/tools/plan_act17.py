TITLE = 'Samouraïs, act 17 (planned): G208–G218, Himiko act 1 copied'
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from himiko_spread import spread
_notes = ['Oda Nobunaga, 1534', 'The fool of Owari', 'With the village boys', 'The dancer', 'The guns', 'Conquest', 'Lords defeated', 'Akechi Mitsuhide', 'Honno-ji surrounded', 'No way out', 'The temple burns']
_codes = ['G208', 'G209', 'G210', 'G211', 'G212', 'G213', 'G214', 'G215', 'G216', 'G217', 'G218']
# starts one Himiko act 1 first step (1950, -300) ×1.1 after the previous act's last painting
PLAN = {c: v + (n,) for (c, v), n in zip(spread(_codes, (266684, 29865)).items(), _notes)}
