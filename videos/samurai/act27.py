"""Acte 27 : Le Tigre et le Dragon. Narration clips 275-290, paintings G367-G390. Paintings soak in;
words only for names and dates, written with the nib.
Camera: Himiko act 1's spread copied literally (tools/plan_act27.py), no pull-back; fit keeps
every painting whole in the frame.
"""
import sys
import importlib.util
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import soak as SK
import act1, act2, act3, act4, act5, act6, act7, act8, act9, act10, act11, act12, act13, act14, act15, act16, act17, act18, act19, act20, act21, act22, act23, act24, act25, act26
from ta import chainer, fit
from soak import nib as write             # only places, dates and names

CLIPS = tuple(range(275, 291))
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = act1.ZF

_spec = importlib.util.spec_from_file_location('plan_act27', asset('../tools/plan_act27.py'))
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
    ('G367', 'le bruit des sabres', t(275, 'Sur'), 150, 0, 1.03),
    ('G368', "un nom dans l'histoire", t(276, 'Certains'), 150, 0, 1.03),
    ('G369', 'Takéda Chinnguèn', t(277, 'fut') - 0.7, 150, 0, 1.03),
    ('G370', 'la province de Kaï', t(278, 'est') - 0.6, 150, 0, 1.03),
    ('G371', "formé dès l'enfance", t(278, 'Il'), 150, 0, 1.03),
    ('G372', 'le jeune stratège', t(279, 'Dans'), 150, 0, 1.03),
    ('G373', 'la première campagne', t(279, 'quinze') - 0.3, 150, 0, 1.03),
    ('G374', 'contre son père', t(280, 'Mais,'), 150, 0, 1.03),
    ('G375', 'la porte fermée', t(280, 'un') - 0.4, 150, 0, 1.03),
    ('G376', 'chef du clan', t(281, 'ainsi') - 0.4, 150, 0, 1.03),
    ('G377', 'à la tête de la charge', t(282, 'Takéda'), 150, 0, 1.03),
    ('G378', 'musique et poésie', t(282, 'audacieux,') + 0.7, 150, 0, 1.03),
    ('G379', 'la crinière blanche', t(283, 'On') + 0.5, 150, 0, 1.03),
    ('G380', 'quarante-neuf ans', t(284, 'Lorsque'), 150, 0, 1.03),
    ('G381', 'la campagne de Nobounaga', t(284, 'Oda') - 0.2, 150, 0, 1.03),
    ('G382', 'Ouésougui Kènchine', t(285, 'Ouésougui') + 0.2, 150, 0, 1.03),
    ('G383', 'le cheval sans cavalier', t(286, 'Son'), 150, 0, 1.03),
    ('G384', 'le temple', t(287, 'Kènchine'), 150, 0, 1.03),
    ('G385', 'le retour', t(287, 'quatorze') - 0.4, 150, 0, 1.03),
    ('G386', 'le frère aîné', t(288, 'Il') + 0.6, 150, 0, 1.03),
    ('G387', "le commerce d'Étchigo", t(288, 'Dans'), 150, 0, 1.03),
    ('G388', 'les nouveaux édifices', t(288, 'et') - 0.4, 150, 0, 1.03),
    ('G389', 'le dieu de la guerre', t(289, 'était') - 0.4, 150, 0, 1.03),
    ('G390', "le Dragon d'Étchigo", t(290, 'qualités') - 0.2, 0, 0, 1.05),
]

ENTRIES = []
L1 = act26.KEYS[-1]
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
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES + act3.ENTRIES + act4.ENTRIES + act5.ENTRIES + act6.ENTRIES + act7.ENTRIES + act8.ENTRIES + act9.ENTRIES + act10.ENTRIES + act11.ENTRIES + act12.ENTRIES + act13.ENTRIES + act14.ENTRIES + act15.ENTRIES + act16.ENTRIES + act17.ENTRIES + act18.ENTRIES + act19.ENTRIES + act20.ENTRIES + act21.ENTRIES + act22.ENTRIES + act23.ENTRIES + act24.ENTRIES + act25.ENTRIES + act26.ENTRIES, end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)

chain('G369', [(lambda at: write('Takéda Chinnguèn', 84, 0.27, 0.16, at, frac='box'), t(277, 'qui') - 0.2)])
chain('G370', [(lambda at: write('Kaï', 120, 0.24, 0.17, at, frac='box'), t(278, 'province') - 0.1)])
chain('G382', [(lambda at: write('Ouésougui Kènchine', 70, 0.285, 0.13, at, frac='box'), t(285, 'puissant') + 0.3),
               (lambda at: write('Étchigo', 66, 0.27, 0.3, at, frac='box'), t(285, 'd’Étchigo') - 0.2)])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
