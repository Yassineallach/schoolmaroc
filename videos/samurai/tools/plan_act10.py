TITLE = 'Samouraïs, act 10 (planned): G117–G128, Himiko act 1 copied'
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from himiko_spread import spread
_notes = ['The kunoichi', 'Cooks and housekeepers', 'Musicians and dancers', 'Ninjutsu', 'Terror on the battlefield', 'Families of secret arts', 'Two great clans', 'Iga', 'Kōga, in Ōmi', 'Two terrains, two tactics', 'The legend of a secret war', 'Working together']
_codes = ['G117', 'G118', 'G119', 'G120', 'G121', 'G122', 'G123', 'G124', 'G125', 'G126', 'G127', 'G128']
# starts one Himiko act 1 first step (1950, -300) ×1.1 after the previous painting, G116 (145750, 18700)
PLAN = {c: v + (n,) for (c, v), n in zip(spread(_codes, (147895, 18370)).items(), _notes)}
