"""Acte 21 : Les sôhei. Narration clips 215-227, paintings G269-G289. Paintings soak in;
words only for names and dates, written with the nib.
Camera: Himiko act 1's spread copied literally (tools/plan_act21.py), no pull-back; fit keeps
every painting whole in the frame.
"""
import sys
import importlib.util
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import soak as SK
import act1, act2, act3, act4, act5, act6, act7, act8, act9, act10, act11, act12, act13, act14, act15, act16, act17, act18, act19, act20
from ta import chainer, fit
from soak import nib as write             # only places, dates and names

CLIPS = tuple(range(215, 228))
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = act1.ZF

_spec = importlib.util.spec_from_file_location('plan_act21', asset('../tools/plan_act21.py'))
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
    ('G269', 'la bataille', t(215, 'Au'), 150, 0, 1.03),
    ('G270', 'le village fortifié', t(215, 'qui'), 150, 0, 1.03),
    ('G271', 'la classe guerrière', t(216, 'La'), 150, 0, 1.03),
    ('G272', 'la cour', t(216, 'Les'), 150, 0, 1.03),
    ('G273', 'les rivaux', t(217, 'Les'), 150, 0, 1.03),
    ('G274', 'la population', t(218, 'Les'), 150, 0, 1.03),
    ('G275', 'les brigands', t(218, 'Les', 2), 150, 0, 1.03),
    ('G276', "l'entraînement", t(219, 'La'), 150, 0, 1.03),
    ('G277', 'un passé violent', t(220, 'Cela'), 150, 0, 1.03),
    ('G278', 'du sabre à la prière', t(220, 'ou'), 150, 0, 1.03),
    ('G279', 'les sôhei', t(221, 'Vers'), 150, 0, 1.03),
    ('G280', 'redoutés', t(221, 'Ils'), 150, 0, 1.03),
    ('G281', 'divisés', t(222, 'Les'), 150, 0, 1.03),
    ('G282', 'le chef régional', t(222, 'Ils'), 150, 0, 1.03),
    ('G283', 'une armée', t(223, 'Certains'), 150, 0, 1.03),
    ('G284', 'les trois temples', t(223, 'Les'), 150, 0, 1.03),
    ('G285', 'la forteresse', t(224, 'Beaucoup'), 150, 0, 1.03),
    ('G286', 'les yamabushi', t(225, 'Il'), 150, 0, 1.03),
    ('G287', 'les ermites', t(226, 'Les'), 150, 0, 1.03),
    ('G288', 'le rituel du feu', t(227, 'De'), 150, 0, 1.03),
    ('G289', "l'exorcisme", t(227, 'impliquaient'), 0, 0, 1.05),
]

ENTRIES = []
L1 = act20.KEYS[-1]
KEYS = [(0.0, L1[1], L1[2], L1[3]), (0.6, L1[1], L1[2], L1[3], 'drift')]
for i, (code, label, at, dx, dy, zm) in enumerate(SEGS):
    first = i == 0
    s = SCALE[code]
    x, y = POS[code]
    nxt = SEGS[i + 1][2] - 0.2 if i + 1 < len(SEGS) else END
    # short clips soak in faster, so the painting is whole before the camera leaves
    ENTRIES.append(SK.soak(E(code, label, at + (1.8 if first else 1.0), scale=s), dur=2.2 if nxt - at > 4.8 and code != 'G284' else 1.4))
    KEYS.append((at + (2.3 if first else 1.4), x - dx // 2, y - dy // 2, ZF / s, 'go'))
    KEYS.append((nxt, x + dx // 2, y + dy // 2, ZF / s * zm, 'drift'))
KEYS = fit(KEYS, scales=SCALE)
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES + act3.ENTRIES + act4.ENTRIES + act5.ENTRIES + act6.ENTRIES + act7.ENTRIES + act8.ENTRIES + act9.ENTRIES + act10.ENTRIES + act11.ENTRIES + act12.ENTRIES + act13.ENTRIES + act14.ENTRIES + act15.ENTRIES + act16.ENTRIES + act17.ENTRIES + act18.ENTRIES + act19.ENTRIES + act20.ENTRIES, end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)

chain('G279', [(lambda at: write('10e siècle', 84, 0.18, 0.14, at, frac='box'), t(221, 'dixième'))])
chain('G284', [(lambda at: write('Ènryakou-dji', 52, 0.185, 0.105, at, frac='box'), t(223, 'Les')),      # west of Mount Hiei's top
               (lambda at: write('Tôdaï-dji', 60, 0.33, 0.785, at, frac='box'), t(223, 'Todaiji,')),
               (lambda at: write('Mii-déra', 60, 0.78, 0.36, at, frac='box'), t(223, 'Midera,'))])        # on the lake it stands by

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
