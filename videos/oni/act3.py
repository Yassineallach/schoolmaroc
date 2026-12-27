"""Acte 3 : L'enfant ivrogne. Narration clips 20-32, paintings G25-G42 (made ready by tools/fix_act3.py).
Living paintings (living.py), all approved by the user (« keep all the ideas »): G25 the red reaches his face as his name is
said and written; G32 the mask becomes his face on « soudé »; G34 his shadow becomes an oni's; G37 the smoke rises last; G38 the hand comes down last;
G40 opens as G36 and the man becomes the giant on « plus fort »; G41 the torches light one by one up the path.
The camera rests still on every painting (ta.level; the user: « Still, for the whole film »): the points in SEGS only give its times."""
import os
import sys
import importlib.util
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import soak as SK
import act2
import living
from ta import chainer, level
from soak import nib as write             # only places, dates and names

CLIPS = tuple(range(20, 33))
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = act2.ZF

_T = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'tools')
sys.path.insert(0, _T)
import plan_act3 as _p
import fix_act3 as FX
_sep = act2._sep
POS = {c: _sep.POS[c] for c in _p.PLAN}
SCALE = {c: s for c, (x, y, s, _) in _p.PLAN.items()}
BD.LAYOUT.update(POS)

t = lambda c, w, n=1: cue(c, w, n)
E = BD.Entry
END = cue.total + 1.2


def view(code, px, py, zm):
    """The camera on a point of the painting (its pixels), `zm` times closer than the whole painting, never past its edges."""
    s = SCALE[code]; z = ZF / s * zm
    ax, ay = max(0, 1320 * s - 1920 / z) / 2, max(0, 880 * s - 1080 / z) / 2
    dx, dy = (px / 1536 - 0.5) * 1320 * s, (py / 1024 - 0.5) * 880 * s
    return POS[code][0] + min(max(dx, -ax), ax), POS[code][1] + min(max(dy, -ay), ay), z


# code, label, the travel starts, soak: seconds after the travel starts / length / where the paint lands first (px),
# then the camera on the painting: [(time or None = until it leaves, px, py, zoom)], the first one is where it arrives
FULL = (768, 512, 1.0)
SEGS = [
    ('G25', "le plus célèbre", t(20, 'Parmi'), 1.3, 1.9, [(1080, 520), (560, 500)], [FULL, (None, 900, 330, 1.06)]),
    ('G26', "l'orphelin", t(21, 'Selon'), 1.0, 2.0, [(960, 320)], [FULL, (None, 940, 380, 1.14)]),
    ('G27', 'moine trop jeune', t(22, 'Il'), 0.9, 1.6, [(560, 620), (1360, 300)], [FULL, (None, 900, 520, 1.10)]),
    ('G28', 'toujours à se battre', t(22, 'Il', 2), 0.9, 1.5, [(840, 290)], [FULL, (None, 820, 420, 1.08)]),
    ('G29', "l'enfant ivrogne", t(23, 'Paresseux,') - 0.4, 0.8, 2.0, [(130, 900), (330, 850)],
     [(330, 800, 1.5), (t(23, "'étudier.") + 0.75, 1230, 400, 1.45), (None, 900, 470, 1.04)]),
    ('G30', 'un soir de fête', t(24, 'Un'), 0.9, 1.7, [(650, 230), (905, 210), (1166, 190), (1380, 160), (1165, 520)], [FULL, (None, 700, 480, 1.05)]),
    ('G31', "surgi de l'obscurité", t(24, 'Il', 2), 0.8, 1.8, [(460, 320)], [FULL, (None, 760, 470, 1.05)]),
    ('G32', 'le masque', t(25, 'La'), 0.9, 1.4, [(768, 480)], [FULL, (None, 768, 400, 1.10)]),
    ('G33', "personne ne l'aide", t(26, 'Il'), 0.9, 2.2, [(630, 520)], [FULL, (None, 850, 440, 1.07)]),
    ('G34', "l'ombre d'un oni", t(27, 'La'), 0.8, 1.3, [(390, 450)], [FULL, (None, 768, 480, 1.03)]),
    ('G35', 'dans les montagnes', t(28, 'Il'), 0.8, 1.9, [(330, 720), (420, 860)],
     [(330, 720, 1.5), (t(28, 'vécut') + 0.35, 1160, 330, 1.45), (None, 1160, 300, 1.35)]),
    ('G36', 'seul avec sa haine', t(29, 'Dans'), 0.9, 1.7, [(620, 600)], [FULL, (None, 760, 560, 1.06)]),
    ('G37', 'la magie noire', t(29, 'Il'), 0.8, 1.4, [(720, 380), (440, 880), (1070, 880)], [FULL, (None, 768, 440, 1.06)]),
    ('G38', 'enlevés sur la route', t(30, 'Il') - 0.4, 0.8, 1.5, [(605, 560), (770, 760)], [FULL, (None, 768, 420, 1.05)]),
    ('G39', 'le repaire', t(30, 'les', 3), 0.9, 2.4, [(720, 420)], [FULL, (None, 780, 620, 1.05)]),
    ('G40', "plus fort d'année en année", t(31, 'D') - 0.45, 0.75, 0.9, [(620, 600)], [FULL, (None, 740, 400, 1.04)]),
    ('G41', 'les autres viennent', t(31, 'Sa'), 0.75, 1.2, [(980, 130)], [FULL, (None, 820, 420, 1.05)]),
    ('G42', 'une armée de démons', t(32, 'Chou'), 0.8, 2.2, [(850, 120)], [FULL, (None, 768, 460, 1.04)]),
]

