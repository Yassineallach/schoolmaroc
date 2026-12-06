"""Acte 3 : Le mythe d'Atrahasis. Narration clips 5-6. Directed camera, the Himiko spread.

The act opens at rest on act 2's sky tablet and travels on to the right:
  1. « Selon le mythe d'Atrahasis… vers 1700 »: down to the Atrahasis tablet, a slow push;
  2. « les dieux se partageaient… les Igigi devaient creuser les canaux »: to the minor gods digging,
     a pan along the line of diggers toward the great gods watching;
  3. « Épuisés, ils se sont révoltés »: up to the revolt (tools on the fire, torches at the gate);
  4. « Enki… a proposé de créer les êtres humains »: right to Enki before the gods;
  5. « façonnés avec de l'argile mêlée au sang d'un dieu »: down to the goddess and the clay
     figures (humans come from the earth), locked off through « pas question… de manipulation »;
  6. « leur vacarme a empêché Enlil de dormir »: to Enlil above the noisy town;
  7. « des fléaux »: the dry field, quick;
  8. « Enki a toutefois averti… Atrahasis (Ziusudra)… un bateau »: to the round boat, a pan from the
     family to the animals going aboard;
  9. « les dieux ont accepté que l'humanité survive… la mort, les naissances »: on to death and birth;
 10. « Le récit n'évoque ni… aucun déluge universel »: one pull back over the plagues, the flood and the limits.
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

POS = {'G12': (16450, 1400), 'G13': (18200, 1500), 'G14': (19900, 300), 'G15': (21600, 300),
       'G16': (23300, 1450), 'G17': (25000, 1450), 'G18': (26600, 1500), 'G19': (28300, 1450),
       'G20': (30000, 1450)}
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
    (0.0, 14800, 130, 0.95),
    (0.3, 14800, 130, 0.95, 'drift'),
    # 1. down to the Atrahasis tablet, a slow push
    (1.8, 16450, 1400, 0.82, 'go'),
    (t(5, 'partageaient') - 0.2, 16450, 1400, 0.86, 'drift'),
    # 2. to the Igigi digging, a pan along them toward the great gods watching
    (t(5, 'partageaient') + 1.3, 18100, 1500, 0.92, 'go'),
    (t(5, 'Epuises') - 0.2, 18400, 1450, 0.95, 'drift'),
    # 3. up to the revolt
    (t(5, 'Epuises') + 1.2, 19900, 300, 0.92, 'go'),
    (t(5, 'Pour', 2) - 0.2, 19950, 300, 0.98, 'drift'),
    # 4. right to Enki before the gods
    (t(5, 'Pour', 2) + 1.3, 21600, 280, 0.92, 'go'),
    (t(5, 'humains', 2) - 0.2, 21550, 280, 0.97, 'drift'),
    # 5. down to the clay: humans come from the earth; locked off through « pas question… »
    (t(5, 'humains', 2) + 1.3, 23300, 1480, 0.95, 'go'),
    (C6 + 0.6, 23300, 1480, 0.95, 'drift'),
    # 6. to Enlil above the noisy town
    (C6 + 2.0, 25000, 1450, 0.92, 'go'),
    (t(6, 'fleaux') - 0.1, 25050, 1420, 0.97, 'drift'),
    # 7. the dry field, quick
    (t(6, 'fleaux') + 0.9, 26600, 1500, 1.00, 'go'),
    (t(6, 'Enki') - 0.1, 26600, 1500, 1.03, 'drift'),
    # 8. to the round boat, a pan from the family to the animals going aboard
    (t(6, 'Enki') + 1.2, 28150, 1480, 0.90, 'go'),
    (t(6, 'Apres') - 0.1, 28450, 1450, 0.95, 'drift'),
    # 9. on to death and birth: the limits of the humans who survive
    (t(6, 'Apres') + 1.3, 30000, 1450, 0.95, 'go'),
    (RECIT - 0.2, 30000, 1450, 0.99, 'drift'),
    # 10. one pull back over the plagues, the flood and the limits: the myth whole
    (RECIT + 1.8, 28560, 1700, 0.375, 'go'),
    (END, 28560, 1700, 0.385, 'drift'),
]
MARKS = [BD.Note('aucun déluge universel', 190, (28560, 2600), t(6, 'universel'))]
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
