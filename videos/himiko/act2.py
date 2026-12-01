"""Acte 2 : La reine cachée. Narration clips 6-8. Directed camera, one move per sentence.

The act opens at rest on act 1's warriors and travels on to the right:
  1. « a vécu de 170 à 248… le peuple l'avait choisie »: to the queen seated alone, a slow push;
  2. « 1 000 servantes, 100 gardes et un unique serviteur »: a pan across the three groups, each
     number written under its group as it is said;
  3. « lui servait ses repas… Pourquoi un intermédiaire ? »: to the servant with the tray;
  4. « elle était chamane… converser avec les kami »: to the shaman before her mirror, a push toward
     the mirror where the sun (the motif) is drawn;
  5. « murailles, tours de guet, gardes »: to the palace; the sun again, small, above its wall;
  6. « Ce serviteur transmettait ses ordres »: down to the servant at the gate;
  7. « un frère cadet… selon les Chinois »: to the brother among his officials;
  8. « son frère dirigeait… elle vivait recluse »: one pull back that frames the brother and her
     closed hall side by side.
"""
import sys
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import act1
import marker as MK
from ta import chainer, write, side, over, big, under

CLIPS = (6, 7, 8)
cue = make_cue(CLIPS)

POS = {'G10': (11100, 1500), 'G11': (12900, 2700), 'G12': (14700, 1500), 'G13': (16900, 1650),
       'G14': (19100, 1350), 'G15': (19350, 2550), 'G16': (21200, 2050), 'G17': (22650, 1980)}
BD.LAYOUT.update(POS)

t = lambda c, w, n=1: cue(c, w, n)
E = BD.Entry
ENTRIES = [
    E('G10', 'la reine seule', 1.4, scale=1.15, max_dur=3.0),
    E('G11', '1 000, 100, 1', t(6, 'Elle') + 0.6, scale=1.25, max_dur=1.5),
    E('G12', 'le serviteur et le repas', t(7, 'Celui') + 1.0, scale=1.15, max_dur=2.2),
    E('G13', 'la chamane et son miroir', t(7, 'Parce') + 1.0, scale=1.15, max_dur=3.0),
    E('G14', 'le palais', t(7, 'Son') + 1.0, scale=1.1, max_dur=2.0),
    E('G15', 'le serviteur à la porte', t(7, 'Ce') + 0.8, scale=0.85, max_dur=1.2),
    E('G16', 'le frère cadet', t(8, 'Elle') + 1.0, scale=1.0, max_dur=2.4),
    E('G17', 'le palais fermé', t(8, 'On') + 1.0, scale=0.85, max_dur=1.6),
]
END = cue.total + 1.2

KEYS = [
    # the act opens at rest on act 1's last view
    (0.0, 9250, 1760, 0.99),
    (0.3, 9250, 1760, 0.99, 'drift'),
    # 1. to the queen alone, then a slow push through both sentences
    (1.9, 11100, 1420, 0.90, 'go'),
    (t(6, 'Elle') - 0.2, 11100, 1420, 0.96, 'drift'),
    # 2. a pan across the three groups as they are counted
    (t(6, 'Elle') + 1.2, 12550, 2880, 0.98, 'go'),
    (t(7, 'Celui') - 0.2, 13250, 2880, 0.98, 'drift'),
    # 3. to the servant with the tray
    (t(7, 'Celui') + 1.5, 15000, 1500, 0.90, 'go'),
    (t(7, 'Parce') - 0.2, 15020, 1480, 0.95, 'drift'),
    # 4. to the shaman, then a push toward her mirror while the sun is drawn in it
    (t(7, 'Parce') + 1.5, 17050, 1620, 0.90, 'go'),
    (t(7, 'Son') + 0.2, 16950, 1620, 0.97, 'drift'),
    # 5. to the palace behind its walls
    (t(7, 'Son') + 1.8, 19100, 1350, 0.92, 'go'),
    (t(7, 'Ce') - 0.2, 19100, 1380, 0.97, 'drift'),
    # 6. down to the servant at the gate, the voice of the palace
    (t(7, 'Ce') + 1.3, 19350, 2560, 0.98, 'go'),
    (t(8, 'Elle') - 0.2, 19350, 2570, 1.03, 'drift'),
    # 7. to the brother among his officials
    (t(8, 'Elle') + 1.5, 21200, 2080, 0.90, 'go'),
    (t(8, 'On') - 0.2, 21200, 2080, 0.92, 'drift'),
    # 8. one pull back: the brother and her closed hall side by side
    (t(8, 'On') + 1.6, 21900, 2050, 0.70, 'go'),
    (END, 21930, 2050, 0.73, 'drift'),
]
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES, end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)
for _e in ENTRIES:                 # felt-tip marker colouring (VOX_MARKER=0 for ink only)
    MK.colour(_e)

chain('G10', [(lambda at: over('170 – 248', at, size=88), t(6, '248'))])
chain('G11', [(lambda at: write('1 000', 84, 0.20, 1.07, at, frac='ink'), t(6, '000')),
              (lambda at: write('100', 84, 0.55, 1.07, at, frac='ink'), t(6, '100')),
              (lambda at: write('1', 84, 0.87, 1.07, at, frac='ink'), t(6, 'unique'))])
chain('G12', [(lambda at: side('un intermédiaire ?', at, size=72, y=0.42, dur=1.2), t(7, 'intermediaire'))])
chain('G13', [(lambda at: side('chamane', at, size=80, y=0.30), t(7, 'shaman')),
              (lambda at: BD.sun(0.149, 0.586, 56, at, 1.2), t(7, 'converser'))])
chain('G14', [(lambda at: BD.sun(0.71, 0.27, 45, at, 1.2), t(7, 'murailles'))])
chain('G16', [(lambda at: over('frère cadet', at, size=84), t(8, 'cadet')),
              (lambda at: under('selon les Chinois', at, size=72), t(8, 'Chinois'))])
chain('G17', [(lambda at: under('recluse', at, size=80), t(8, 'recluse'))])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
