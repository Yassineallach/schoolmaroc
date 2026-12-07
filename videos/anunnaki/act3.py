"""Acte 3 : Le mythe d'Atrahasis. Narration clips 5-6. Directed camera, the Himiko spread.

The act opens at rest on act 2's sky tablet and travels on to the right, up and down as in act 1:
  1. « Selon le mythe d'Atrahasis… vers 1700 »: down to the Atrahasis tablet, a slow push;
  2. « les Igigi devaient creuser les canaux »: up to the minor gods digging, a pan toward the great gods;
  3. « Épuisés, ils se sont révoltés »: up, the revolt rises with its torches;
  4. « Enki… a proposé de créer les êtres humains »: right to Enki before the gods;
  5. « façonnés avec de l'argile »: down to the clay (humans come from the earth), locked off;
  6. « leur vacarme a empêché Enlil de dormir »: up to Enlil on his roof;
  7. « des fléaux »: down to the dry earth, quick;
  8. « un bateau »: up to the round boat, a pan from the family to the animals;
  9. « la mort et la maîtrise des naissances »: down to death and birth;
 10. « Aucun déluge universel »: back to the left, down to the boat, the words written under it.
"""
import sys
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import act1, act2
import marker as MK
from ta import chainer, write, side, over, big, under

CLIPS = (5, 6)
cue = make_cue(CLIPS)

POS = {'G12': (11900, 1450), 'G13': (13600, 1500), 'G14': (13600, 250), 'G15': (15300, 300),
       'G16': (15300, 1550), 'G17': (17000, 300), 'G18': (16800, 1550), 'G19': (18600, 1600),
       'G20': (20200, 500)}
BD.LAYOUT.update(POS)

t = lambda c, w, n=1: cue(c, w, n)
C6 = t(6, 'Dans')
RECIT = t(6, 'recit', 2)
E = BD.Entry
ENTRIES = [
    E('G12', 'la tablette d’Atrahasis', 0.6, scale=0.95, max_dur=2.4),
    E('G13', 'les Igigi creusent', t(5, 'partageaient') + 0.3, scale=1.0, max_dur=2.6),
    E('G14', 'la révolte', t(5, 'Epuises') + 0.3, scale=1.0, max_dur=2.0),
    E('G15', 'Enki', t(5, 'Pour', 2) + 0.6, scale=1.0, max_dur=2.4),
    E('G16', 'l’argile et le sang', t(5, 'humains', 2) + 0.3, scale=1.0, max_dur=2.6),
    E('G17', 'Enlil ne dort pas', C6 + 0.8, scale=1.0, max_dur=2.6),
    E('G18', 'les fléaux', t(6, 'fleaux') + 0.2, scale=0.75, max_dur=1.0),
    E('G19', 'le bateau rond', t(6, 'Enki') + 0.4, scale=1.1, max_dur=4.0),             # a key drawing
    E('G20', 'la mort et les naissances', t(6, 'Apres') + 0.6, scale=1.0, max_dur=2.4),
]
END = cue.total + 1.2

KEYS = [
    # the act opens at rest on act 2's last view, Marduk's star
    (0.0, 10250, 80, 0.95),
    (0.3, 10250, 80, 0.95, 'drift'),
    # 1. down to the Atrahasis tablet (the old texts), a slow push
    (1.8, 11900, 1450, 0.82, 'go'),
    (t(5, 'partageaient') - 0.2, 11900, 1450, 0.86, 'drift'),
    # 2. level, right to the Igigi digging, a pan toward the great gods watching
    (t(5, 'partageaient') + 1.3, 13450, 1520, 0.92, 'go'),
    (t(5, 'Epuises') - 0.2, 13750, 1500, 0.95, 'drift'),
    # 3. straight up: the revolt rises, the torches raised
    (t(5, 'Epuises') + 1.2, 13600, 250, 0.92, 'go'),
    (t(5, 'Pour', 2) - 0.2, 13650, 250, 0.98, 'drift'),
    # 4. level, right to Enki before the gods (the council of the gods)
    (t(5, 'Pour', 2) + 1.3, 15300, 280, 0.92, 'go'),
    (t(5, 'humains', 2) - 0.2, 15250, 280, 0.97, 'drift'),
    # 5. straight down to the clay (humans come from the earth), a close push
    (t(5, 'humains', 2) + 1.3, 15300, 1580, 1.02, 'go'),
    (C6 + 0.6, 15300, 1580, 1.10, 'drift'),
    # 6. up to Enlil on his roof, above the noisy town
    (C6 + 2.0, 17000, 280, 0.92, 'go'),
    (t(6, 'fleaux') - 0.1, 17050, 250, 0.97, 'drift'),
    # 7. straight down to the dry earth: the plagues, quick
    (t(6, 'fleaux') + 0.9, 16800, 1550, 1.00, 'go'),
    (t(6, 'Enki') - 0.1, 16800, 1550, 1.03, 'drift'),
    # 8. level, right to the round boat, a pan from the family to the animals going aboard
    (t(6, 'Enki') + 1.2, 18450, 1630, 0.90, 'go'),
    (t(6, 'Apres') - 0.1, 18750, 1600, 0.95, 'drift'),
    # 9. up to death and birth: the limits of the humans who survive
    (t(6, 'Apres') + 1.3, 20200, 520, 0.95, 'go'),
    (t(6, 'Aucun') - 0.3, 20200, 520, 0.99, 'drift'),
    # 10. back to the left, down to the boat: « aucun déluge universel » written under it (no pull-back)
    (t(6, 'Aucun') + 1.3, 18600, 1760, 0.88, 'go'),
    (END, 18600, 1770, 0.91, 'drift'),
]
MARKS = [BD.Note('aucun déluge universel', 100, (18600, 2330), t(6, 'universel'))]
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES, end=END, cam=BD.Camera(KEYS), marks=MARKS)
G, chain = chainer(ENTRIES)
for _e in ENTRIES:                 # felt-tip marker colouring: the user's own colours
    MK.colour(_e)

chain('G12', [(lambda at: over('Atrahasis', at, size=96), t(5, 'mythe') + 0.15),
              (lambda at: under('vers 1700 av. J.-C.', at, size=72), t(5, '1700'))])
chain('G13', [(lambda at: under('Igigi', at, size=96), t(5, 'Igigi'))])
chain('G15', [(lambda at: under('Enki', at, size=96), t(5, 'Enki'))])
chain('G16', [(lambda at: under('argile + sang d’un dieu', at, size=76), t(5, 'sang'))])
chain('G17', [(lambda at: under('Enlil', at, size=96), t(6, 'Enlil'))])
chain('G19', [(lambda at: under('Atrahasis (Ziusudra)', at, size=80), t(6, 'Ziusudra'))])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
