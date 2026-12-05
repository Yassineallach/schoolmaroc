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

POS = {'G01': (0, 0), 'G02': (2000, 0), 'G03': (3900, 0), 'G04': (5600, 0), 'M01': (7300, 0),
       'G05': (8950, 0), 'G06': (10450, 0), 'G07': (12200, 0)}    # one level line: the camera only ever moves right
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
    # Every view: the camera travels straight right on the sentence's first word, lands, then one
    # slow push in while the pen draws and the narrator explains. No vertical moves.
    # 1. the hook: tight on the hand and stylus, one slow pull back to the whole tablet
    (0.0, -80, -120, 1.22),
    (t(1, 'On') - 0.1, 0, 0, 0.94, 'drift'),
    # 2. the city
    (t(1, 'On') + 1.5, 2000, 0, 0.90, 'go'),
    (t(1, 'peuples') - 0.2, 2000, 0, 0.95, 'drift'),
    # 3. the worshippers
    (t(1, 'peuples') + 1.4, 3900, 0, 0.95, 'go'),
    (t(1, 'Parmi') - 0.2, 3900, 0, 1.00, 'drift'),
    # 4. the tablets
    (t(1, 'Parmi') + 1.3, 5600, 0, 0.98, 'go'),
    (t(2, 'civilisation') - 0.1, 5600, 0, 1.03, 'drift'),
    # 5. the map: the names are written while it pushes slowly in
    (t(2, 'civilisation') + 1.5, 7300, -60, 0.87, 'go'),
    (t(2, 'apparues') - 0.2, 7300, -60, 0.91, 'drift'),
    # 6. the Uruk tablet
    (t(2, 'apparues') + 1.0, 8950, 0, 1.05, 'go'),
    (t(2, 'Cette') - 0.2, 8950, 0, 1.10, 'drift'),
    # 7. the scribe and the goods
    (t(2, 'Cette') + 1.4, 10450, 0, 0.95, 'go'),
    (t(2, 'mythes', 2) - 0.2, 10450, 0, 0.99, 'drift'),
    # 8. the dig, a slow push to the end of the act
    (t(2, 'mythes', 2) + 1.5, 12200, 0, 0.92, 'go'),
    (END, 12200, 0, 0.98, 'drift'),
]
BOARD = BD.Board(ENTRIES, end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)
for _e in ENTRIES:                 # felt-tip marker colouring (VOX_MARKER=0 for ink only), maps included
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
