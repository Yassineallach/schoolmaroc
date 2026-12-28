TITLE = "Oni, the voiced outro: the Samouraïs film's paintings, Himiko act 1's path"
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from himiko_spread import spread
import plan_act4 as _p4
_x, _y = _p4.PLAN['G55'][:2]
_s = spread(['O01', 'O02', 'ROW', 'O06'], (_x + 1749, _y - 330))
# ROW: the camera frames the three icons (bell, bubble, arrow) like one painting
PLAN = {'O01': _s['O01'] + ('explorer ce monde',), 'O02': _s['O02'] + ('partager',),
        'ROW': _s['ROW'] + ('abonnement · commentaire · partage',), 'O06': _s['O06'] + ('si nombreux · merci',)}
