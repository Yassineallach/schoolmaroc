"""Acte 4 : La tête du démon. Narration clips 33-41, paintings G43-G55 (made ready by tools/fix_act4.py).
Living paintings (living.py), all approved by the user: G48 the hall's lamps go out one after the other on « un par un »; G50 the
eyes open on « ne suffit pas »; G52 the forest closes over the grave; G53 the terrible face on the wall shrinks and becomes G54's
roof tile on « leur image a changé »; G55 the spirits vanish on « éloigner ». The camera rests still on every painting (ta.level)."""
import os
import sys
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import soak as SK
import act3
import living
from ta import chainer, level
from soak import nib as write             # only places, dates and names

CLIPS = tuple(range(33, 42))
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = act3.ZF

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'tools'))
import plan_act4 as _p
import fix_act4 as FX
_sep = act3._sep
POS = {c: _sep.POS[c] for c in _p.PLAN}
SCALE = {c: s for c, (x, y, s, _) in _p.PLAN.items()}
BD.LAYOUT.update(POS)

t = lambda c, w, n=1: cue(c, w, n)
E = BD.Entry
END = cue.total + 1.2

# code, label, the travel starts, soak: seconds after the travel starts / length / where the paint lands first (px)
SEGS = [
    ('G43', "l'attention de l'empereur", t(33, 'Cette'), 1.2, 1.7, [(1290, 560), (330, 300)]),
    ('G44', 'de tels ravages', t(33, 'Il') - 0.1, 0.75, 1.5, [(720, 760)]),
    ('G45', "l'ordre", t(34, 'Il') - 0.1, 0.8, 1.6, [(560, 480), (1380, 480)]),
    ('G46', 'le château du démon', t(35, 'Raïkô') - 0.5, 0.8, 2.0, [(420, 640), (1330, 600)]),
    ('G47', 'le poison', t(36, 'Ils') - 0.1, 0.8, 1.7, [(780, 530), (240, 220)]),
    ('G48', 'un par un', t(36, 'Les guerriers') - 0.27, 0.7, 0.95, [(780, 380), (200, 760), (1300, 800)]),
    ('G49', 'le sabre levé', t(37, 'Quand') + 0.12, 0.8, 1.8, [(1250, 620), (650, 800)]),
    ('G50', 'la tête', t(38, 'Mais') - 0.1, 0.8, 1.4, [(780, 600)]),
    ('G51', 'elle mord', t(38, 'Sa') - 0.1, 0.75, 1.1, [(740, 330)]),
    ('G52', 'là où personne ne la trouvera', t(39, 'On') - 0.1, 0.8, 1.9, [(572, 560), (820, 800)]),
    ('G53', 'des figures terrifiantes', t(40, 'Les') + 0.1, 0.8, 1.7, [(770, 400)]),
    ('G55', 'pour éloigner les mauvais esprits', t(41, 'On') - 0.15, 0.7, 1.0, [(360, 400), (1220, 640)]),
]

ENTRIES = []
L3 = act3.KEYS[-1]
KEYS = [(0.0, L3[1], L3[2], L3[3]), (0.3, L3[1], L3[2], L3[3], 'drift')]
for i, (code, label, at, wait, dur, seeds) in enumerate(SEGS):
    nxt = SEGS[i + 1][2] - 0.1 if i + 1 < len(SEGS) else END
    late = 0.3 if i == 0 else 0.0              # the act opens on act 3's last painting
    ENTRIES.append(SK.soak(E(code, label, at + wait, scale=SCALE[code]), dur=dur, seeds=[(x / 1536, y / 1024) for x, y in seeds]))
    KEYS += [(at + 1.4 + late, *POS[code], 1.0, 'go'), (nxt, *POS[code], 1.0, 'drift')]
KEYS = level(KEYS, POS, ZF / SCALE['G43'], skip=2)
BOARD = BD.Board(ENTRIES, before=act3.ENTRIES, end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)


def live(code, make):
    G[code].extras.insert(1, make)             # after the painting, under any word


chain('G45', [(lambda at: write('Raikô', 135, 0.19, 0.145, at, dur=0.85, frac='box'), t(34, 'Raïkô,'))])
live('G48', living.lights('G48', 'G48b', FX.LAMP, t(36, 'un', 2) + 0.38, 0.10, radius=78, dur=0.32))
live('G50', living.turn('G50', 'G50b', (560, 450, 990, 625), t(38, 'ne') + 0.05, 0.4, seeds=[(672, 555), (865, 553)]))
rim = [(x, y) for x in range(20, 1536, 120) for y in (20, 1004)] + [(x, y) for y in range(20, 1024, 120) for x in (20, 1516)]
live('G52', living.turn('G52', 'G52b', (0, 0, 1536, 1024), t(39, 'causerait') + 0.2, 1.25, seeds=rim))
live('G53', living.become('G53', 'G53wall', 'G54', 'G53face', 'G54tile', (772.5, 373, 1.0), (772.5, 188, 0.535), t(40, 'a') - 0.05, 1.9))
live('G55', living.turn('G55', 'G55b', (880, 400, 1536, 900), t(41, 'éloigner') + 0.15, 1.05, seeds=[(900, 650)]))

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
