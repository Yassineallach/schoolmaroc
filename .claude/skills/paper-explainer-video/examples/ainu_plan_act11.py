TITLE = 'Aïnous, act 11 (planned): G79–G91, Himiko act 1 copied'
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from himiko_spread import spread
_notes = ['80 samouraïs', 'the flood', 'the volley', 'call for help', '700 soldats', 'the charge',
          'arrows vs armour', 'the surrender', 'gifts, feast', 'sake', 'traîtrise', 'the cup', '1672']
_codes = [f'G{n}' for n in range(79, 92)]
PLAN = {c: v + (n,) for (c, v), n in zip(spread(_codes, (95400, 600)).items(), _notes)}
