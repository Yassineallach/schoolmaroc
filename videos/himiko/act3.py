"""Acte 3 : Qui gouvernait ? Narration clips 9-10. Directed camera, one move per sentence.

The act opens at rest on act 2's last view (the brother and her closed hall) and travels on:
  1. « cette histoire a été écrite par les Chinois »: to the Wei scribe;
  2. « Les Yayoi n'avaient pas de système d'écriture »: down to the scribe writing beside a Yayoi elder
     telling a story aloud: they wrote, the Yayoi spoke;
  3. « ne reçoivent pas les ambassadeurs… un subalterne »: a pan from the bowing envoys to the
     official who receives them;
  4. « les Chinois aient cru à tort… jamais directement à elle »: to the envoy and the brother, then a
     push into the silhouette behind the screen; « Difficile de savoir… »: a « ? » beside her;
  5. « pas une simple figure de proue… le pouvoir suprême »: to the queen seated above, her brother and
     the officials bowing below her;
  6. « suivaient à la lettre… leur chaman »: to the people kneeling behind their shaman.
No sun in this act: the outsiders never see her.
"""
import sys
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import act1
import act2
import marker as MK
from ta import chainer, write, side, over, big, under

CLIPS = (9, 10)
cue = make_cue(CLIPS)

POS = {'G18': (24400, 1600), 'G19': (25850, 2650), 'G20': (27500, 1650), 'G21': (29400, 1700),
       'G22': (31400, 1650), 'G23': (33200, 1800)}
BD.LAYOUT.update(POS)

t = lambda c, w, n=1: cue(c, w, n)
E = BD.Entry
ENTRIES = [
    E('G18', 'le scribe chinois', 1.6, scale=1.1, max_dur=1.6),
    E('G19', 'ils écrivaient, les Yayoi parlaient', t(9, 'Les', 2) + 1.1, scale=1.0, max_dur=1.2),
    E('G20', 'les envoyés à la porte', t(9, 'courant') + 0.9, scale=1.1, max_dur=2.4),
    E('G21', 'le frère, l’envoyé, la silhouette', t(9, 'Il', 2) + 1.0, scale=1.15, max_dur=2.6),
    E('G22', 'la chamane au-dessus de son frère', t(10, 'Il') + 1.6, scale=1.1, max_dur=2.4),
    E('G23', 'ils suivent la chamane', t(10, 'Les', 2) + 1.4, scale=1.15, max_dur=2.2),
]
END = cue.total + 1.2

# the silhouette behind the screen, in G21's image (fractions), as a board point
_w21, _h21 = 1518, 1012
SIL = (POS['G21'][0] + (0.82 - 0.5) * _w21, POS['G21'][1] + (0.42 - 0.5) * _h21)

KEYS = [
    # the act opens at rest on act 2's last view
    (0.0, 21930, 2050, 0.73),
    (0.3, 21930, 2050, 0.73, 'drift'),
    # 1. to the Wei scribe
    (1.9, 24400, 1680, 0.92, 'go'),
    (t(9, 'Les', 2) + 0.1, 24400, 1680, 0.97, 'drift'),
    # 2. down to the scribe and the storyteller: they wrote, the Yayoi spoke
    (t(9, 'Les', 2) + 1.3, 25850, 2700, 0.95, 'go'),
    (t(9, 'courant') - 0.5, 25850, 2700, 0.99, 'drift'),
    # 3. from the bowing envoys to the official who receives them
    (t(9, 'courant') + 1.0, 27200, 1700, 0.95, 'go'),
    (t(9, 'Il', 2) - 0.2, 27750, 1700, 0.98, 'drift'),
    # 4. to the envoy and the brother, then a push into her silhouette behind the screen
    (t(9, 'Il', 2) + 1.5, 29400, 1720, 0.92, 'go'),
    (t(9, 'jamais') - 0.3, 29400, 1720, 0.96, 'drift'),
    (t(9, 'elle') + 0.6, SIL[0], SIL[1], 1.30, 'go'),
    (t(10, 'Il') - 0.2, SIL[0] + 20, SIL[1], 1.36, 'drift'),
    # 5. to the queen above her bowing brother
    (t(10, 'Il') + 1.6, 31400, 1600, 0.90, 'go'),
    (t(10, 'Les', 2) + 0.2, 31400, 1600, 0.96, 'drift'),
    # 6. to the people kneeling behind their shaman, a slow push to the end
    (t(10, 'Les', 2) + 1.8, 33200, 1800, 0.92, 'go'),
    (END, 33200, 1760, 0.99, 'drift'),
]
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES, end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)
for _e in ENTRIES:                 # felt-tip marker colouring (VOX_MARKER=0 for ink only)
    MK.colour(_e)

chain('G18', [(lambda at: under('les Chinois', at, size=84, dur=0.9), t(9, 'Chinois'))])
chain('G19', [(lambda at: write('pas d’écriture', 76, 0.76, 1.08, at, frac='ink', dur=1.0), t(9, 'd’écriture'))])
chain('G20', [(lambda at: over('un subalterne', at, size=76), t(9, 'subalterne'))])
chain('G21', [(lambda at: write('?', 150, 1.03, 0.45, at, frac='box', anchor='l', dur=0.6), t(9, 'savoir'))])
chain('G22', [(lambda at: over('pouvoir suprême', at, size=84, dur=1.1), t(10, 'supreme'))])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
