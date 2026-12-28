"""Acte 2 : D'où viennent-ils ? Narration clips 7-19, paintings G09-G24. Paintings soak in; words: « Enma »,
the character 鬼 (on « caractère », asked for by the user), « Chine », then 鬼 in the old scroll (sutra.py) and on the sheet of G20 again (shadow.py).
Camera: Himiko act 1's spread (tools/plan_act2.py, tools/separate.py), one 'go' per painting then a slow drift."""
import sys
import importlib.util
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import soak as SK
import act1
import sutra
import shadow
from ta import chainer, level
from soak import nib as write             # only places, dates and names

CLIPS = tuple(range(7, 20))
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = act1.ZF

_spec = importlib.util.spec_from_file_location('plan_act2', asset('../tools/plan_act2.py'))
_p = importlib.util.module_from_spec(_spec); _spec.loader.exec_module(_p)
_sp = importlib.util.spec_from_file_location('separate', asset('../tools/separate.py'))
_sep = importlib.util.module_from_spec(_sp); _sp.loader.exec_module(_sep)
POS = {c: _sep.POS[c] for c in _p.PLAN}
SCALE = {c: s for c, (x, y, s, _) in _p.PLAN.items()}
BD.LAYOUT.update(POS)

t = lambda c, w, n=1: cue(c, w, n)
E = BD.Entry
END = cue.total + 1.2

# (code, label, when said, drift dx, dy, push)
SEGS = [
    ('G09', "l'ombre à cornes", t(7, 'Pourtant,'), 0, 0, 1.04),
    ('G10', 'un homme mauvais', t(7, 'On'), 0, 0, 1.05),
    ('G11', 'transformé en enfer', t(8, 'Celle'), 150, 0, 1.03),
    ('G12', 'Enma', t(9, 'Ces'), 0, 0, 1.04),
    ('G13', 'les massues de fer', t(10, 'Armés'), 0, 0, 1.05),
    ('G14', 'les damnés', t(11, 'Ils'), 150, 0, 1.03),
    ('G15', 'les supplices', t(12, 'Parmi'), 0, 0, 1.05),
    ('G16', 'les armées', t(13, 'Les'), 150, 0, 1.03),
    ('G17', 'de son vivant', t(14, 'Mais'), 0, 0, 1.06),
    ('G18', 'parmi les vivants', t(15, 'Ce'), 0, 0, 1.05),
    ('G19', 'le récit au coin du feu', t(15, "C"), 0, 0, 1.05),
    ('G20', 'venu de Chine', t(16, 'Le'), 0, 0, 1.03),
    ('G21', 'les textes bouddhiques', t(17, 'On'), 0, 0, 1.05),
    ('G22', 'seulement des yeux', t(18, 'Il'), 0, 0, 1.06),
    ('G23', "tout ce qui fait peur", t(18, 'oni'), 0, 0, 1.05),
    ('G24', "l'ombre change", t(19, 'Peu'), 0, 0, 1.05),
]

ENTRIES = []
L1 = act1.KEYS[-1]
KEYS = [(0.0, L1[1], L1[2], L1[3]), (0.3, L1[1], L1[2], L1[3], 'drift')]
for i, (code, label, at, dx, dy, zm) in enumerate(SEGS):
    s = SCALE[code]
    x, y = POS[code]
    nxt = SEGS[i + 1][2] - 0.2 if i + 1 < len(SEGS) else END
    late = 0.3 if i == 0 else 0.0              # the act opens on act 1's last painting
    ENTRIES.append(SK.soak(E(code, label, at + 1.0 + late, scale=s), dur=2.2 if nxt - at > 4.8 and code not in ('G21', 'G24') else 1.4))
    KEYS.append((at + 1.4 + late, x - dx // 2, y - dy // 2, ZF / s, 'go'))
    # the push leans up, so the horns and heads at the top of the paintings are never cropped (fit holds it there)
    KEYS.append((nxt, x + dx // 2, y + dy // 2 - (0 if code in ('G10', 'G21', 'G22') else 440 * s), ZF / s * zm, 'drift'))
KEYS = level(KEYS, POS, ZF / SCALE['G09'], skip=2)
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES, end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)
chain('G12', [(lambda at: write('Enma', 158, 0.225, 0.22, at, dur=0.9, frac='box'), t(9, 'Ènnma,'))])
chain('G20', [(lambda at: write('鬼', 300, 0.496, 0.46, at, dur=1.1, frac='box'), t(16, 'caractère')),
              (lambda at: write('Chine', 100, 0.165, 0.46, at, dur=0.8, frac='box'), t(16, 'Chine'))])
# clip 17 is about texts: the scroll's real writing (the user: « it's just generating drawing of monsters »)
chain('G21', [(lambda at: sutra.write(at, 1.7, t(17, 'fantômes,')), t(17, 'textes'))])
# clip 19: the word is written again on the sheet of G20, and the shadow behind it, a ghost, becomes the ogre
chain('G24', [(lambda at: write('鬼', 318, 0.549, 0.50, at, dur=0.95, frac='box'), t(19, 'mot'))])
G['G24'].extras.insert(1, shadow.morph(t(19, 'étroit,') + 0.15, 1.5))      # after the painting, under the word

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
