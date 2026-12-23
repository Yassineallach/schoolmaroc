TITLE = 'Samouraïs, act 30, outro (planned): O01, O02, the row O03–O05, O06, Himiko act 1 copied'
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from himiko_spread import spread
# starts one Himiko act 1 first step (1950, -300) ×1.1 after the previous act's last painting
_s = spread(['O01', 'O02', 'ROW', 'O06'], (542575, 56463))
# ROW: the camera frames the three icons (bell, bubble, arrow) like one painting of this size
PLAN = {'O01': _s['O01'] + ('explore this world',), 'O02': _s['O02'] + ('share to others',),
        'ROW': _s['ROW'][:2] + (1.45, 'abonnement · commentaire · partage'), 'O06': _s['O06'] + ('si nombreux · merci',)}
