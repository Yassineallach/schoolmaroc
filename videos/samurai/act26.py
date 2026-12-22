"""Acte 26 : Le retour au monde. Narration clips 267-274, paintings G354-G366, ending on chapter card VII (C07). Paintings soak in;
words only for names and dates, written with the nib.
Camera: Himiko act 1's spread copied literally (tools/plan_act26.py), no pull-back; fit keeps
every painting whole in the frame.
"""
import sys
import importlib.util
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import soak as SK
import act1, act2, act3, act4, act5, act6, act7, act8, act9, act10, act11, act12, act13, act14, act15, act16, act17, act18, act19, act20, act21, act22, act23, act24, act25
from ta import chainer, fit
from soak import nib as write             # only places, dates and names

CLIPS = tuple(range(267, 275))
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = act1.ZF

_spec = importlib.util.spec_from_file_location('plan_act26', asset('../tools/plan_act26.py'))
_p = importlib.util.module_from_spec(_spec); _spec.loader.exec_module(_p)
_sp = importlib.util.spec_from_file_location('separate', asset('../tools/separate.py'))
_sep = importlib.util.module_from_spec(_sp); _sp.loader.exec_module(_sep)
POS = {c: _sep.POS[c] for c in _p.PLAN}        # Himiko's spread, steps lengthened so no neighbour shows at rest
SCALE = {c: s for c, (x, y, s, _) in _p.PLAN.items()}
BD.LAYOUT.update(POS)

t = lambda c, w, n=1: cue(c, w, n)
E = BD.Entry
CARD = cue.total + 0.6                  # chapter card VII after the narration (no voice)
END = CARD + 7.0

# (code, label, when said, drift dx, dy, push)
SEGS = [
    ('G354', 'tout le monde en veut', t(267, 'La'), 150, 0, 1.03),
    ('G355', 'Kounitomo et Sakaï', t(267, 'mis') + 1.1, 150, 0, 1.03),
    ('G356', "la paix d'Édo", t(268, 'Avec') + 0.8, 150, 0, 1.03),
    ('G357', 'les fusils dans la poussière', t(268, 'les') - 0.6, 150, 0, 1.03),
    ('G358', 'la chasse', t(268, 'Elles') + 0.3, 150, 0, 1.03),
    ('G359', 'le pays fermé', t(269, 'Pendant'), 150, 0, 1.03),
    ('G360', '1868', t(270, 'L’ère'), 150, 0, 1.03),
    ('G361', 'deux siècles de retard', t(271, 'Il'), 150, 0, 1.03),
    ('G362', 'la fin des samouraïs', t(272, 'Les'), 150, 0, 1.03),
    ('G363', "l'armée impériale", t(272, 'et') + 0.6, 150, 0, 1.03),
    ('G364', "la légende à l'écran", t(273, 'aujourd'), 150, 0, 1.03),
    ('G365', "ce que montre l'histoire", t(274, 'Mais,'), 150, 0, 1.03),
    ('G366', 'une arme qui change le monde', t(274, 'mais', 2), 150, 0, 1.03),
    ('C07', 'Le Tigre et le Dragon', CARD, 0, 0, 1.05),
]

ENTRIES = []
L1 = act25.KEYS[-1]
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
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES + act3.ENTRIES + act4.ENTRIES + act5.ENTRIES + act6.ENTRIES + act7.ENTRIES + act8.ENTRIES + act9.ENTRIES + act10.ENTRIES + act11.ENTRIES + act12.ENTRIES + act13.ENTRIES + act14.ENTRIES + act15.ENTRIES + act16.ENTRIES + act17.ENTRIES + act18.ENTRIES + act19.ENTRIES + act20.ENTRIES + act21.ENTRIES + act22.ENTRIES + act23.ENTRIES + act24.ENTRIES + act25.ENTRIES, end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)

chain('G355', [(lambda at: write('Kounitomo', 62, 0.25, 0.1, at, frac='box'), t(267, 'Kounitomo') - 1.0),
               (lambda at: write('Sakaï', 62, 0.27, 0.19, at, frac='box'), t(267, 'Sakaï.') - 0.4)])
chain('G356', [(lambda at: write('Édo', 110, 0.4, 0.14, at, frac='box'), t(268, 'Avec') + 2.4)])
chain('G360', [(lambda at: write('1868', 100, 0.32, 0.13, at, frac='box'), t(270, 'mille') + 0.2)])
chain('C07', [(lambda at: write('Le Tigre et le Dragon', 112, 0.465, 0.2, at, frac='box'), CARD + 2.4)])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
