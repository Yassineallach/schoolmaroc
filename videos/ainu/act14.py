"""Acte 14 : l'outro parlé de la chaîne (the AX Lab recording, the same in every film: here clips
131-134, copied from the Anunnaki film's 11-14), then the end screen (brand.outro_scene).
The camera is Himiko act 1's, copied literally (tools/plan_act14.py): four slots, the third one holding
the row of three icons, which soak in one per word, as in the Anunnaki outro.

  1. « continuer à explorer ce monde fascinant… »: O01, an Aïnou woman looks over her land;
  2. « partager nos vidéos avec ceux qui… »: O02, the screen sharing to three people;
  3. « Chaque abonnement, commentaire et partage »: the row: bell (O03), bubble (O04), arrow (O05);
  4. « C'est aussi le meilleur moyen de soutenir cette chaîne »: a close-up on the bell (same row);
  5. « Mais ne vous sentez pas obligés… si nombreux »: O06, the crowd; « Merci d’avoir regardé »
     written above it; then the end screen.
"""
import sys
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import soak as SK
import brand
import act1, act2, act3, act4, act5, act6, act7, act8, act9, act10, act11, act12, act13
from ta import chainer, fit
from soak import nib as write
sys.path.insert(0, 'tools')
from plan_act14 import PLAN, ROW

CLIPS = (131, 132, 133, 134)
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = act1.ZF

POS = {c: (x, y) for c, (x, y, s, _) in PLAN.items()}
SCALE = {c: s for c, (x, y, s, _) in PLAN.items()}
BD.LAYOUT.update(POS)

t = lambda c, w, n=1: cue(c, w, n)
E = BD.Entry
END_V = cue.total + 1.2                     # the last word, a short hold, then the end screen
END = END_V + brand.outro_seconds()

ENTRIES = [
    SK.soak(E('O01', 'explorer ce monde', t(131, 'Et') + 1.8, scale=SCALE['O01']), dur=2.2),
    SK.soak(E('O02', 'partager nos vidéos', t(131, 'partager') + 1.0, scale=SCALE['O02']), dur=2.2),
    SK.soak(E('O03', 'abonnement', t(132, 'abonnement,') - 0.2, scale=SCALE['O03']), dur=1.2),
    SK.soak(E('O04', 'commentaire', t(132, 'commentaire') - 0.3, scale=SCALE['O04']), dur=1.2),
    SK.soak(E('O05', 'partage', t(132, 'partage') - 0.2, scale=SCALE['O05']), dur=1.2),
    SK.soak(E('O06', 'si nombreux', t(133, 'Mais') + 1.0, scale=SCALE['O06']), dur=2.2),
]

L = act13.KEYS[-1]
X1, Y1 = POS['O01']; X2, Y2 = POS['O02']; RX, RY, RS = ROW; BX, BY = POS['O03']; X6, Y6 = POS['O06']
KEYS = [
    (0.0, L[1], L[2], L[3]), (0.6, L[1], L[2], L[3], 'drift'),
    # 1. O01, a push (Himiko act 1's first move)
    (t(131, 'Et') + 2.3, X1, Y1, ZF / SCALE['O01'], 'go'),
    (t(131, 'partager') - 0.2, X1, Y1, ZF / SCALE['O01'] * 1.05, 'drift'),
    # 2. O02, a push
    (t(131, 'partager') + 1.4, X2, Y2, ZF / SCALE['O02'], 'go'),
    (t(131, 'découvrir.') + 0.2, X2, Y2, ZF / SCALE['O02'] * 1.04, 'drift'),
    # 3. the row, the icons soak in on their words; a short pan (Himiko act 1 pans on its third drawing)
    (t(132, 'abonnement,') + 0.5, RX - 120, RY, ZF / RS, 'go'),
    (t(132, 'aussi') - 0.3, RX + 120, RY, ZF / RS * 1.02, 'drift'),
    # 4. a close-up on the bell for « soutenir cette chaîne »
    (t(132, 'aussi') + 1.1, BX, BY, ZF / 0.62, 'go'),
    (t(133, 'Mais') + 1.0, BX, BY, ZF / 0.62 * 1.03, 'drift'),
    # 5. the crowd, a push, held through « merci »
    (t(133, 'Mais') + 2.4, X6, Y6, ZF / SCALE['O06'], 'go'),
    (END_V, X6, Y6, ZF / SCALE['O06'] * 1.05, 'drift'),
]
KEYS = fit(KEYS, scales=dict(SCALE, O03=0.62, O04=RS))
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES + act3.ENTRIES + act4.ENTRIES + act5.ENTRIES
                 + act6.ENTRIES + act7.ENTRIES + act8.ENTRIES + act9.ENTRIES + act10.ENTRIES
                 + act11.ENTRIES + act12.ENTRIES + act13.ENTRIES,
                 end=END_V, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)

chain('O06', [(lambda at: write('Merci d’avoir regardé', 84, 0.50, 0.16, at, frac='box'), t(134, 'Merci'))])

SHOTS = [(0.0, BOARD.scene), (END_V, brand.outro_scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
