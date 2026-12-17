TITLE = 'Samouraïs, act 2 (planned): G11–G21, Himiko act 1 copied'
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from himiko_spread import spread
_notes = ['1180: the Genpei war', '1185: Dan-no-ura', '1192: chogoun', 'Kamakura', 'the warriors rise',
          'Edo: a peasant\'s life', 'the noble bride', 'the son trained', 'armed or bare-handed', 'judo, aikido today',
          'paid in rice']
_codes = [f'G{n}' for n in range(11, 22)]
# starts one Himiko act 1 first step (1950, -300) ×1.1 after act 1's last painting G10 (10208, 1760)
PLAN = {c: v + (n,) for (c, v), n in zip(spread(_codes, (12353, 1430)).items(), _notes)}
