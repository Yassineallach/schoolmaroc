TITLE = 'Samouraïs, act 11 (planned): G129–G140, Himiko act 1 copied'
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from himiko_spread import spread
_notes = ['Hattori Hanzō', 'Born in Mikawa, of an Iga family', 'Trained as a child', 'In the service of Ieyasu', 'Hanzō the demon', 'The hostages saved', 'The crossing of Iga', 'A worry in peacetime', 'What the clans knew', 'Yoshimune creates the Oniwaban', 'A secret organisation', 'Spying on the lords']
_codes = ['G129', 'G130', 'G131', 'G132', 'G133', 'G134', 'G135', 'G136', 'G137', 'G138', 'G139', 'G140']
# starts one Himiko act 1 first step (1950, -300) ×1.1 after the previous painting, G128 (162283, 19690)
PLAN = {c: v + (n,) for (c, v), n in zip(spread(_codes, (164428, 19360)).items(), _notes)}
