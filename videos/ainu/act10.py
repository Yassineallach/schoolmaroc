"""Acte 10 : La guerre de Shakushain. Narration clips 91-98. Paintings soak in, words are written with
the nib in cursive. Every painting matches the narration under it, none held for long. The camera is
Himiko's (the user: « keep the camera keys similar to the Himiko »): one spread composed by hand, sizes
varied, the camera travelling right and going up or down only on a word that motivates it, then one slow
push or pan per sentence; no pull-back. Plan: tools/plan_act10.py. Each painting stays whole (fit).

 91. Onibishi (G67, « Onibishi »), then level to Shakushain (G68): the two great chiefs side by side;
 92. down on « venus aux mains »: the cub refused (G69, « 1666 »); level to the poached crane (G70);
 93. the raid (G71); « jusque dans un camp minier »: the camp burns (G72);
 94-95. up on « moment décisif »: Shakushain, larger (G73, « Shakushain »: G68 has no white space); down on « au sud »: the Matsumae (G74);
 96. rising with the escalation: the war council (G75);
 97. rising: the nineteen tribes, larger (G76, « juin 1669 », « 19 tribus », « 3 000 guerriers »);
 98. level pan along the column (G77); down to the sea: ship and fort burn (G78).
"""
import sys
import importlib.util
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import soak as SK
import act1, act2, act3, act4, act5, act6, act7, act8, act9
from ta import chainer, fit
from soak import nib as write

CLIPS = tuple(range(91, 99))
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = act1.ZF

_spec = importlib.util.spec_from_file_location('plan_act10', asset('../tools/plan_act10.py'))
_p = importlib.util.module_from_spec(_spec); _spec.loader.exec_module(_p)
POS = {c: (x, y) for c, (x, y, s, _) in _p.PLAN.items()}
SCALE = {c: s for c, (x, y, s, _) in _p.PLAN.items()}
BD.LAYOUT.update(POS)

t = lambda c, w, n=1: cue(c, w, n)
E = BD.Entry
END = cue.total + 1.2

# (code, label, when said, drift dx, dy, push)
SEGS = [
    ('G67', 'Onibishi', t(91, 'Vers'), 150, 0, 1.03),
    ('G68', 'Shakushain', t(91, 'Shakushain,'), 0, 0, 1.06),
    ('G69', "l'ourson refusé", t(92, 'Leurs'), 150, 0, 1.03),
    ('G70', 'la grue', t(92, 'qu’un'), 150, 0, 1.03),
    ('G71', 'le raid', t(93, 'Le'), 150, 0, 1.03),
    ('G72', 'le camp minier brûle', t(93, 'Poursuivant'), 0, 0, 1.05),
    ('G73', 'Shakushain', t(94, 'Ce'), 0, -40, 1.06),
    ('G74', 'les Matsumae', t(95, 'mais'), 120, 0, 1.03),
    ('G75', 'la guerre déclarée', t(96, 'Le'), 0, -20, 1.05),
    ('G76', 'les dix-neuf tribus', t(97, 'En'), 0, 40, 1.03),
    ('G77', 'la piste de destruction', t(98, 'À'), 150, 0, 1.03),
    ('G78', 'forts et navires brûlent', t(98, 'détruisant'), 0, 0, 1.05),
]

ENTRIES = []
L9 = act9.KEYS[-1]
KEYS = [(0.0, L9[1], L9[2], L9[3]), (0.6, L9[1], L9[2], L9[3], 'drift')]
for i, (code, label, at, dx, dy, zm) in enumerate(SEGS):
    first = i == 0
    s = SCALE[code]
    ENTRIES.append(SK.soak(E(code, label, at + (1.8 if first else 1.0), scale=s), dur=2.2))
    x, y = POS[code]
    nxt = SEGS[i + 1][2] - 0.2 if i + 1 < len(SEGS) else END
    KEYS.append((at + (2.3 if first else 1.4), x - dx // 2, y - dy // 2, ZF / s, 'go'))
    KEYS.append((nxt, x + dx // 2, y + dy // 2, ZF / s * zm, 'drift'))
KEYS = fit(KEYS, scales=SCALE)
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES + act3.ENTRIES + act4.ENTRIES + act5.ENTRIES
                 + act6.ENTRIES + act7.ENTRIES + act8.ENTRIES + act9.ENTRIES, end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)

chain('G67', [(lambda at: write('Onibishi', 80, 0.20, 0.10, at, frac='box'), t(91, 'Onibishi,'))])
chain('G73', [(lambda at: write('Shakushain', 80, 0.20, 0.16, at, frac='box'), t(94, 'Shakushain'))])
chain('G69', [(lambda at: write('1666', 80, 0.18, 0.10, at, frac='box'), t(92, '-six,'))])
chain('G76', [(lambda at: write('juin 1669', 64, 0.84, 0.08, at, frac='box'), t(97, 'juin')),
              (lambda at: write('19 tribus', 56, 0.84, 0.155, at, frac='box'), t(97, 'tribus,')),
              (lambda at: write('3 000 guerriers', 56, 0.85, 0.23, at, frac='box'), t(97, 'guerriers.'))])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
