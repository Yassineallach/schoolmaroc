"""Acte 6 : Après Himiko. Narration clips 18-22. Directed camera, one move per sentence; the act runs on
to the right, its own stretch of the board.

  1. « a régné dans la paix… même s'il a été question de guerres »: the harvest, the war bands far off;
  2. « son peuple semblait l'apprécier… les Chinois saluaient »: the gifts brought to her gate;
  3. « une assez belle vie… le vol n'existait pas »: the family meal, the door open;
  4. « les impôts… greniers et marchés »: the granaries and the market;
  5. « À sa mort, en 248… un tumulus de 100 mètres »: the mound; the sun sets behind it;
  6. « Plus de 100 serviteurs… »: the line of servants up the mound;
  7. « un homme lui a succédé… pas très doué »: the successor, lost, his officials quarrelling;
  8. « Le chaos et les luttes intestines »: the village fighting itself;
  9. « une jeune fille de 13 ans nommée Iyo… ramène la paix »: Iyo; the sun returns above her;
 10. « Et après ? On n'en sait rien »: the scroll that stops;
 11. « Est-ce la fin de Yamatai ?… On l'ignore »: the mirror on the mound, the sun low behind it; it
     answers the first drawing. A short hold, then the outro.
"""
import sys
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import scenes as S
import act1
import act2
import act3
import act4
import act5
import marker as MK
import brand
from ta import chainer, write, side, over, big, under

CLIPS = (18, 19, 20, 21, 22)
cue = make_cue(CLIPS)

POS = {'G43': (74800, 1700), 'G44': (76800, 2700), 'G45': (78700, 1700), 'G46': (80700, 2700),
       'G47': (82900, 1700), 'G48': (85100, 2700), 'G49': (87100, 1700), 'G50': (89100, 2700),
       'G51': (91000, 1700), 'G52': (92900, 2650), 'G53': (94900, 1800)}
BD.LAYOUT.update(POS)

t = lambda c, w, n=1: cue(c, w, n)
E = BD.Entry
# the sentence each drawing belongs to starts on this word: the camera sets off on it, lands about
# 1.5 s later, and the pen starts just before it lands (as in acts 1-5)
W0 = {'G43': 0.0, 'G44': t(18, 'On'), 'G45': t(18, 'Ils'), 'G46': t(18, 'impots'), 'G47': t(19, 'mort') - 0.4,
      'G48': t(19, 'Plus'), 'G49': t(20, 'Et'), 'G50': t(20, 'chaos') - 0.2, 'G51': t(20, 'jeune'), 'G52': t(21, 'Et'),
      'G53': t(22, 'Est')}
ENTRIES = [
    E('G43', 'la paix, la guerre au loin', 1.6, scale=1.1, max_dur=2.6),
    E('G44', 'les présents à la porte', W0['G44'] + 1.0, scale=1.05, max_dur=2.0),
    E('G45', 'une belle vie', W0['G45'] + 1.0, scale=1.05, max_dur=2.2),
    E('G46', 'greniers et marchés', W0['G46'] + 1.0, scale=1.05, max_dur=2.0),
    E('G47', 'le tumulus', W0['G47'] + 1.0, scale=1.2, max_dur=2.4),
    E('G48', 'les serviteurs', W0['G48'] + 1.0, scale=1.1, max_dur=1.8),
    E('G49', 'le successeur', W0['G49'] + 1.0, scale=1.05, max_dur=2.4),
    E('G50', 'le chaos', W0['G50'] + 0.8, scale=1.05, max_dur=1.6),
    E('G51', 'Iyo', W0['G51'] + 1.0, scale=1.05, max_dur=2.2),
    E('G52', 'plus rien d’écrit', W0['G52'] + 1.0, scale=1.05, max_dur=1.6),
    E('G53', 'le miroir sur le tumulus', W0['G53'] + 1.0, scale=1.2, max_dur=5.0),
]
END = cue.total + 1.6               # the last drawing held a moment, then the outro
_E = {e.code: e for e in ENTRIES}


def P(code, fx, fy):
    """A point of a drawing (fractions of its picture) on the board."""
    w, h = _E[code].d.layers(_E[code].scale)[0].size
    return (POS[code][0] + (fx - 0.5) * w, POS[code][1] + (fy - 0.5) * h)


def go(at, pt, z):
    return (at, pt[0], pt[1], z, 'go')


def drift(at, pt, z):
    return (at, pt[0], pt[1], z, 'drift')


