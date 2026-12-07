"""Acte 5 : Les sept qui décrètent les destinées. Narration clips 9-10. Directed camera, the Himiko
spread, as in act 1: two rows, travelling right, up and down on the beats.

  1. « An, dieu du ciel »: up and right from the seven names to An's crown; the star above it;
  2. « Ki… la Terre… Enlil… avait séparé le ciel et la terre »: straight down from the sky band to Enlil;
  3. « Enki… protecteur d'Eridu »: level, right to Enki enthroned, a pan toward the temple of Eridu;
  4. « les Hourrites et les Hittites »: straight up to the map, the route north;
  5. « Nanna… la Lune. Son fils Utu… le Soleil »: down and right, a tilt from the sunrise to the crescent;
  6. « Inanna… Vénus… Ishtar »: straight up to Inanna; the star (Venus) pressed beside her;
  7. « Le culte… partagé par de nombreux peuples »: right to the peoples bringing offerings;
  8. « astronomie… système sexagésimal »: straight down, a close-up on the tablet YBC 7289, « base 60 »;
  9. « observations du ciel… et non… des visiteurs »: up to the astronomer, the star in his sky,
     held to the end (the outro follows).
"""
import sys
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import act1, act2, act3, act4
import marker as MK
from ta import chainer, write, side, over, big, under

CLIPS = (9, 10)
cue = make_cue(CLIPS)

POS = {'G25': (27300, 300), 'G26': (27300, 1550), 'G27': (29000, 1600), 'M02': (29000, 350),
       'G28': (30700, 1500), 'G29': (30700, 300), 'G32': (32500, 500), 'G30': (32400, 1700),
       'G31': (34100, 450)}
BD.LAYOUT.update(POS)

t = lambda c, w, n=1: cue(c, w, n)
C10 = t(10, 'Le')
E = BD.Entry
ENTRIES = [
    E('G25', 'le signe d’An', 0.3, scale=0.85, max_dur=1.6),
    E('G26', 'Enlil sépare le ciel et la terre', t(9, 'deesse') - 0.2, scale=1.0, max_dur=2.6),
    E('G27', 'Enki d’Eridu', t(9, 'Anki') + 0.2, scale=1.0, max_dur=2.4),
    E('M02', 'vers les Hourrites et les Hittites', t(9, 'Son culte') + 0.1, scale=0.95, max_dur=1.6),
    E('G28', 'Nanna et Utu', t(9, 'Nanna') + 0.2, scale=1.0, max_dur=2.4),
    E('G29', 'Inanna', t(9, 'Inanna') + 0.3, scale=1.0, max_dur=2.8),
    E('G32', 'un culte partagé', C10 + 0.3, scale=1.0, max_dur=3.0),
    E('G30', 'la tablette YBC 7289', t(10, 'developpe') + 0.2, scale=0.85, max_dur=1.8),
    E('G31', 'l’astronome', t(10, 'Elles') + 0.3, scale=1.05, max_dur=3.6),
]
END = cue.total + 1.5

