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
from ta import chainer, write, side, over, big, under

CLIPS = (18, 19, 20, 21, 22)
cue = make_cue(CLIPS)

POS = {'G43': (74800, 1700), 'G44': (76800, 2700), 'G45': (78700, 1700), 'G46': (80700, 2700),
       'G47': (82900, 1700), 'G48': (85100, 2700), 'G49': (87100, 1700), 'G50': (89100, 2700),
       'G51': (91000, 1700), 'G52': (92900, 2650), 'G53': (94900, 1800)}
BD.LAYOUT.update(POS)

t = lambda c, w, n=1: cue(c, w, n)
E = BD.Entry
ENTRIES = [
    E('G43', 'la paix, la guerre au loin', 1.6, scale=1.1, max_dur=2.6),
    E('G44', 'les présents à la porte', t(18, 'On') + 0.6, scale=1.05, max_dur=2.0),
    E('G45', 'une belle vie', t(18, 'Ils') + 0.6, scale=1.05, max_dur=2.2),
    E('G46', 'greniers et marchés', t(18, 'impots') + 0.3, scale=1.05, max_dur=2.0),
    E('G47', 'le tumulus', t(19, 'mort') + 0.2, scale=1.2, max_dur=2.4),
    E('G48', 'les serviteurs', t(19, 'Plus') + 0.5, scale=1.1, max_dur=1.8),
    E('G49', 'le successeur', t(20, 'Et') + 0.6, scale=1.05, max_dur=2.4),
    E('G50', 'le chaos', t(20, 'chaos') + 0.3, scale=1.05, max_dur=1.6),
    E('G51', 'Iyo', t(20, 'jeune') + 0.3, scale=1.05, max_dur=2.2),
    E('G52', 'plus rien d’écrit', t(21, 'Et') + 0.4, scale=1.05, max_dur=1.6),
    E('G53', 'le miroir sur le tumulus', t(22, 'Est') + 0.4, scale=1.2, max_dur=5.0),
]
END = cue.total + 1.6               # the last drawing held a moment, then the outro

SHIFT = {'G53': (0, 150), 'G51': (60, -40)}


def _keys():
    k = [(0.0, 72600, 2670, 0.86), (0.3, 72600, 2670, 0.86, 'drift')]
    stops = [(e.code, e.arrive) for e in ENTRIES]
    zoom = {'G47': (0.84, 0.90), 'G53': (0.80, 0.88), 'G43': (0.88, 0.94), 'G51': (0.98, 1.04)}
    for i, (code, at) in enumerate(stops):
        x, y = POS[code]
        dx, dy = SHIFT.get(code, (0, 0))
        z0, z1 = zoom.get(code, (0.92, 0.98))
        last = i + 1 == len(stops)
        nxt = END if last else stops[i + 1][1] - 0.2
        k += [(at + (0.3 if i else 0.3), x + dx, y + dy, z0, 'go'), (nxt, x + dx, y + dy, z1, 'drift')]
    return k


KEYS = _keys()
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


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
