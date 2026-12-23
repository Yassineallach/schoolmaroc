"""Acte 28 : Le duel. Narration clips 291-302, paintings G391-G408. Paintings soak in;
words only for names and dates, written with the nib.
Camera: Himiko act 1's spread copied literally (tools/plan_act28.py), no pull-back; fit keeps
every painting whole in the frame.
"""
import sys
import importlib.util
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import soak as SK
import act1, act2, act3, act4, act5, act6, act7, act8, act9, act10, act11, act12, act13, act14, act15, act16, act17, act18, act19, act20, act21, act22, act23, act24, act25, act26, act27
from ta import chainer, fit
from soak import nib as write             # only places, dates and names

CLIPS = tuple(range(291, 303))
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = act1.ZF

_spec = importlib.util.spec_from_file_location('plan_act28', asset('../tools/plan_act28.py'))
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
    ('G391', 'une paix courte', t(291, 'La'), 150, 0, 1.03),
    ('G392', 'le Tigre avance', t(291, 'Takéda') - 0.3, 150, 0, 1.03),
    ('G393', 'la grande rivalité', t(292, 'C’est'), 150, 0, 1.03),
    ('G394', 'le Tigre et le Dragon', t(292, 'comme') - 0.5, 150, 0, 1.03),
    ('G395', 'aucun vainqueur', t(293, 'et') - 0.4, 150, 0, 1.03),
    ('G396', 'Kawanakadjima', t(294, 'Pourtant,'), 150, 0, 1.03),
    ('G397', 'le camp est percé', t(294, 'et', 2) - 0.7, 150, 0, 1.03),
    ('G398', 'la brèche', t(295, 'Ouésougui') - 0.4, 150, 0, 1.03),
    ('G399', 'la garde dépassée', t(296, 'Il'), 150, 0, 1.03),
    ('G400', "le sabre contre l'éventail", t(297, 'Kènchine'), 150, 0, 1.03),
    ('G401', 'la garde revient', t(298, 'Le'), 150, 0, 1.03),
    ('G402', 'le respect', t(299, 'On'), 150, 0, 1.03),
    ('G403', "connaître l'ennemi", t(299, 'Après'), 150, 0, 1.03),
    ('G404', 'plus de sel', t(300, 'particulier.') + 0.9, 150, 0, 1.03),
    ('G405', 'plus précieux que tout', t(300, 'comme') + 0.3, 150, 0, 1.03),
    ('G406', "le cadeau de l'ennemi", t(301, 'Apprenant'), 150, 0, 1.03),
    ('G407', 'le Tigre est ému', t(301, 'Bien'), 150, 0, 1.03),
    ('G408', 'la trêve', t(302, 'Par') + 0.3, 0, 0, 1.05),
]

ENTRIES = []
L1 = act27.KEYS[-1]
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
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES + act3.ENTRIES + act4.ENTRIES + act5.ENTRIES + act6.ENTRIES + act7.ENTRIES + act8.ENTRIES + act9.ENTRIES + act10.ENTRIES + act11.ENTRIES + act12.ENTRIES + act13.ENTRIES + act14.ENTRIES + act15.ENTRIES + act16.ENTRIES + act17.ENTRIES + act18.ENTRIES + act19.ENTRIES + act20.ENTRIES + act21.ENTRIES + act22.ENTRIES + act23.ENTRIES + act24.ENTRIES + act25.ENTRIES + act26.ENTRIES + act27.ENTRIES, end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)

chain('G396', [(lambda at: write('Kawanakadjima', 80, 0.33, 0.13, at, frac='box'), t(294, 'quatrième') - 1.6),
               (lambda at: write('1561', 80, 0.7, 0.13, at, frac='box'), t(294, 'Kawanakadjima,') + 0.2)])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
