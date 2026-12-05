"""Acte 1 : Sumer, là où l'écriture commence. Narration clips 1-2. Directed camera (section 19).

One spread, read left to right (the board is a timeline), one camera move per sentence:
  1. « L'histoire des premières civilisations… »: tight on the scribe's hand, one slow pull back
     that reveals the tablet half written (the hook carries no word);
  2. « comment l'être humain a pu bâtir aussi vite des sociétés complexes »: to the city, a pan
     along it from the temple to the fields;
  3. « à travers leurs religions »: to the worshippers, a push toward the altar;
  4. « les Sumériens ont laissé… récits écrits »: down to the tablets, « Sumériens » written;
  5. « dans le sud de la Mésopotamie… Irak »: to the map, a push south toward the Gulf;
  6. « comme Eridu et Uruk »: the pen sets both names beside their dots;
  7. « C'est à Uruk… les premières tablettes »: to the Uruk tablet, the date written under it;
  8. « tenir des comptes »: to the scribe counting barley, locked off;
  9. « déterrées et déchiffrées à partir du XIXe siècle »: to the dig, a slow push to the end.
"""
import sys
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import marker as MK
from ta import chainer, write, side, over, big, under

CLIPS = (1, 2)
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700

POS = {'G01': (0, 0), 'G02': (2050, 120), 'G03': (3950, -160), 'G04': (5650, 260), 'M01': (7350, -80),
       'G05': (9000, 180), 'G06': (10500, -60), 'G07': (12250, 140)}
BD.LAYOUT.update(POS)

t = lambda c, w, n=1: cue(c, w, n)
E = BD.Entry
ENTRIES = [
    E('G01', 'la main du scribe', 0.4, scale=1.35, max_dur=5.2),                  # the hook
    E('G02', 'une cité sumérienne', t(1, 'On') + 1.1, scale=1.15, max_dur=3.2),
    E('G03', 'les orants', t(1, 'peuples') + 1.0, scale=1.0, max_dur=2.6),
    E('G04', 'tablettes d’argile', t(1, 'Parmi') + 1.0, scale=0.85, max_dur=1.6),
    E('M01', 'la Mésopotamie', t(2, 'civilisation') + 1.0, scale=0.95, max_dur=2.2),
    E('G05', 'tablette d’Uruk', t(2, 'apparues') + 0.4, scale=0.72, max_dur=1.4),
    E('G06', 'le scribe et les comptes', t(2, 'Cette') + 1.0, scale=0.95, max_dur=2.4),
    E('G07', 'les fouilles au XIXe siècle', t(2, 'mythes', 2) + 1.0, scale=1.0, max_dur=3.0),
]
END = cue.total + 1.2              # silence before the next act

KEYS = [
    # 1. the hook: tight on the hand and the stylus, a slow pull back to the whole tablet
    (0.0, -120, -200, 1.25),
    (t(1, 'On') - 0.1, 0, -20, 0.92, 'drift'),
    # 2. to the city, a pan from the temple toward the fields
    (t(1, 'On') + 1.5, 1900, 60, 0.90, 'go'),
    (t(1, 'peuples') - 0.2, 2200, 160, 0.93, 'drift'),
    # 3. to the worshippers, a push toward the altar
    (t(1, 'peuples') + 1.4, 3950, -160, 0.95, 'go'),
    (t(1, 'Parmi') - 0.2, 4100, -140, 1.01, 'drift'),
    # 4. down to the tablets
    (t(1, 'Parmi') + 1.3, 5650, 300, 0.98, 'go'),
    (t(2, 'civilisation') - 0.1, 5650, 300, 1.03, 'drift'),
    # 5. to the map, then a slow push south toward Eridu and Uruk
    (t(2, 'civilisation') + 1.5, 7350, -80, 0.87, 'go'),
    (t(2, 'apparues') - 0.2, 7380, -70, 0.91, 'drift'),
    # 6. to the Uruk tablet (« C'est à Uruk… »)
    (t(2, 'apparues') + 1.0, 9000, 220, 1.05, 'go'),
    (t(2, 'Cette') - 0.2, 9000, 220, 1.10, 'drift'),
    # 7. to the scribe and the goods, locked off: the pen is the only movement
    (t(2, 'Cette') + 1.4, 10500, -60, 0.95, 'go'),
    (t(2, 'mythes', 2) - 0.2, 10500, -60, 0.95, 'drift'),
    # 8. to the dig, a slow push to the end of the act
    (t(2, 'mythes', 2) + 1.5, 12250, 140, 0.92, 'go'),
    (END, 12300, 120, 0.99, 'drift'),
]
BOARD = BD.Board(ENTRIES, end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)
for _e in ENTRIES:                 # felt-tip marker colouring (VOX_MARKER=0 for ink only)
    if _e.code != 'M01':           # maps stay ink only
        MK.colour(_e)

chain('G04', [(lambda at: under('Sumériens', at, size=84), t(1, 'Sumeriens'))])
chain('M01', [(lambda at: over('Mésopotamie', at, size=80), t(2, 'Mesopotamie')),
              (lambda at: under('IVe millénaire av. J.-C.', at, size=64), t(2, 'millenaire')),
              (lambda at: write('Eridu', 58, 0.45, 0.63, at, frac='box'), t(2, 'Eridu')),
              (lambda at: write('Uruk', 58, 0.36, 0.53, at, frac='box'), t(2, 'Uruk'))])
chain('G05', [(lambda at: under('vers 3400–3100 av. J.-C.', at, size=66), t(2, '3400'))])
chain('G06', [(lambda at: over('des comptes', at, size=76), t(2, 'comptes'))])
chain('G07', [(lambda at: over('XIXe siècle', at, size=80), t(2, 'XIXeme'))])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
