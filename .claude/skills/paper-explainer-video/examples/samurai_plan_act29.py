TITLE = 'Samouraïs, act 29 (planned): G409–G420, Himiko act 1 copied'
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from himiko_spread import spread
_notes = ['The last victory', 'Back to the camp', 'The empty seat', 'The illness', 'The marksman', 'The rival weeps', 'Nothing stops Nobunaga', 'The Tedori river', 'Victory at the river', 'The last snow, 1578', 'Heroic and tragic', 'In another life']
_codes = ['G409', 'G410', 'G411', 'G412', 'G413', 'G414', 'G415', 'G416', 'G417', 'G418', 'G419', 'G420']
# starts one Himiko act 1 first step (1950, -300) ×1.1 after the previous act's last painting
PLAN = {c: v + (n,) for (c, v), n in zip(spread(_codes, (526042, 55473)).items(), _notes)}
