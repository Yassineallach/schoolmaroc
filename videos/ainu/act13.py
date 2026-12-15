"""Acte 13 : Renaître de ses cendres. Narration clips 121-127, the last act of the story (the AX Lab outro
follows). Paintings soak in, words are written with the nib in cursive; none held for long.
The camera is Himiko act 1's, copied literally (tools/himiko_spread.py, plan tools/plan_act13.py).
Kept off screen: clip 125's « droit à leur mode de vie » (2008 was a Diet resolution; rights came in 2019).
"""
import sys
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import soak as SK
import act1, act2, act3, act4, act5, act6, act7, act8, act9, act10, act11, act12
from ta import chainer, fit
from soak import nib as write
sys.path.insert(0, 'tools')
from plan_act13 import PLAN

CLIPS = tuple(range(121, 128))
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
    ('G111', 'les survivants de Sakhaline', t(121, 'Ils')),
    ('G112', 'la Russie sollicitée', t(122, 'où')),
    ('G113', 'peu parmi beaucoup', t(123, 'Les')),
    ('G114', 'juin 2008', t(124, 'Il')),
    ('G115', 'la cérémonie du saumon', t(125, 'et')),
    ('G116', 'la broderie', t(126, 'mais')),
    ('G117', 'un avenir partagé', t(127, 'les')),
]

ENTRIES = []
L10 = act12.KEYS[-1]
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
                 + act11.ENTRIES + act12.ENTRIES,
                 end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)

chain('G113', [(lambda at: write('25 000', 80, 0.33, 0.13, at, frac='box'), t(123, 'vingt')),
               (lambda at: write('5 millions', 76, 0.66, 0.13, at, frac='box'), t(123, 'cinq millions'))])
chain('G114', [(lambda at: write('juin 2008', 84, 0.50, 0.12, at, frac='box'), t(125, 'juin'))])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
