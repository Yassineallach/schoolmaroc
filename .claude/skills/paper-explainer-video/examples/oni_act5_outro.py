"""Acte 5 : l'outro parlé de la chaîne (the AX Lab recording, clips 42-45), then the end screen. The paintings are the
Samouraïs film's (O01-O06). One camera height, as in the whole film: the bell has no close-up."""
import os
import sys
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import soak as SK
import brand
import act4
from ta import chainer, level
from soak import nib as write

CLIPS = (42, 43, 44, 45)
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = act4.ZF

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'tools'))
import plan_act5 as _p
VIEW = {c: act4._sep.POS[c] for c in _p.PLAN}           # the four places where the camera rests
SCALE = {c: v[2] for c, v in _p.PLAN.items()}
POS = {c: VIEW[c] for c in ('O01', 'O02', 'O06')}
for i, c in enumerate(('O03', 'O04', 'O05')):           # one icon per word, side by side
    POS[c], SCALE[c] = (VIEW['ROW'][0] + (i - 1) * 530, VIEW['ROW'][1]), 0.37
BD.LAYOUT.update(POS)

t = lambda c, w, n=1: cue(c, w, n)
E = BD.Entry
END_V = cue.total + 1.2                     # the last word, a short hold, then the end screen
END = END_V + brand.outro_seconds()

ENTRIES = [
    SK.soak(E('O01', 'explorer ce monde', 1.5, scale=SCALE['O01']), dur=2.0),
    SK.soak(E('O02', 'partager nos vidéos', t(42, 'partager') + 0.75, scale=SCALE['O02']), dur=1.8),
    SK.soak(E('O03', 'abonnement', t(43, 'abonnement') - 0.2, scale=SCALE['O03']), dur=1.2),
    SK.soak(E('O04', 'commentaire', t(43, 'commentaire') - 0.3, scale=SCALE['O04']), dur=1.2),
    SK.soak(E('O05', 'partage', t(43, 'partage') - 0.2, scale=SCALE['O05']), dur=1.2),
    SK.soak(E('O06', 'si nombreux', t(44, 'Mais') + 0.75, scale=SCALE['O06']), dur=2.0),
]

L = act4.KEYS[-1]
TRIPS = [('O01', 0.6, 1.4), ('O02', t(42, 'partager') - 0.1, 1.4), ('ROW', t(43, 'Chaque') - 1.15, 1.4), ('O06', t(44, 'Mais') - 0.1, 1.4)]
KEYS = [(0.0, L[1], L[2], L[3]), (0.6, L[1], L[2], L[3], 'drift')]
for i, (c, at, d) in enumerate(TRIPS):
    KEYS += [(at + d, *VIEW[c], 1.0, 'go'), (TRIPS[i + 1][1] if i + 1 < len(TRIPS) else END_V, *VIEW[c], 1.0, 'drift')]
KEYS = level(KEYS, VIEW, act4.KEYS[-1][3], skip=2)
BOARD = BD.Board(ENTRIES, before=act4.ENTRIES, end=END_V, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)

chain('O06', [(lambda at: write('Merci d’avoir regardé', 100, 0.50, 0.16, at, dur=1.3, frac='box'), t(45, 'Merci'))])

SHOTS = [(0.0, BOARD.scene), (END_V, brand.outro_scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