nxt = lambda code: W0[code] - 0.2
KEYS = [
    (0.0, 72600, 2670, 0.86), (0.3, 72600, 2670, 0.86, 'drift'),
    # 1. the harvest; on « guerres », a slow pan up to the two war bands far away on the hill
    go(1.9, P('G43', 0.42, 0.52), 0.92), drift(t(18, 'guerres') - 0.3, P('G43', 0.45, 0.50), 0.95),
    go(t(18, 'guerres') + 1.2, P('G43', 0.68, 0.16), 1.16), drift(nxt('G44'), P('G43', 0.69, 0.15), 1.20),
    # 2. the villagers bringing gifts; a pan along them to the smiling guard at her gate
    go(W0['G44'] + 1.5, P('G44', 0.36, 0.52), 0.95), drift(nxt('G45'), P('G44', 0.62, 0.50), 0.98),
    # 3. the family meal; on « le vol n'existait pas », a drift to the open door and the baskets outside
    go(W0['G45'] + 1.5, P('G45', 0.42, 0.55), 0.94), drift(t(18, 'vol') - 0.4, P('G45', 0.47, 0.52), 0.97),
    go(t(18, 'vol') + 0.8, P('G45', 0.74, 0.40), 1.15), drift(nxt('G46'), P('G45', 0.75, 0.38), 1.18),
    # 4. taxes at the granaries (« impôts »), a pan across to the market (« marchés »)
    go(W0['G46'] + 1.5, P('G46', 0.34, 0.52), 1.00), drift(nxt('G47'), P('G46', 0.66, 0.52), 1.02),
    # 5. the mound, wide, the sun setting beside it; a slow push
    go(W0['G47'] + 1.6, P('G47', 0.50, 0.44), 0.84), drift(nxt('G48'), P('G47', 0.52, 0.44), 0.90),
    # 6. the line of servants; a pan up along them to the fire at the top
    go(W0['G48'] + 1.5, P('G48', 0.28, 0.62), 1.00), drift(nxt('G49') - 0.2, P('G48', 0.58, 0.40), 1.04),
    # 7. the successor on her platform, the officials quarrelling; a slow push into him, lost
    go(W0['G49'] + 1.5, P('G49', 0.50, 0.50), 0.94), drift(nxt('G50'), P('G49', 0.30, 0.38), 1.14),
    # 8. the village fighting itself; a slow push
    go(W0['G50'] + 1.3, P('G50', 0.50, 0.52), 0.95), drift(nxt('G51'), P('G50', 0.50, 0.52), 1.00),
    # 9. Iyo, the men lowering their spears; a slow tilt up to where the sun returns above her (« la paix »)
    go(W0['G51'] + 1.5, P('G51', 0.56, 0.62), 1.00), drift(nxt('G52'), P('G51', 0.56, 0.40), 1.02),
    # 10. the scroll: a pan from the writing to where it stops
    go(W0['G52'] + 1.5, P('G52', 0.30, 0.48), 1.05), drift(nxt('G53'), P('G52', 0.62, 0.48), 1.05),
    # 11. the mirror on the mound, the sun low behind; a slow push to the end
    go(W0['G53'] + 1.6, P('G53', 0.50, 0.62), 0.82), drift(END, P('G53', 0.50, 0.62), 0.90),
]
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES + act3.ENTRIES + act4.ENTRIES + act5.ENTRIES,
                 end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)
for _e in ENTRIES:
    MK.colour(_e, dur=1.8)

chain('G43', [(lambda at: under('50 ou 60 ans', at, size=84), t(18, '60'))])
chain('G47', [(lambda at: BD.sun(0.72, 0.17, 85, at, 1.4), t(19, 'mort')),
              (lambda at: over('248', at, size=92), t(19, '248')),
              (lambda at: under('100 m', at, size=88), t(19, 'metres'))])
chain('G51', [(lambda at: side('Iyo, 13 ans', at, size=84, y=0.40), t(20, 'Iyo')),
              (lambda at: BD.sun(0.50, 0.15, 62, at, 1.3), t(20, 'paix'))])
chain('G53', [(lambda at: BD.sun(0.76, 0.17, 72, at, 1.5), t(22, 'Est')),
              (lambda at: write('Yamatai = Yamato', 80, 0.46, 1.08, at, frac='ink', dur=1.4), t(22, 'Yamato')),
              (lambda at: write('?', 130, 0.86, 1.08, at, frac='ink', dur=0.6, colour=S.PAL.accent), t(22, 'rapport'))])

SHOTS = [(0.0, BOARD.scene)]
if brand.CFG['outro']['enabled']:                     # the channel outro after the closing hold
    SHOTS.append((END, brand.outro_scene, 'up'))
    END = END + brand.outro_seconds()


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
