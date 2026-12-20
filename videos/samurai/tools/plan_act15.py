TITLE = 'Samouraïs, act 15 (planned): G175–G186, Himiko act 1 copied'
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from himiko_spread import spread
_notes = ['Date Masamune', 'Smallpox', 'Active and ambitious', 'First battle at fourteen', 'The crescent moon', 'The poisoned meal', 'The favoured brother', 'The One-Eyed Dragon', 'Castles and lands', 'Europeans welcome', 'The embassy sails', 'Rome']
_codes = ['G175', 'G176', 'G177', 'G178', 'G179', 'G180', 'G181', 'G182', 'G183', 'G184', 'G185', 'G186']
# starts one Himiko act 1 first step (1950, -300) ×1.1 after the previous painting, G174 (221375, 26235)
PLAN = {c: v + (n,) for (c, v), n in zip(spread(_codes, (223520, 25905)).items(), _notes)}
