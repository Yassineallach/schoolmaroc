"""Acte 4 : Les dons du ciel. Narration clips 7-8. Directed camera, the Himiko spread, as in act 1.

The act opens at rest on act 3's pull-back and travels on to the right:
  1. « les dieux avaient transmis aux humains les bases de la civilisation »: up to the god handing
     the seed plough, a pan toward the spinner and the potter;
  2. « Enki détenait les « me »… Inanna les lui avait dérobés »: down to the river, a pan with
     Inanna's boat sailing away;
  3. « la royauté est « descendue du ciel » »: up to the King List; the star is pressed above it on
     « descendue », the camera comes down from the star to the prism;
  4. « ziggourats… reliaient la terre au ciel »: down to the ziggurat's foot, a slow tilt up its
     stairway to the star pressed above the shrine on « ciel »; held through « Rien ne prouve… »;
  5. « sept dieux qui décrètent les destinées : An, Enlil… »: up to the parchment, the pen writes
     the seven names, each with the star before it, as the tablets write them.
"""
import sys
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import act1, act2, act3
import marker as MK
from ta import chainer, write, side, over, big, under

CLIPS = (7, 8)
cue = make_cue(CLIPS)

POS = {'G21': (31800, 300), 'G22': (33500, 1350), 'G23': (35150, 250), 'G24': (36950, 1250)}
BD.LAYOUT.update(POS)

t = lambda c, w, n=1: cue(c, w, n)
C8 = t(8, 'Les')
E = BD.Entry
ENTRIES = [
    E('G21', 'les dons des dieux', 1.0, scale=1.0, max_dur=2.6),
    E('G22', 'Inanna et les me', t(7, 'Enki') + 0.4, scale=1.0, max_dur=2.6),
    E('G23', 'la Liste royale', t(7, 'Liste') + 0.4, scale=1.7, max_dur=1.6),
    E('G24', 'la ziggourat d’Ur', t(7, 'Quant') + 0.5, scale=1.1, max_dur=3.0),
]
END = cue.total + 1.2

# the seven names, written in a column on the parchment, each with the star before it
NX, NY, STEP = 38750, -80, 112
NAMES = [('An', 'An'), ('Enlil', 'Enlil'), ('Enki', 'Enki'), ('Ninhursag', 'Ninhursag'),
         ('Nanna', 'Nanna'), ('Utu', 'Utu'), ('Inanna', 'Inanna')]

KEYS = [
    # the act opens at rest on act 3's pull-back
    (0.0, 28280, 1400, 0.38),
    (0.3, 28280, 1400, 0.38, 'drift'),
    # 1. up and right to the gift of the plough, a pan toward the crafts
    (2.9, 31700, 300, 0.92, 'go'),
    (t(7, 'Enki') - 0.2, 31950, 300, 0.96, 'drift'),
    # 2. down to the river, a pan with Inanna's boat sailing away
    (t(7, 'Enki') + 1.3, 33350, 1350, 0.92, 'go'),
    (t(7, 'Liste') - 0.2, 33650, 1330, 0.95, 'drift'),
    # 3. up to the sky above the King List, then down with the star to the prism (« descendue »)
    (t(7, 'Liste') + 1.3, 35150, 50, 0.88, 'go'),
    (t(7, 'Quant') - 0.2, 35150, 120, 0.93, 'drift'),
    # 4. down to the ziggurat's foot, then a slow tilt up its stairway to the sky
    (t(7, 'Quant') + 1.3, 36950, 1380, 0.95, 'go'),
    (t(8, 'liste') - 0.3, 36950, 1100, 0.92, 'drift'),
    # 5. up to the parchment where the seven names are written
    (t(8, 'liste') + 0.9, 38950, 130, 0.86, 'go'),
    (END, 38950, 150, 0.90, 'drift'),
]
MARKS = [BD.Note('pas de liste complète des Anunnaki', 70, (38950, NY - 300), t(8, 'liste')),
         BD.Note('« les sept qui décrètent les destinées »', 62, (38950, NY - 170), t(8, 'sept'))]
for k, nm in enumerate(NAMES):
    at = t(8, nm[1], nm[2] if len(nm) > 2 else 1)
    y = NY + k * STEP
    MARKS += [BD.StarMark((NX, y), 34, at - 0.15, 0.5), BD.Note(nm[0], 78, (NX + 70, y), at + 0.2, anchor='l')]
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES + act3.ENTRIES, end=END, cam=BD.Camera(KEYS), marks=MARKS)
G, chain = chainer(ENTRIES)
for _e in ENTRIES:                 # felt-tip marker colouring: the user's own colours
    MK.colour(_e)

chain('G22', [(lambda at: under('les « me »', at, size=84), t(7, 'me'))])
chain('G23', [(lambda at: BD.star(0.50, 0.13, 64, at, 1.0), t(7, 'descendue') - 0.3),
              (lambda at: write('« descendue du ciel »', 72, 0.56, 0.13, at, frac='box', anchor='l'), t(7, 'ciel'))])
chain('G24', [(lambda at: under('ziggourat', at, size=88), t(7, 'ziggourats')),
              (lambda at: BD.star(0.50, 0.08, 56, at, 1.0), t(7, 'ciel', 2))])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
