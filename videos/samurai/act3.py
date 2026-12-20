"""Acte 3 : Les États en guerre. Narration clips 19-30. Paintings soak in, words written with the nib in
Great Vibes: only places, dates and names (the user: « use minimum text »). Camera: Himiko act 1's
spread copied literally (tools/plan_act3.py), one 'go' per painting then one slow push or pan, no
pull-back; every painting stays whole in the frame (fit).

 19. Kyoto burns (G22); 20. the lords go back to war (G23);
 21. Sengoku: the battlefield (G24); « Ce fut… la plus agitée »: the castle burns (G25);
 22. the samurai at their height (G26); 23. the foot soldier noticed (G27);
 24. young Musashi at Sekigahara (G28, « Musashi »);
 25. mounted archers (G29); « Plus tard… la lance », 26: the broken spear, the sword drawn (G30);
 27. two swords (G31); 28. the katana, soul of the samurai (G32);
 29. the katana left at the door (G33); « Il était idéal… »: the corridor fight (G34);
 30. the boy receives his swords (G35).
"""
import sys
import importlib.util
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import soak as SK
import act1, act2
from ta import chainer, fit
from soak import nib as write             # only places, dates and names

CLIPS = tuple(range(19, 31))
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = act1.ZF

_spec = importlib.util.spec_from_file_location('plan_act3', asset('../tools/plan_act3.py'))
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
    ('G22', 'Kyoto brûle', t(19, 'Au'), 150, 0, 1.03),
    ('G23', 'les seigneurs en guerre', t(20, 'De'), 150, 0, 1.03),
    ('G24', 'Sèngokou', t(21, 'Cette'), 150, 0, 1.03),
    ('G25', 'le château brûle', t(21, 'ou'), 0, 0, 1.05),
    ('G26', 'le samouraï à son apogée', t(22, 'C’est'), 0, 0, 1.05),
    ('G27', 'le fantassin remarqué', t(23, 'De'), 150, 0, 1.03),
    ('G28', 'Musashi', t(24, 'Le'), 0, 0, 1.05),
    ('G29', 'les archers à cheval', t(25, 'En'), 150, 0, 1.03),
    ('G30', 'la lance brisée', t(25, 'Plus'), 0, 0, 1.05),
    ('G31', 'les deux sabres', t(27, 'Seuls'), 0, 0, 1.04),
    ('G32', "l'âme du samouraï", t(28, 'Le'), 150, 0, 1.03),
    ('G33', 'le katana à la porte', t(29, 'Le'), 150, 0, 1.03),
    ('G34', 'le couloir', t(29, 'Il'), 0, 0, 1.05),
    ('G35', 'les sabres du fils', t(30, 'Portez'), 0, 0, 1.04),
]

ENTRIES = []
L1 = act2.KEYS[-1]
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
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES, end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)

chain('G28', [(lambda at: write('Musashi', 84, 0.20, 0.12, at, frac='box'), t(24, 'Moussachi'))])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
