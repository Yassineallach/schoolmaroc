"""Acte 30 : l'outro parlé de la chaîne (the AX Lab recording, the same as in the Aïnous film: its clips
131-134 are 312-315 here), then the end screen (brand.outro_scene). Copied from the Aïnous act 14;
only O01 is new (a lone samurai looks over the country). O02-O06 are the Aïnous film's.
"""
import sys
import importlib.util
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import soak as SK
import brand
import act1, act2, act3, act4, act5, act6, act7, act8, act9, act10, act11, act12, act13, act14, act15, act16, act17, act18, act19, act20, act21, act22, act23, act24, act25, act26, act27, act28, act29
from ta import chainer, fit
from soak import nib as write

CLIPS = (312, 313, 314, 315)
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = act1.ZF

_spec = importlib.util.spec_from_file_location('plan_act30', asset('../tools/plan_act30.py'))
_p = importlib.util.module_from_spec(_spec); _spec.loader.exec_module(_p)
_sp = importlib.util.spec_from_file_location('separate', asset('../tools/separate.py'))
_sep = importlib.util.module_from_spec(_sp); _sp.loader.exec_module(_sep)
PLAN = _p.PLAN
POS = {c: _sep.POS[c] for c in PLAN}
SCALE = {c: v[2] for c, v in PLAN.items()}
ROW = POS.pop('ROW') + (SCALE.pop('ROW'),)
for i, c in enumerate(('O03', 'O04', 'O05')):       # one icon per word, side by side
    POS[c], SCALE[c] = (ROW[0] + (i - 1) * 640, ROW[1]), 0.42
BD.LAYOUT.update(POS)

t = lambda c, w, n=1: cue(c, w, n)
E = BD.Entry
END_V = cue.total + 1.2                     # the last word, a short hold, then the end screen
END = END_V + brand.outro_seconds()

ENTRIES = [
    SK.soak(E('O01', 'explorer ce monde', t(312, 'Et') + 1.8, scale=SCALE['O01']), dur=2.2),
    SK.soak(E('O02', 'partager nos vidéos', t(312, 'partager') + 1.0, scale=SCALE['O02']), dur=2.2),
    SK.soak(E('O03', 'abonnement', t(313, 'abonnement,') - 0.2, scale=SCALE['O03']), dur=1.2),
    SK.soak(E('O04', 'commentaire', t(313, 'commentaire') - 0.3, scale=SCALE['O04']), dur=1.2),
    SK.soak(E('O05', 'partage', t(313, 'partage') - 0.2, scale=SCALE['O05']), dur=1.2),
    SK.soak(E('O06', 'si nombreux', t(314, 'Mais') + 1.0, scale=SCALE['O06']), dur=2.2),
]

L = act29.KEYS[-1]
X1, Y1 = POS['O01']; X2, Y2 = POS['O02']; RX, RY, RS = ROW; BX, BY = POS['O03']; X6, Y6 = POS['O06']
KEYS = [
    (0.0, L[1], L[2], L[3]), (0.6, L[1], L[2], L[3], 'drift'),
    # 1. O01, a push (Himiko act 1's first move)
    (t(312, 'Et') + 2.3, X1, Y1, ZF / SCALE['O01'], 'go'),
    (t(312, 'partager') - 0.2, X1, Y1, ZF / SCALE['O01'] * 1.05, 'drift'),
    # 2. O02, a push
    (t(312, 'partager') + 1.4, X2, Y2, ZF / SCALE['O02'], 'go'),
    (t(312, 'découvrir.') + 0.2, X2, Y2, ZF / SCALE['O02'] * 1.04, 'drift'),
    # 3. the row, the icons soak in on their words; a short pan (Himiko act 1 pans on its third drawing)
    (t(313, 'abonnement,') + 0.5, RX - 120, RY, ZF / RS, 'go'),
    (t(313, 'aussi') - 0.3, RX + 120, RY, ZF / RS * 1.02, 'drift'),
    # 4. a close-up on the bell for « soutenir cette chaîne »
    (t(313, 'aussi') + 1.1, BX, BY, ZF / 0.62, 'go'),
    (t(314, 'Mais') + 1.0, BX, BY, ZF / 0.62 * 1.03, 'drift'),
    # 5. the crowd, a push, held through « merci »
    (t(314, 'Mais') + 2.4, X6, Y6, ZF / SCALE['O06'], 'go'),
    (END_V, X6, Y6, ZF / SCALE['O06'] * 1.05, 'drift'),
]
KEYS = fit(KEYS, scales=dict(SCALE, O03=0.62, O04=RS))
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES + act3.ENTRIES + act4.ENTRIES + act5.ENTRIES + act6.ENTRIES + act7.ENTRIES + act8.ENTRIES + act9.ENTRIES + act10.ENTRIES + act11.ENTRIES + act12.ENTRIES + act13.ENTRIES + act14.ENTRIES + act15.ENTRIES + act16.ENTRIES + act17.ENTRIES + act18.ENTRIES + act19.ENTRIES + act20.ENTRIES + act21.ENTRIES + act22.ENTRIES + act23.ENTRIES + act24.ENTRIES + act25.ENTRIES + act26.ENTRIES + act27.ENTRIES + act28.ENTRIES + act29.ENTRIES,
                 end=END_V, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)

chain('O06', [(lambda at: write('Merci d’avoir regardé', 84, 0.50, 0.16, at, frac='box'), t(315, 'Merci'))])

SHOTS = [(0.0, BOARD.scene), (END_V, brand.outro_scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
