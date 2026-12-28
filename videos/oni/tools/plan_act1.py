TITLE = "Oni, act 1 (planned): G01–G08, Himiko act 1 copied"
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from himiko_spread import spread
_notes = ['above the roofs', 'bigger than any man', 'red or blue', 'the grin', 'never the same', 'his kills', 'strength', 'left behind']
_codes = [f'G{n:02d}' for n in range(1, 9)]
PLAN = {c: v + (n,) for (c, v), n in zip(spread(_codes, (0, 0)).items(), _notes)}
