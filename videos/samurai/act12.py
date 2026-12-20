"""Acte 12 : La légende. Narration clips 119-126, paintings G141-G150, ending on chapter card III (C03, « Les grands samouraïs »). Paintings soak in;
words only for places, dates and names , written with the nib.
Camera: Himiko act 1's spread copied literally (tools/plan_act12.py), no pull-back; fit keeps
every painting whole in the frame.
"""
import sys
import importlib.util
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import soak as SK
import act1, act2, act3, act4, act5, act6, act7, act8, act9, act10, act11
from ta import chainer, fit
from soak import nib as write             # only places, dates and names

CLIPS = tuple(range(119, 127))
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = act1.ZF

_spec = importlib.util.spec_from_file_location('plan_act12', asset('../tools/plan_act12.py'))
_p = importlib.util.module_from_spec(_spec); _spec.loader.exec_module(_p)
_sp = importlib.util.spec_from_file_location('separate', asset('../tools/separate.py'))
_sep = importlib.util.module_from_spec(_sp); _sp.loader.exec_module(_sep)
POS = {c: _sep.POS[c] for c in _p.PLAN}        # Himiko's spread, steps lengthened so no neighbour shows at rest
SCALE = {c: s for c, (x, y, s, _) in _p.PLAN.items()}
BD.LAYOUT.update(POS)

t = lambda c, w, n=1: cue(c, w, n)
E = BD.Entry
CARD = cue.total + 0.6                  # chapter card III after the narration (no voice)
END = CARD + 7.0

# (code, label, when said, drift dx, dy, push)
SEGS = [
    ('G141', "Meiji", t(119, 'Cette'), 150, 0, 1.03),
    ('G142', "en Amérique", t(119, 'On'), 150, 0, 1.03),
    ('G143', "plus d’armes", t(120, 'Les') - 1.84, 150, 0, 1.03),
    ('G144', "des temps durs", t(120, 'En'), 150, 0, 1.03),
    ('G145', "nouveaux noms", t(121, 'Beaucoup'), 150, 0, 1.03),
    ('G146', "la magie", t(122, 'C'), 150, 0, 1.03),
    ('G147', "voler, courir sur l’eau", t(123, 'Les'), 150, 0, 1.03),
    ('G148', "Mandchourie", t(124, 'Lors'), 150, 0, 1.03),
    ('G149', "les anciens noms", t(125, 'Les'), 150, 0, 1.03),
    ('G150', "encore parmi nous", t(126, 'Il'), 0, 0, 1.05),
    ('C03', "Les grands samouraïs", CARD, 0, 0, 1.05),
]

ENTRIES = []
L1 = act11.KEYS[-1]
KEYS = [(0.0, L1[1], L1[2], L1[3]), (0.6, L1[1], L1[2], L1[3], 'drift')]
for i, (code, label, at, dx, dy, zm) in enumerate(SEGS):
    first = i == 0
    s = SCALE[code]
    ENTRIES.append(SK.soak(E(code, label, at + (1.8 if first else 1.0), scale=s), dur=2.2))
    x, y = POS[code]
    nxt = SEGS[i + 1][2] - 0.2 if i + 1 < len(SEGS) else END
    KEYS.append((at + (2.3 if first else 1.4), x - dx // 2, y - dy // 2, ZF / s, 'go'))
    KEYS.append((nxt, x + dx // 2, y + dy // 2, ZF / s * zm, 'drift'))
KEYS = fit(KEYS, scales=SCALE)
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES + act3.ENTRIES + act4.ENTRIES + act5.ENTRIES + act6.ENTRIES + act7.ENTRIES + act8.ENTRIES + act9.ENTRIES + act10.ENTRIES + act11.ENTRIES, end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)

chain('G148', [(lambda at: write('Mandchourie', 84, 0.16, 0.12, at, frac='box'), t(124, 'Lors') + 3.3),
              (lambda at: write('1931', 84, 0.56, 0.12, at, frac='box'), t(124, 'Lors') + 4.0)])

chain('C03', [(lambda at: write('Les grands samouraïs', 120, 0.24, 0.14, at, frac='box'), CARD + 2.4)])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