ENTRIES = []
L2 = act2.KEYS[-1]
KEYS = [(0.0, L2[1], L2[2], L2[3]), (0.3, L2[1], L2[2], L2[3], 'drift')]
for i, (code, label, at, wait, dur, seeds, cam) in enumerate(SEGS):
    nxt = SEGS[i + 1][2] - 0.1 if i + 1 < len(SEGS) else END
    late = 0.3 if i == 0 else 0.0              # the act opens on act 2's last painting
    ENTRIES.append(SK.soak(E(code, label, at + wait, scale=SCALE[code]), dur=dur, seeds=[(x / 1536, y / 1024) for x, y in seeds]))
    KEYS.append((at + 1.4 + late,) + view(code, *cam[0]) + ('go',))
    for when, px, py, zm in cam[1:]:
        KEYS.append((nxt if when is None else when,) + view(code, px, py, zm) + ('go' if when else 'drift',))
KEYS = level(KEYS, POS, ZF / SCALE['G25'], skip=2)
BOARD = BD.Board(ENTRIES, before=act2.ENTRIES, end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)


def live(code, make):
    G[code].extras.insert(1, make)             # after the painting, under any word


name = t(20, 'Chou')
live('G25', living.turn('G25', 'G25b', (890, 90, 1250, 460), name, 0.9, seeds=[(1065, 300)]))
chain('G25', [(lambda at: write('Shuten-dôji', 128, 0.262, 0.135, at, dur=0.95, frac='box'), name)])
edge = [(768 + 262 * c, 470 + 300 * s) for c, s in ((1, 0), (.7, .7), (0, 1), (-.7, .7), (-1, 0), (-.7, -.7), (0, -1), (.7, -.7))]
live('G32', living.turn('G32', 'G32b', (450, 0, 1080, 880), t(25, 'soudé') - 0.05, 1.1, seeds=edge))
live('G34', living.turn('G34', 'G34b', (510, 0, 1536, 1024), t(27, 'commença') + 0.3, 1.35, seeds=[(640, 480), (640, 700), (640, 860)]))
live('G37', living.turn('G37', 'G37b', (730, 0, 1215, 712), t(29, 'étudier') - 0.1, 1.5, edge=0.16, seeds=[(790, 700)]))
live('G38', living.turn('G38', 'G38b', (440, 0, 1200, 500), t(30, 'croisaient') - 0.25, 1.1, seeds=[(1000, 0), (900, 0)]))   # the hand, last
live('G40', living.turn('G40', 'G40b', (0, 0, 1536, 1024), t(31, 'fort') - 0.1, 0.95, seeds=[(620, 600)]))
live('G41', living.lights('G41', 'G41b', FX.TORCH, t(31, 'répandit,') + 0.3, 0.19))

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
