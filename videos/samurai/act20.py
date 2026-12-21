"""Acte 20 : Les quarante-sept rônine. Narration clips 204-214, paintings G252-G268 (G261 comes before G260), ending on chapter card V (C05). Paintings soak in;
words only for names and dates, written with the nib.
Camera: Himiko act 1's spread copied literally (tools/plan_act20.py), no pull-back; fit keeps
every painting whole in the frame.
"""
import sys
import importlib.util
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import soak as SK
import act1, act2, act3, act4, act5, act6, act7, act8, act9, act10, act11, act12, act13, act14, act15, act16, act17, act18, act19
from ta import chainer, fit
from soak import nib as write             # only places, dates and names

CLIPS = tuple(range(204, 215))
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = act1.ZF

_spec = importlib.util.spec_from_file_location('plan_act20', asset('../tools/plan_act20.py'))
_p = importlib.util.module_from_spec(_spec); _spec.loader.exec_module(_p)
_sp = importlib.util.spec_from_file_location('separate', asset('../tools/separate.py'))
_sep = importlib.util.module_from_spec(_sp); _sp.loader.exec_module(_sep)
POS = {c: _sep.POS[c] for c in _p.PLAN}        # Himiko's spread, steps lengthened so no neighbour shows at rest
SCALE = {c: s for c, (x, y, s, _) in _p.PLAN.items()}
BD.LAYOUT.update(POS)

t = lambda c, w, n=1: cue(c, w, n)
E = BD.Entry
CARD = cue.total + 0.6                  # chapter card V after the narration (no voice)
END = CARD + 7.0

# (code, label, when said, drift dx, dy, push)
SEGS = [
    ('G252', "le défi", t(204, 'Pour'), 150, 0, 1.03),
    ('G253', "remarqué par un seigneur", t(205, 'De'), 150, 0, 1.03),
    ('G254', "collecteur d'impôts", t(206, 'Les'), 150, 0, 1.03),
    ('G255', "l'embuscade", t(207, 'Dans'), 150, 0, 1.03),
    ('G256', "la revanche", t(207, 'voler'), 150, 0, 1.03),
    ('G257', "les quarante-sept", t(208, 'L'), 150, 0, 1.03),
    ('G258', "l'ordre", t(209, 'Dans'), 150, 0, 1.03),
    ('G259', "l'agression", t(209, 'après'), 150, 0, 1.03),
    ('G261', "le départ du château", t(210, 'Les'), 150, 0, 1.03),
    ('G260', "le serment", t(210, 'devenant'), 150, 0, 1.03),
    ('G262', "le plan", t(211, 'Refusant'), 150, 0, 1.03),
    ('G263', "l'assaut", t(212, 'Lorsqu’ils'), 150, 0, 1.03),
    ('G264', "les gardes", t(212, 'Les', 2), 150, 0, 1.03),
    ('G265', "la tombe", t(213, 'Après'), 150, 0, 1.03),
    ('G266', "l'honneur", t(213, 'Le', 2), 150, 0, 1.03),
    ('G267', "le théâtre", t(214, 'L’histoire'), 150, 0, 1.03),
    ('G268', "l'exemple", t(214, 'On'), 0, 0, 1.05),
    ('C05', "Les moines-guerriers", CARD, 0, 0, 1.05),
]

ENTRIES = []
L1 = act19.KEYS[-1]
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
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES + act3.ENTRIES + act4.ENTRIES + act5.ENTRIES + act6.ENTRIES + act7.ENTRIES + act8.ENTRIES + act9.ENTRIES + act10.ENTRIES + act11.ENTRIES + act12.ENTRIES + act13.ENTRIES + act14.ENTRIES + act15.ENTRIES + act16.ENTRIES + act17.ENTRIES + act18.ENTRIES + act19.ENTRIES, end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)

chain('G258', [(lambda at: write('Asano', 92, 0.80, 0.10, at, frac='box'), t(209, 'Dans') + 2.5)])
chain('G259', [(lambda at: write('Kira', 58, 0.660, 0.175, at, frac='box'), t(209, 'après') + 2.5)])
chain('G266', [(lambda at: write('1703', 92, 0.20, 0.14, at, frac='box'), t(213, 'Le', 2) + 3.3)])
chain('C05', [(lambda at: write('Les moines-guerriers', 88, 0.265, 0.17, at, frac='box'), CARD + 2.4)])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
