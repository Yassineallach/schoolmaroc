TITLE = 'Samouraïs, act 9 (planned): G105–G116, Himiko act 1 copied'
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from himiko_spread import spread
_notes = ['Their own code', 'The Bansenshūkai', 'Meditation and breathing', 'The hand signs', 'Focus, and distraction', 'Assassination and sabotage', 'Dishonourable work', 'Despised, but indispensable', 'A serious threat', 'Generals killed', 'Fire and poison', 'Bombs at the gate']
_codes = ['G105', 'G106', 'G107', 'G108', 'G109', 'G110', 'G111', 'G112', 'G113', 'G114', 'G115', 'G116']
# starts one Himiko act 1 first step (1950, -300) ×1.1 after the previous painting, G104 (129217, 17710)
PLAN = {c: v + (n,) for (c, v), n in zip(spread(_codes, (131362, 17380)).items(), _notes)}
