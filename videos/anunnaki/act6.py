"""Acte 6 : l'outro parlé de la chaîne (clips 11-14, the same recording in every film), then the
end screen (brand.outro_scene, without the comment question).

  1. « Et si vous souhaitez continuer à explorer… »: held on act 5's astronomer;
  2. « …partager nos vidéos avec ceux qui, comme vous, aiment apprendre »: down and right to a screen
     whose arrows go out to three people (O01);
  3. « Chaque abonnement, commentaire et partage »: straight up to a row of three, one per word: the
     subscribe button (O02, the channel orange), a speech bubble (O03), the share arrow (O04);
  4. « C'est aussi le meilleur moyen de soutenir cette chaîne »: a close-up on the subscribe button;
  5. « Mais ne vous sentez pas obligés… si nombreux »: straight down to a crowd (O05);
  6. « Merci d'avoir regardé. »: written under the crowd; then the end screen.
"""
import json
import sys
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import brand
import act1, act2, act3, act4, act5
import marker as MK
from ta import chainer, write

CLIPS = (11, 12, 13, 14)
cue = make_cue(CLIPS)

MK.SEEDS.update({k: [tuple(s) for s in v] for k, v in json.load(open('assets/outro_seeds.json')).items()})

POS = {'O01': (35900, 1600), 'O02': (36950, 350), 'O03': (37900, 350), 'O04': (38700, 350),
       'O05': (37750, 1650)}
BD.LAYOUT.update(POS)

t = lambda c, w, n=1: cue(c, w, n)
E = BD.Entry
ENTRIES = [
    E('O01', 'partager nos vidéos', t(11, 'meilleur'), scale=0.95, max_dur=2.4),
    E('O02', 'abonnement', t(12, 'abonnement') - 0.2, scale=0.50, max_dur=1.0, stay=True),
    E('O03', 'commentaire', t(12, 'commentaire') - 0.3, scale=0.42, max_dur=1.0, stay=True),
    E('O04', 'partage', t(12, 'partage') - 0.2, scale=0.42, max_dur=1.0, stay=True),
    E('O05', 'si nombreux', t(13, 'Mais') + 0.6, scale=1.0, max_dur=4.0),
]
END_V = cue.total + 1.2                     # the last word, a short hold, then the end screen
END = END_V + brand.outro_seconds()

KEYS = [
    # held on act 5's astronomer while « continuer à explorer ce monde fascinant » is said
    (0.0, 34100, 440, 0.95),
    (t(11, 'meilleur') - 0.2, 34100, 430, 0.98, 'drift'),
    # 2. down and right to the screen and its three viewers, a push toward them
    (t(11, 'meilleur') + 1.3, 35900, 1600, 0.90, 'go'),
    (t(12, 'Chaque') - 0.5, 36050, 1590, 0.95, 'drift'),
    # 3. straight up to the row: subscribe, comment, share
    (t(12, 'abonnement') + 0.8, 37760, 380, 0.76, 'go'),
    (t(12, 'aussi') - 0.3, 37800, 370, 0.79, 'drift'),
    # 4. a close-up on the subscribe button
    (t(12, 'aussi') + 1.1, 36950, 360, 1.45, 'go'),
    (t(13, 'Mais') - 0.1, 36950, 360, 1.48, 'drift'),
    # 5. straight down to the crowd, held through « merci »
    (t(13, 'Mais') + 1.4, 37750, 1660, 0.88, 'go'),
    (END_V, 37750, 1700, 0.93, 'drift'),
]
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES + act3.ENTRIES + act4.ENTRIES + act5.ENTRIES,
                 end=END_V, cam=BD.Camera(KEYS), marks=[], before_marks=act3.MARKS + act4.MARKS)
G, chain = chainer(ENTRIES)
for _e in ENTRIES:
    MK.colour(_e, dur=1.2 if _e.code in ('O02', 'O03', 'O04') else 2.2)

chain('O05', [(lambda at: write('Merci d’avoir regardé', 110, 0.50, 1.15, at, frac='ink'), t(14, 'Merci'))])

SHOTS = [(0.0, BOARD.scene), (END_V, brand.outro_scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
