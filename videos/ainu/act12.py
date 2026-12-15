"""Acte 12 : Devenir japonais. Narration clips 109-120. Paintings soak in, words are written with the
nib in cursive. Every painting matches the narration under it, none held for long (4-9.6 s).
The camera is Himiko act 1's, copied literally: its steps and sizes in order, ×1.1 together
(tools/himiko_spread.py, plan tools/plan_act12.py); one eased travel per painting, then a slow push,
or a short pan where Himiko act 1 pans; no pull-back.
Wrong claims kept off screen: « 1806 » (1799/1807), « 80 000 → 15 000 », « 60 forts » (trading posts).
"""
import sys
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import soak as SK
import act1, act2, act3, act4, act5, act6, act7, act8, act9, act10, act11
from ta import chainer, fit
from soak import nib as write
sys.path.insert(0, 'tools')
from plan_act12 import PLAN

CLIPS = tuple(range(109, 121))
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
    ('G92', 'le commerce des Matsumae', t(109, 'Après')),
    ('G93', 'les avant-postes', t(109, 'en')),
    ('G94', 'la dépendance', t(110, 'mais')),
    ('G95', 'les terres échappent', t(110, 'au')),
    ('G96', 'le navire russe', t(111, 'L’Empire')),
    ('G97', 'assimilation forcée', t(111, 'et')),
    ('G98', 'la pêcherie', t(112, 'Les')),
    ('G99', 'mariages forcés', t(112, 'tandis')),
    ('G100', 'le kotan vide', t(113, 'Sous')),
    ('G101', '1868', t(114, 'L’année')),
    ('G102', 'la fin des samouraïs', t(114, 'au')),
    ('G103', 'le décret', t(115, 'Dans')),
    ('G104', 'les colons', t(116, 'À')),
    ('G105', "l'école", t(117, 'Les')),
    ('G106', 'coutumes interdites', t(118, 'Les')),
    ('G107', 'plus de saumon', t(119, 'Le')),
    ('G108', 'la pirogue interdite', t(119, 'la construction')),
    ('G109', 'assimilés', t(120, 'Pendant')),
    ('G110', "l'insulte", t(120, 'le mot')),
]

ENTRIES = []
L10 = act11.KEYS[-1]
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
                 + act6.ENTRIES + act7.ENTRIES + act8.ENTRIES + act9.ENTRIES + act10.ENTRIES
                 + act11.ENTRIES,
                 end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)

chain('G101', [(lambda at: write('1868', 84, 0.22, 0.10, at, frac='box'), t(114, 'mille'))])
chain('G104', [(lambda at: write('une minorité', 76, 0.50, 0.08, at, frac='box'), t(116, 'minorité'))])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
