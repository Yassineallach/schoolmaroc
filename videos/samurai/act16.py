"""Acte 16 : Honda Tadakatsou et Sanada Youkimoura. Narration clips 154-168, paintings G187-G207. Paintings soak in;
words only for places, dates and names , written with the nib.
Camera: Himiko act 1's spread copied literally (tools/plan_act16.py), no pull-back; fit keeps
every painting whole in the frame.
"""
import sys
import importlib.util
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import soak as SK
import act1, act2, act3, act4, act5, act6, act7, act8, act9, act10, act11, act12, act13, act14, act15
from ta import chainer, fit
from soak import nib as write             # only places, dates and names

CLIPS = tuple(range(154, 169))
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = act1.ZF

_spec = importlib.util.spec_from_file_location('plan_act16', asset('../tools/plan_act16.py'))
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
    ('G187', "Honda Tadakatsu", t(154, 'Tadakatsou'), 150, 0, 1.03),
    ('G188', "55 campagnes", t(154, 'Au'), 150, 0, 1.03),
    ('G189', "en première ligne", t(155, 'On'), 150, 0, 1.03),
    ('G190', "au service d'Ieyasu", t(156, 'Il'), 150, 0, 1.03),
    ('G191', "un géant", t(157, 'Tadakatsou'), 150, 0, 1.03),
    ('G192', "Tonbo-giri", t(157, 'ce'), 150, 0, 1.03),
    ('G193', "le casque à bois de cerf", t(158, 'Il'), 150, 0, 1.03),
    ('G194', "samouraï parmi les samouraïs", t(159, 'Le'), 150, 0, 1.03),
    ('G195', "Sanada Yukimura", t(160, 'Sanada'), 150, 0, 1.03),
    ('G196', "le démon de la guerre", t(160, 'Il'), 150, 0, 1.03),
    ('G197', "Sanada et Tokugawa", t(161, 'Le'), 150, 0, 1.03),
    ('G198', "Hidetada sur le Nakasendō", t(162, 'Lors'), 150, 0, 1.03),
    ('G199', "Ueda", t(162, 'Youkimoura'), 150, 0, 1.03),
    ('G200', "le siège tient", t(163, 'Ils'), 150, 0, 1.03),
    ('G201', "trop tard pour Sekigahara", t(163, 'si'), 150, 0, 1.03),
    ('G202', "le serment", t(164, 'On'), 150, 0, 1.03),
    ('G203', "Osaka", t(165, 'Au'), 150, 0, 1.03),
    ('G204', "presque jusqu'à Ieyasu", t(166, 'Après'), 150, 0, 1.03),
    ('G205', "la chute", t(167, 'Yukimura,'), 150, 0, 1.03),
    ('G206', "le plus grand guerrier", t(167, 'Ses', 2), 150, 0, 1.03),
    ('G207', "Ieyasu, 1616", t(168, 'Tokougawa'), 0, 0, 1.05),
]

ENTRIES = []
L1 = act15.KEYS[-1]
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
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES + act3.ENTRIES + act4.ENTRIES + act5.ENTRIES + act6.ENTRIES + act7.ENTRIES + act8.ENTRIES + act9.ENTRIES + act10.ENTRIES + act11.ENTRIES + act12.ENTRIES + act13.ENTRIES + act14.ENTRIES + act15.ENTRIES, end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)

chain('G190', [(lambda at: write('Tokougawa Iéyassou', 72, 0.40, 0.10, at, frac='box'), t(156, 'Il') + 3.3)])
chain('G193', [(lambda at: write('Honda Tadakatsou', 76, 0.62, 0.14, at, frac='box'), t(158, 'Il') + 3.3)])
chain('G195', [(lambda at: write('Sanada Youkimoura', 72, 0.26, 0.14, at, frac='box'), t(160, 'Sanada') + 3.1)])
chain('G198', [(lambda at: write('1600', 84, 0.64, 0.10, at, frac='box'), t(162, 'Lors') + 3.3)])
chain('G199', [(lambda at: write('Ouéda', 84, 0.30, 0.14, at, frac='box'), t(162, 'Youkimoura') + 3.0)])
chain('G201', [(lambda at: write('Sékigahara', 80, 0.35, 0.12, at, frac='box'), t(163, 'si') + 3.0)])
chain('G203', [(lambda at: write('Ôsaka', 84, 0.66, 0.16, at, frac='box'), t(165, 'Au') + 3.3)])
chain('G207', [(lambda at: write('1616', 84, 0.22, 0.12, at, frac='box'), t(168, 'Tokougawa') + 3.3)])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