KEYS = [
    # the act opens at rest on act 4's seven names
    (0.0, 25600, 1480, 0.90),
    # 1. up and right to An's crown, the star above it, a slow push
    (1.6, 27300, 300, 0.95, 'go'),
    (t(9, 'deesse') - 0.3, 27300, 280, 1.00, 'drift'),
    # 2. straight down from the sky band to Enlil and the mountains
    (t(9, 'deesse') + 1.2, 27300, 1560, 0.90, 'go'),
    (t(9, 'Anki') - 0.2, 27300, 1560, 0.94, 'drift'),
    # 3. level, right to Enki, a pan toward the temple of Eridu
    (t(9, 'Anki') + 1.3, 28850, 1600, 0.90, 'go'),
    (t(9, 'Son culte') - 0.2, 29100, 1580, 0.94, 'drift'),
    # 4. straight up to the map, the route north
    (t(9, 'Son culte') + 1.2, 29000, 360, 0.92, 'go'),
    (t(9, 'Nanna') - 0.2, 28900, 320, 0.96, 'drift'),
    # 5. down and right to Utu's sunrise, a tilt up toward Nanna's crescent
    (t(9, 'Nanna') + 1.3, 30700, 1550, 0.92, 'go'),
    (t(9, 'Inanna') - 0.2, 30700, 1430, 0.95, 'drift'),
    # 6. straight up to Inanna, the push toward Venus
    (t(9, 'Inanna') + 1.3, 30700, 300, 0.92, 'go'),
    (C10 - 0.2, 30850, 250, 0.97, 'drift'),
    # 7. level, right to the peoples bringing offerings, a pan along them to the shrine
    (C10 + 1.6, 32350, 500, 0.92, 'go'),
    (t(10, 'Les Mesopotamiens') - 0.3, 32650, 480, 0.96, 'drift'),
    # 8. straight down, a close-up on the tablet
    (t(10, 'Les Mesopotamiens') + 1.6, 32400, 1720, 1.02, 'go'),
    (t(10, 'Elles') - 0.2, 32400, 1720, 1.08, 'drift'),
    # 9. up and right to the astronomer, held to the end
    (t(10, 'Elles') + 1.4, 34100, 480, 0.90, 'go'),
    (END, 34100, 440, 0.95, 'drift'),
]
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES + act3.ENTRIES + act4.ENTRIES, end=END,
                 cam=BD.Camera(KEYS), marks=[], before_marks=act3.MARKS + act4.MARKS)
G, chain = chainer(ENTRIES)
for _e in ENTRIES:                 # felt-tip marker colouring: the user's own colours
    MK.colour(_e)

chain('G25', [(lambda at: under('An', at, size=96), t(9, 'An') + 0.3),
              (lambda at: BD.star(0.50, 0.10, 64, at, 1.0), t(9, 'ciel'))])
chain('G26', [(lambda at: under('Ki', at, size=80), t(9, 'Terre')),
              (lambda at: over('Enlil', at, size=88), t(9, 'Enlil'))])
chain('G27', [(lambda at: over('Enki', at, size=88), t(9, 'Anki') + 0.4),
              (lambda at: write('Eridu', 70, 0.84, 0.12, at, frac='box'), t(9, "d'Eridu"))])
_P = __import__('json').load(open('assets/M02.json'))['pins']
chain('M02', [(lambda at: write('Hourrites', 64, _P[1][0] + 0.09, _P[1][1] + 0.03, at, frac='box', anchor='l'), t(9, 'Hourrites')),
              (lambda at: write('Hittites', 64, _P[2][0], _P[2][1] - 0.07, at, frac='box'), t(9, 'Hittites')),
              (lambda at: write('Eridu', 58, _P[0][0] - 0.03, _P[0][1] + 0.05, at, frac='box', anchor='r'), t(9, 'Hittites') + 0.3)])
chain('G28', [(lambda at: write('Nanna', 72, 0.68, 0.08, at, frac='box', anchor='l'), t(9, 'Lune')),
              (lambda at: under('Utu', at, size=84), t(9, 'Soleil'))])
chain('G29', [(lambda at: over('Inanna', at, size=88), t(9, 'Inanna') + 0.5),
              (lambda at: BD.star(0.86, 0.14, 60, at, 1.0), t(9, 'Venus') - 0.2),
              (lambda at: write('Vénus', 70, 0.86, 0.25, at, frac='box'), t(9, 'Venus') + 0.2),
              (lambda at: under('Ishtar', at, size=84), t(9, "'hijhtar"))])
chain('G30', [(lambda at: under('base 60', at, size=92), t(10, 'sexagesimal'))])
chain('G31', [(lambda at: BD.star(0.42, 0.12, 70, at, 1.2), t(10, 'ciel'))])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
