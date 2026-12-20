"""Acte 2 : Le premier chogoun. Narration clips 10-18. Paintings soak in, words written with the nib in
Great Vibes: only places, dates and names (the user: « use minimum text »). Camera: Himiko act 1's
spread copied literally (tools/plan_act2.py), one 'go' per painting then one slow push or pan, no
pull-back; every painting stays whole in the frame (fit).

 10. 1180: the two camps across the Fuji River (G11, « 1180 »); « après cinq ans »: Dan-no-ura (G12, « 1185 »);
 11. Yoritomo made shogun, the lords bow (G13, « 1192 »);
 12. Kamakura from the hills (G14, « Kamakoura »);
 13. the warrior, now in great armour, rides into his village (G15);
 14. Edo: the peasant prostrate before the samurai (G16, « Édo »);
 15. the noble's daughter behind the blind (G17); « Leurs enfants »: the son taught the bow (G18), through 16;
 17. armed or bare-handed (G19); « Ces anciens arts martiaux »: judo and aikido today (G20);
 18. paid in rice (G21).
"""
import sys
import importlib.util
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import soak as SK
import act1
from ta import chainer, fit
from soak import nib as write             # only places, dates and names

CLIPS = tuple(range(10, 19))
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = act1.ZF

_spec = importlib.util.spec_from_file_location('plan_act2', asset('../tools/plan_act2.py'))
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
    ('G11', '1180 : la Fuji', t(10, 'En'), 150, 0, 1.03),
    ('G12', 'Dan-no-ura', t(10, 'après'), 150, 0, 1.03),
    ('G13', 'le chogoun', t(11, 'Il'), 0, 0, 1.05),
    ('G14', 'Kamakoura', t(12, 'Ainsi'), 150, 0, 1.03),
    ('G15', 'le retour au village', t(13, 'A'), 0, 0, 1.05),
    ('G16', 'Édo', t(14, 'Plus'), 0, 0, 1.05),
    ('G17', 'la fille du noble', t(15, 'Pour'), 0, 0, 1.04),
    ('G18', "le fils et l'arc", t(15, 'Leurs'), 150, 0, 1.03),
    ('G19', 'armés ou à mains nues', t(17, 'Ils'), 150, 0, 1.03),
    ('G20', 'le dojo', t(17, 'Ces'), 0, 0, 1.05),
    ('G21', 'la solde en riz', t(18, 'Une'), 150, 0, 1.03),
]

ENTRIES = []
L1 = act1.KEYS[-1]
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
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES, end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)

chain('G11', [(lambda at: write('1180', 84, 0.22, 0.09, at, frac='box'), t(10, 'mille'))])
chain('G12', [(lambda at: write('1185', 84, 0.25, 0.12, at, frac='box'), t(10, 'mille', 2))])
chain('G13', [(lambda at: write('1192', 80, 0.50, 0.93, at, frac='box'), t(11, 'mille'))])
chain('G14', [(lambda at: write('Kamakoura', 80, 0.55, 0.10, at, frac='box'), t(12, 'Japon,'))])
chain('G16', [(lambda at: write('Édo', 84, 0.22, 0.08, at, frac='box'), t(14, "'Édo,"))])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
