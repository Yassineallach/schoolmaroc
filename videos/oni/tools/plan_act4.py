TITLE = "Oni, act 4 (planned): G43–G55, Himiko act 1's path (G54 has no place of its own: G53 becomes it)"
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from himiko_spread import spread
import plan_act3 as _p3
_notes = ['the emperor hears of it', 'what the people suffer', 'the order', "at the demon's gate", 'poison in the sake', 'the sleepers', 'the sword is raised',
          'the head', 'the bite', 'where no one will look', 'terror, then luck', 'the guardian of the house']
_codes = [f'G{n}' for n in range(43, 54)] + ['G55']
_x, _y, _ = _p3.spread(_p3._codes, (_p3._x + 1749, _p3._y - 330))['G42']
PLAN = {c: v + (n,) for (c, v), n in zip(spread(_codes, (_x + 1749, _y - 330)).items(), _notes)}
