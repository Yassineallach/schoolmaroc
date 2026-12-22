"""Acte 25 : Nagachino. Narration clips 257-266, paintings G338-G353. Paintings soak in;
words only for names and dates, written with the nib.
Camera: Himiko act 1's spread copied literally (tools/plan_act25.py), no pull-back; fit keeps
every painting whole in the frame.
"""
import sys
import importlib.util
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import soak as SK
import act1, act2, act3, act4, act5, act6, act7, act8, act9, act10, act11, act12, act13, act14, act15, act16, act17, act18, act19, act20, act21, act22, act23, act24
from ta import chainer, fit
from soak import nib as write             # only places, dates and names

CLIPS = tuple(range(257, 267))
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = act1.ZF

_spec = importlib.util.spec_from_file_location('plan_act25', asset('../tools/plan_act25.py'))
_p = importlib.util.module_from_spec(_spec); _spec.loader.exec_module(_p)
_sp = importlib.util.spec_from_file_location('separate', asset('../tools/separate.py'))
_sep = importlib.util.module_from_spec(_sp); _sp.loader.exec_module(_sep)
POS = {c: _sep.POS[c] for c in _p.PLAN}        # Himiko's spread, steps lengthened so no neighbour shows at rest
SCALE = {c: s for c, (x, y, s, _) in _p.PLAN.items()}
BD.LAYOUT.update(POS)

t = lambda c, w, n=1: cue(c, w, n)
E = BD.Entry
END = cue.total + 1.2

# (code, label, when said, drift dx, dy, push)
SEGS = [
    ('G338', 'un fusil pour tous les temps', t(257, 'Les'), 150, 0, 1.03),
    ('G339', 'une pluie de balles', t(258, 'La'), 150, 0, 1.03),
    ('G340', 'chaque matin, le tir', t(259, 'Les'), 150, 0, 1.03),
    ('G341', 'aucun refus', t(260, 'Et'), 150, 0, 1.03),
    ('G342', 'un instrument de plus', t(260, 'Pour'), 150, 0, 1.03),
    ('G343', 'le plus grand honneur', t(261, 'Le'), 150, 0, 1.03),
    ('G344', 'sabre ou fusil', t(261, 'Pour'), 150, 0, 1.03),
    ('G345', 'le gros canon', t(262, 'Les'), 150, 0, 1.03),
    ('G346', 'le canon à main', t(262, 'un'), 150, 0, 1.03),
    ('G347', 'tous ensemble', t(263, 'Malgré'), 150, 0, 1.03),
    ('G348', 'la passion de Nobounaga', t(264, 'Oda'), 150, 0, 1.03),
    ('G349', 'Nagachino', t(264, 'Il'), 150, 0, 1.03),
    ('G350', 'Takéda Katsouyori', t(264, 'où') + 0.5, 150, 0, 1.03),
    ('G351', 'la cavalerie des Takéda', t(265, 'La'), 150, 0, 1.03),
    ('G352', 'les tireurs de Nobounaga', t(265, 'Pourtant,'), 150, 0, 1.03),
    ('G353', 'la défaite', t(266, 'Cette'), 0, 0, 1.05),
]

ENTRIES = []
L1 = act24.KEYS[-1]
KEYS = [(0.0, L1[1], L1[2], L1[3]), (0.6, L1[1], L1[2], L1[3], 'drift')]
for i, (code, label, at, dx, dy, zm) in enumerate(SEGS):
    first = i == 0
    s = SCALE[code]
    x, y = POS[code]
    nxt = SEGS[i + 1][2] - 0.2 if i + 1 < len(SEGS) else END
    # short clips soak in faster, so the painting is whole before the camera leaves
    ENTRIES.append(SK.soak(E(code, label, at + (1.8 if first else 1.0), scale=s), dur=2.2 if nxt - at > 4.8 else 1.4))
    KEYS.append((at + (2.3 if first else 1.4), x - dx // 2, y - dy // 2, ZF / s, 'go'))
    KEYS.append((nxt, x + dx // 2, y + dy // 2, ZF / s * zm, 'drift'))
KEYS = fit(KEYS, scales=SCALE)
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES + act3.ENTRIES + act4.ENTRIES + act5.ENTRIES + act6.ENTRIES + act7.ENTRIES + act8.ENTRIES + act9.ENTRIES + act10.ENTRIES + act11.ENTRIES + act12.ENTRIES + act13.ENTRIES + act14.ENTRIES + act15.ENTRIES + act16.ENTRIES + act17.ENTRIES + act18.ENTRIES + act19.ENTRIES + act20.ENTRIES + act21.ENTRIES + act22.ENTRIES + act23.ENTRIES + act24.ENTRIES, end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)

chain('G349', [(lambda at: write('Nagachino', 92, 0.2, 0.13, at, frac='box'), t(264, 'Nagachino,') - 1.0),
               (lambda at: write('1575', 84, 0.2, 0.25, at, frac='box'), t(264, 'mille') - 0.5)])
chain('G350', [(lambda at: write('Takéda Katsouyori', 76, 0.26, 0.15, at, frac='box'), t(264, 'Takéda', 2) - 0.4)])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
