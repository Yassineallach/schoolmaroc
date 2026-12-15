TITLE = 'Aïnous, act 12 (planned): G92–G110, Himiko act 1 copied'
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from himiko_spread import spread
_notes = ['Matsumae trade', 'outposts', 'dependence', 'slipping away', 'Russian ship', 'assimilation',
          'fishery labour', 'forced marriage', 'empty kotan', '1868', 'end of samurai', 'the decree',
          'une minorité', 'classroom', 'customs banned', 'no salmon', 'the canoe', 'assimilated', 'the insult']
_codes = [f'G{n}' for n in range(92, 111)]
# starts one Himiko act 1 first step (1950, -300) ×1.1 after act 11's last painting G91 (109128, 3515)
PLAN = {c: v + (n,) for (c, v), n in zip(spread(_codes, (111273, 3185)).items(), _notes)}
