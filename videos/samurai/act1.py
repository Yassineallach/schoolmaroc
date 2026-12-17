"""Acte 1 : Ceux qui servent. Narration clips 1-9. Paintings soak in (no pen), words written with the
nib in Great Vibes. Camera: Himiko act 1's spread copied literally (tools/plan_act1.py), one 'go' per
painting then one slow push or pan, no pull-back; every painting stays whole in the frame (fit).

 1. the legend: the samurai above his valley (G01, « samouraïs »);
 2. samurai today: the boy with the toy sword (G02);
 3. « celui qui sert »: the warrior bows to his lord (G03, « celui qui sert »);
 4. the taxes (G04, « impôts »); « Cette tâche… »: taking up arms, mounted archery (G05);
 5. the threat to the peasant who cannot pay (G06);
 6. the duties: guarding the lord's gate and storehouse (G07, « loyaux »);
 7. feared and hated: the village street (G08);
 8. below the court noble (G09);
 9. the lord, later called daimyo, takes on new warriors (G10, « daïmyô »).
"""
import sys
import importlib.util
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import soak as SK
from ta import chainer, fit
from soak import nib as write

CLIPS = tuple(range(1, 10))
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = 1080 / 880                    # the user: « as full screen as possible »

_spec = importlib.util.spec_from_file_location('plan_act1', asset('../tools/plan_act1.py'))
_p = importlib.util.module_from_spec(_spec); _spec.loader.exec_module(_p)
POS = {c: (x, y) for c, (x, y, s, _) in _p.PLAN.items()}
SCALE = {c: s for c, (x, y, s, _) in _p.PLAN.items()}
BD.LAYOUT.update(POS)

t = lambda c, w, n=1: cue(c, w, n)
E = BD.Entry
END = cue.total + 1.2

# (code, label, when said, drift dx, dy, push)
SEGS = [
    ('G01', 'la légende', 0.0, 0, 0, 1.06),
    ('G02', "le samouraï aujourd'hui", t(2, 'Le'), 150, 0, 1.03),
    ('G03', 'celui qui sert', t(3, 'Le'), 0, 0, 1.05),
    ('G04', 'les impôts', t(4, 'À'), 150, 0, 1.03),
    ('G05', 'prendre les armes', t(4, 'Cette'), 150, 0, 1.03),
    ('G06', 'la menace', t(5, 'Ils'), 0, 0, 1.05),
    ('G07', 'la garde', t(6, 'Leurs'), 0, -30, 1.04),
    ('G08', 'crainte et haïe', t(7, 'Leur'), 150, 0, 1.03),
    ('G09', 'la noblesse', t(8, 'Avec'), 0, 0, 1.05),
    ('G10', 'le daïmyô', t(9, 'Les'), 0, 0, 1.05),
]

ENTRIES = []
KEYS = [(0.0, POS['G01'][0], POS['G01'][1], ZF / SCALE['G01'])]
for i, (code, label, at, dx, dy, zm) in enumerate(SEGS):
    s = SCALE[code]
    x, y = POS[code]
    nxt = SEGS[i + 1][2] - 0.2 if i + 1 < len(SEGS) else END
    if i == 0:
        ENTRIES.append(SK.soak(E(code, label, 0.0, scale=s), dur=3.2))      # the hook
        KEYS.append((nxt, x, y, ZF / s * zm, 'drift'))
        continue
    ENTRIES.append(SK.soak(E(code, label, at + 1.0, scale=s), dur=2.2))
    KEYS.append((at + 1.4, x - dx // 2, y - dy // 2, ZF / s, 'go'))
    KEYS.append((nxt, x + dx // 2, y + dy // 2, ZF / s * zm, 'drift'))
KEYS = fit(KEYS, scales=SCALE)
BOARD = BD.Board(ENTRIES, end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)

chain('G01', [(lambda at: write('samouraïs', 84, 0.72, 0.12, at, frac='box'), t(1, 'guerriers'))])
chain('G03', [(lambda at: write('celui qui sert', 70, 0.74, 0.90, at, frac='box'), t(3, 'celui'))])
chain('G04', [(lambda at: write('impôts', 80, 0.62, 0.07, at, frac='box'), t(4, 'impôts'))])
chain('G07', [(lambda at: write('loyaux', 80, 0.14, 0.12, at, frac='box'), t(6, 'loyaux'))])
chain('G10', [(lambda at: write('daïmyô', 72, 0.45, 0.20, at, frac='box'), t(9, 'daïmyô.'))])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
