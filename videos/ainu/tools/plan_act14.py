TITLE = 'Aïnous, outro (planned): O01–O06, Himiko act 1 copied (O03–O05 share one slot, as a row)'
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from himiko_spread import spread
# starts one Himiko act 1 first step (1950, -300) ×1.1 after act 13's last painting G117 (140764, 6573).
# Four Himiko slots: O01, O02, the row of three icons (bell, bubble, arrow: one per word, as in the
# Anunnaki outro), O06.
_s = spread(['O01', 'O02', 'ROW', 'O06'], (142909, 6243))
_rx, _ry, _ = _s.pop('ROW')
ROW = (_rx, _ry, 1.45)          # the camera frames the whole row like one painting of this size
PLAN = {'O01': _s['O01'] + ('explore this world',), 'O02': _s['O02'] + ('share to others',),
        'O03': (_rx - 640, _ry, 0.42, 'abonnement'), 'O04': (_rx, _ry, 0.42, 'commentaire'),
        'O05': (_rx + 640, _ry, 0.42, 'partage'), 'O06': _s['O06'] + ('si nombreux · merci',)}
