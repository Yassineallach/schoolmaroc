TITLE = 'Samouraïs, act 7 (planned): G82–G91, Himiko act 1 copied'
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from himiko_spread import spread
_notes = ['More and more in demand', 'Castles guarded more closely', 'Captured', 'Masters of martial arts', 'Taijutsu', 'Out of the fight, at once', 'Weapons training', 'Made for rooms and corridors', 'Makibishi', 'Against horsemen']
_codes = ['G82', 'G83', 'G84', 'G85', 'G86', 'G87', 'G88', 'G89', 'G90', 'G91']
# starts one Himiko act 1 first step (1950, -300) ×1.1 after the previous painting, G81 (100991, 13695)
PLAN = {c: v + (n,) for (c, v), n in zip(spread(_codes, (103136, 13365)).items(), _notes)}
