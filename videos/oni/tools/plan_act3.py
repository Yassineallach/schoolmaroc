TITLE = "Oni, act 3 (planned): G25–G42, Himiko act 1 copied"
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from himiko_spread import spread
import plan_act2 as _p2
_notes = ['the most famous of all', 'the orphan', 'a monk too young', 'always fighting', 'the drunken boy', 'a night of festival', 'out of the dark',
          'it will not come off', 'no one helps', 'the heart of an oni', 'into the mountains', 'alone with his hatred', 'black magic', 'taken on the road',
          'the lair', 'stronger every year', 'the others come', 'an army of demons']
_codes = [f'G{n}' for n in range(25, 43)]
_x, _y, _ = _p2.spread(_p2._codes, (_p2._x + 1749, _p2._y - 330))['G24']
PLAN = {c: v + (n,) for (c, v), n in zip(spread(_codes, (_x + 1749, _y - 330)).items(), _notes)}
