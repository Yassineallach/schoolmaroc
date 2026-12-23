TITLE = 'Samouraïs, act 28 (planned): G391–G408, Himiko act 1 copied'
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from himiko_spread import spread
_notes = ['A short peace', 'The Tiger advances', 'The great rivalry', 'Tiger and Dragon', 'No winner', 'Kawanakajima, 1561', 'The camp is breached', 'The gap', 'Past the guards', 'Sword against fan', 'The guards return', 'Respect', 'Knowing the enemy', 'No more salt', 'Worth its weight', 'A gift from the enemy', 'The Tiger is moved', 'A truce']
_codes = ['G391', 'G392', 'G393', 'G394', 'G395', 'G396', 'G397', 'G398', 'G399', 'G400', 'G401', 'G402', 'G403', 'G404', 'G405', 'G406', 'G407', 'G408']
# starts one Himiko act 1 first step (1950, -300) ×1.1 after the previous act's last painting
PLAN = {c: v + (n,) for (c, v), n in zip(spread(_codes, (503096, 53691)).items(), _notes)}
