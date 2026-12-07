"""Acte 2 : Des dieux, pas des astronautes. Narration clips 3-4. Directed camera, the Himiko spread.

The act opens at rest on act 1's dig and travels on to the right:
  1. « les Anunnaki forment un groupe de grandes divinités »: up to the gods in assembly (the sky's
     people), a slow push while « Anunnaki » is written;
  2. « descendance d'An »: the star dingir (the motif, in oxblood) is pressed above them, « An » beside it;
  3. « Ils siègent en assemblée et décident des destinées »: a push toward the tablet, the star kept in frame;
  4. « Rien dans les textes… »: down to the assyriologist at her desk, locked off;
  5. « dieux astronautes… Zecharia Sitchin… rejetés »: right to the seal VA 243, a pan from the
     cylinder to its impression (the star Sitchin read as the solar system);
  6. « Nibiru… un astre associé au dieu Marduk »: up to the sky tablet and Marduk's emblems; the
     star drawn small in the empty sky, « un astre de Marduk » under it; a slow push to the end.
"""
import sys
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import act1
import marker as MK
from ta import chainer, write, side, over, big, under

CLIPS = (3, 4)
cue = make_cue(CLIPS)

POS = {'G08': (8300, 250), 'G09': (8300, 1500), 'G10': (10000, 1550), 'G11': (10150, 200)}
BD.LAYOUT.update(POS)

t = lambda c, w, n=1: cue(c, w, n)
AN = t(3, 'descendance', 2) + 0.5                  # « d'An »
E = BD.Entry
ENTRIES = [
    E('G08', 'l’assemblée des dieux', 0.6, scale=1.3, max_dur=5.0),              # a key drawing
    E('G09', 'l’assyriologue', t(3, 'Rien') + 1.0, scale=1.0, max_dur=2.4),
    E('G10', 'le sceau VA 243', t(3, 'theorie') + 0.9, scale=1.0, max_dur=2.4),
    E('G11', 'Nibiru, l’astre de Marduk', t(4, 'Le') + 1.0, scale=1.1, max_dur=2.6),
]
END = cue.total + 1.2

KEYS = [
    # the act opens at rest on act 1's last view, the dig
    (0.0, 5820, 1670, 0.97),
    (0.3, 5820, 1670, 0.97, 'drift'),
    # 1-2. up to the gods (wide, the empty sky above them kept in frame), a slow push
    (2.0, 8300, 300, 0.78, 'go'),
    (t(3, 'Ils') - 0.2, 8300, 280, 0.82, 'drift'),
    # 3. a close-up toward the tablet held up in the centre
    (t(3, 'Ils') + 1.3, 8300, 260, 1.02, 'go'),
    (t(3, 'Rien') - 0.2, 8300, 270, 1.07, 'drift'),
    # 4. straight down to the assyriologist, locked off: the pen is the only movement
    (t(3, 'Rien') + 1.4, 8300, 1500, 0.95, 'go'),
    (t(3, 'theorie') - 0.3, 8300, 1500, 0.95, 'drift'),
    # 5. level, right to the seal, a pan from the cylinder to its impression
    (t(3, 'theorie') + 1.3, 9850, 1570, 0.90, 'go'),
    (t(4, 'Le') - 0.2, 10400, 1550, 0.88, 'drift'),
    # 6. back a little and straight up to the sky tablet, a slow push toward the star
    (t(4, 'Le') + 1.5, 10170, 110, 0.90, 'go'),
    (END, 10250, 80, 0.95, 'drift'),
]
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES, end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)
for _e in ENTRIES:                 # felt-tip marker colouring: the user's own colours
    MK.colour(_e)

chain('G08', [(lambda at: under('Anunnaki', at, size=96), t(3, 'Anunnaki')),
              (lambda at: BD.star(0.47, 0.13, 62, at, 1.2), AN),
              (lambda at: write('An', 84, 0.535, 0.13, at, frac='box', anchor='l'), AN + 0.3)])
chain('G10', [(lambda at: under('XXe siècle', at, size=72), t(3, 'XXe')),
              (lambda at: over('Zecharia Sitchin', at, size=84), t(3, 'Zecharia')),
              (lambda at: side('rejeté par les spécialistes', at, size=64, y=0.55, dur=1.4), t(3, 'rejetes'))])
chain('G11', [(lambda at: over('Nibiru', at, size=96), t(4, 'Nibiru')),
              (lambda at: BD.star(0.87, 0.12, 46, at, 1.0), t(4, 'astre')),
              (lambda at: write('un astre de Marduk', 60, 0.76, 0.30, at, frac='box', anchor='l'), t(4, 'Marduk'))])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
