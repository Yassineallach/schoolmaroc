"""Acte 4 : Le pouvoir des kami. Narration clips 11-12. Directed camera, one move per sentence.

The act opens at rest on act 3's last view (the people kneeling behind their shaman) and travels on:
  1. « des raisons religieuses plutôt que militaires »: to the mirror and beads, the spears left idle;
  2. « au début de son adolescence »: down to the girl seated in her ritual robes;
  3. « tirait son pouvoir de la religion »: to the mirror raised to the sky; the sun (the motif) is
     drawn above it as « religion » is said;
  4. « chacun des royaumes soumis à Yamatai »: to Yamatai's palace on its hill; « avait à sa tête un
     chaman »: one pull back to the three shamans, each leading its people, all bowing toward it;
  5. « déléguait… à un subalterne… missions religieuses »: down to the official at work, the shaman
     praying behind him;
  6. « par la magie et la sorcellerie »: to the bone cracking over the fire;
  7. « une fine stratège politique »: down to the hand placing pebbles on the map;
  8. « habile et talentueuse… aussi longtemps »: to the queen, older; the sun drawn above her; a slow
     push to the end of the act.
"""
import sys
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import act1
import act2
import act3
import marker as MK
from ta import chainer, write, side, over, big, under

CLIPS = (11, 12)
cue = make_cue(CLIPS)

POS = {'G24': (35100, 1650), 'G25': (36550, 2550), 'G26': (38050, 1550), 'G27': (40200, 1800),
       'G28': (42500, 2750), 'G29': (44450, 1650), 'G30': (46200, 2600), 'G31': (48000, 1700)}
BD.LAYOUT.update(POS)

t = lambda c, w, n=1: cue(c, w, n)
E = BD.Entry
ENTRIES = [
    E('G24', 'le miroir, les lances au repos', 1.6, scale=1.0, max_dur=2.4),
    E('G25', 'une adolescente', t(11, 'Elle') + 0.9, scale=1.0, max_dur=2.0),
    E('G26', 'le miroir levé vers le ciel', t(11, 'Voila') + 0.9, scale=1.0, max_dur=2.0),
    E('G27', 'chaque royaume, son chaman, sous Yamatai', t(12, 'Certains') + 1.0, scale=1.3, max_dur=2.4),
    E('G28', 'le chaman délègue', t(12, 'qui') + 0.8, scale=1.15, max_dur=2.6),
    E('G29', 'la divination par le feu', t(12, 'textes') + 0.8, scale=1.0, max_dur=2.0),
    E('G30', 'la main du stratège', t(12, 'moins') + 0.8, scale=1.0, max_dur=1.8),
    E('G31', 'la reine, âgée', t(12, 'Quelque') + 0.8, scale=1.25, max_dur=5.0),
]
END = cue.total + 1.2

KEYS = [
    # the act opens at rest on act 3's last view
    (0.0, 33200, 1760, 0.99),
    (0.3, 33200, 1760, 0.99, 'drift'),
    # 1. to the mirror and beads, the spears left idle
    (1.9, 35100, 1650, 0.95, 'go'),
    (t(11, 'Elle') - 0.2, 35100, 1650, 1.00, 'drift'),
    # 2. down to the girl in her ritual robes
    (t(11, 'Elle') + 1.4, 36550, 2550, 0.95, 'go'),
    (t(11, 'Voila') - 0.2, 36550, 2530, 1.00, 'drift'),
    # 3. to the mirror raised to the sky; the sun is drawn above it
    (t(11, 'Voila') + 1.4, 38050, 1500, 0.95, 'go'),
    (t(12, 'Certains') - 0.2, 38050, 1480, 1.00, 'drift'),
    # 4. to Yamatai's palace on its hill, then one pull back to the three shamans bowing toward it
    (t(12, 'Certains') + 1.6, 40200, 1340, 1.15, 'go'),
    (t(12, 'tete') - 0.4, 40200, 1330, 1.20, 'drift'),
    (t(12, 'tete') + 1.0, 40200, 1820, 0.93, 'go'),
    (t(12, 'qui') + 0.3, 40200, 1820, 0.95, 'drift'),
    # 5. down to the official at work, the shaman praying behind him
    (t(12, 'qui') + 1.5, 42500, 2900, 0.90, 'go'),
    (t(12, 'textes') - 0.2, 42520, 2900, 0.94, 'drift'),
    # 6. to the bone cracking over the fire
    (t(12, 'textes') + 1.5, 44450, 1650, 0.95, 'go'),
    (t(12, 'moins') - 0.2, 44450, 1620, 1.00, 'drift'),
    # 7. down to the hand placing pebbles on the map
    (t(12, 'moins') + 1.4, 46200, 2620, 0.95, 'go'),
    (t(12, 'Quelque') - 0.2, 46200, 2620, 1.00, 'drift'),
    # 8. to the queen, older, the sun above her; a slow push to the end
    (t(12, 'Quelque') + 1.6, 48000, 1650, 0.90, 'go'),
    (END, 48000, 1680, 0.97, 'drift'),
]
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES + act3.ENTRIES, end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)
for _e in ENTRIES:                 # the felt-tip marker test (VOX_MARKER=0 for ink only)
    MK.colour(_e, dur=1.6 if _e.code == 'G24' else 2.2)   # G24: done before the camera leaves

chain('G25', [(lambda at: side('adolescente', at, size=80, y=0.35), t(11, 'adolescence'))])
chain('G26', [(lambda at: BD.sun(0.50, 0.12, 80, at, 1.4), t(11, 'religion'))])
chain('G28', [(lambda at: under('un subalterne', at, size=76), t(12, 'subaltern'))])
chain('G29', [(lambda at: side('magie', at, size=84, y=0.30), t(12, 'magie'))])
chain('G30', [(lambda at: under('stratège', at, size=84), t(12, 'strategie'))])
chain('G31', [(lambda at: BD.sun(0.50, 0.11, 85, at, 1.6), t(12, 'habile'))])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
