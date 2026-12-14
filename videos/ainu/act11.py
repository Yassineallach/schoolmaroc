"""Acte 11 : Un festin pour une trahison. Narration clips 99-108. Paintings soak in, words are written
with the nib in cursive. Every painting matches the narration under it, none held for long.
The camera is Himiko act 1's, copied literally (the user: « I want them like Act 1 »): its steps and
sizes in order, scaled ×1.1 together (tools/himiko_spread.py, plan tools/plan_act11.py); one eased
travel per sentence, then a slow push, or a short pan where Himiko act 1 pans; no pull-back.

 99. the eighty samurai (« 80 samouraïs »); 100. the flood, then the volley and the retreat;
 101. the call for help; 102. the 700 soldiers land (« 700 soldats »); 103. the charge, then arrows
 against armour and muskets; 104. the surrender (« fin 1669 »); 105. the gifts and the feast, then the
 sake; 106-107. the mask of hospitality, the shadows behind the screen; 107-108. the overturned cup,
 smoke far off; 108. the submission (« 1672 »).
"""
import sys
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import soak as SK
import act1, act2, act3, act4, act5, act6, act7, act8, act9, act10
from ta import chainer, fit
from soak import nib as write
sys.path.insert(0, 'tools')
from plan_act11 import PLAN

CLIPS = tuple(range(99, 109))
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = act1.ZF

POS = {c: (x, y) for c, (x, y, s, _) in PLAN.items()}
SCALE = {c: s for c, (x, y, s, _) in PLAN.items()}
BD.LAYOUT.update(POS)

t = lambda c, w, n=1: cue(c, w, n)
E = BD.Entry
END = cue.total + 1.2

# Himiko act 1's moves on each drawing, in order: push, push, pan, push, push, push, push, pan, push, push
MOVE = [(0, 0, 1.05), (0, 0, 1.06), (300, 0, 1.03), (0, 0, 1.06), (0, 0, 1.05),
        (0, 0, 1.05), (0, 0, 1.06), (300, 0, 1.03), (0, 0, 1.06), (0, 0, 1.06)]
SEGS = [
    ('G79', 'quatre-vingts samouraïs', t(99, 'Les')),
    ('G80', 'la crue', t(100, 'Tandis')),
    ('G81', 'sous les mousquets', t(100, 'ce')),
    ('G82', "l'appel à l'aide", t(101, 'Malgré')),
    ('G83', 'sept cents soldats', t(102, 'Quelques')),
    ('G84', 'la charge', t(103, 'Les')),
    ('G85', 'flèches contre armures', t(103, 'flèches')),
    ('G86', 'la reddition', t(104, 'A')),
    ('G87', 'présents et festin', t(105, 'Les')),
    ('G88', 'le saké', t(105, 'au')),
    ('G89', "le masque de l'hospitalité", t(106, 'Mais')),
    ('G90', 'la coupe renversée', t(107, 'ils')),
    ('G91', 'la soumission', t(108, 'les')),
]

ENTRIES = []
L10 = act10.KEYS[-1]
KEYS = [(0.0, L10[1], L10[2], L10[3]), (0.6, L10[1], L10[2], L10[3], 'drift')]
for i, (code, label, at) in enumerate(SEGS):
    first = i == 0
    s = SCALE[code]
    dx, dy, zm = MOVE[i % 10]
    ENTRIES.append(SK.soak(E(code, label, at + (1.8 if first else 1.0), scale=s), dur=2.2))
    x, y = POS[code]
    nxt = SEGS[i + 1][2] - 0.2 if i + 1 < len(SEGS) else END
    KEYS.append((at + (2.3 if first else 1.4), x - dx // 2, y - dy // 2, ZF / s, 'go'))
    KEYS.append((nxt, x + dx // 2, y + dy // 2, ZF / s * zm, 'drift'))
KEYS = fit(KEYS, scales=SCALE)
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES + act3.ENTRIES + act4.ENTRIES + act5.ENTRIES
                 + act6.ENTRIES + act7.ENTRIES + act8.ENTRIES + act9.ENTRIES + act10.ENTRIES,
                 end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)

chain('G79', [(lambda at: write('80 samouraïs', 76, 0.47, 0.10, at, frac='box'), t(99, '-vingts'))])
chain('G83', [(lambda at: write('700 soldats', 76, 0.74, 0.10, at, frac='box'), t(102, '700'))])
chain('G86', [(lambda at: write('fin 1669', 80, 0.45, 0.10, at, frac='box'), t(104, 'mille'))])
chain('G91', [(lambda at: write('1672', 80, 0.42, 0.08, at, frac='box'), t(108, '1672,'))])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
