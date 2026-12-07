"""Acte 5 : Les sept qui décrètent les destinées. Narration clips 9-10. Directed camera, the Himiko
spread, as in act 1: two rows, travelling right, up and down on the beats.

  1. « An, dieu du ciel »: down from the seven names to An's crown on its throne; the star above it;
  2. « Ki… la Terre… Enlil… avait séparé le ciel et la terre »: up to Enlil lifting the sky;
  3. « Enki… protecteur d'Eridu »: down to Enki enthroned, a pan toward the temple of Eridu;
  4. « les Hourrites et les Hittites »: up to the map, the route north;
  5. « Nanna… la Lune. Son fils Utu… le Soleil »: down, a tilt from the crescent to the sunrise;
  6. « Inanna… Vénus… Ishtar »: up to Inanna; the star (Venus) pressed beside her;
  7. « Le culte… partagé par de nombreux peuples »: a pan on to the right, past Inanna, while the pen
     writes « un culte partagé » and « nouveaux récits, nouvelles divinités » on the board;
  8. « astronomie… système sexagésimal »: down to the tablet YBC 7289, « base 60 »;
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

POS = {'G25': (40650, 1350), 'G26': (42350, 250), 'G27': (44150, 1400), 'M02': (45950, 250),
       'G28': (47750, 1400), 'G29': (49450, 300), 'G30': (51350, 1400), 'G31': (53150, 300)}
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
    E('G30', 'la tablette YBC 7289', t(10, 'developpe') + 0.2, scale=0.85, max_dur=1.8),
    E('G31', 'l’astronome', t(10, 'Elles') + 0.3, scale=1.05, max_dur=3.6),
]
END = cue.total + 1.5

KEYS = [
    # the act opens at rest on act 4's seven names
    (0.0, 38950, 150, 0.90),
    # 1. down to An's crown, a slow push
    (1.6, 40650, 1300, 0.95, 'go'),
    (t(9, 'deesse') - 0.3, 40650, 1260, 1.00, 'drift'),
    # 2. up to Enlil lifting the sky, a pan as Ki and the chief are written
    (t(9, 'deesse') + 1.2, 42250, 260, 0.90, 'go'),
    (t(9, 'Anki') - 0.2, 42450, 250, 0.94, 'drift'),
    # 3. down to Enki, a pan toward the temple of Eridu
    (t(9, 'Anki') + 1.3, 44000, 1400, 0.90, 'go'),
    (t(9, 'Son culte') - 0.2, 44250, 1380, 0.94, 'drift'),
    # 4. up to the map, the route north
    (t(9, 'Son culte') + 1.2, 45950, 260, 0.92, 'go'),
    (t(9, 'Nanna') - 0.2, 45850, 220, 0.96, 'drift'),
    # 5. down to Utu's sunrise, a tilt up toward Nanna's crescent
    (t(9, 'Nanna') + 1.3, 47750, 1450, 0.92, 'go'),
    (t(9, 'Inanna') - 0.2, 47750, 1330, 0.95, 'drift'),
    # 6. up to Inanna, the push toward Venus
    (t(9, 'Inanna') + 1.3, 49450, 300, 0.92, 'go'),
    (C10 - 0.2, 49600, 250, 0.97, 'drift'),
    # 7. on to the right, past Inanna, to the words written on the board (no pull-back: the user)
    (C10 + 1.6, 50350, 750, 0.92, 'go'),
    (t(10, 'Les Mesopotamiens') - 0.3, 50450, 780, 0.96, 'drift'),
    # 8. down to the tablet
    (t(10, 'Les Mesopotamiens') + 1.6, 51350, 1400, 0.92, 'go'),
    (t(10, 'Elles') - 0.2, 51350, 1400, 0.97, 'drift'),
    # 9. up to the astronomer, held to the end
    (t(10, 'Elles') + 1.4, 53150, 330, 0.90, 'go'),
    (END, 53150, 290, 0.95, 'drift'),
]
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES + act3.ENTRIES + act4.ENTRIES, end=END,
                 cam=BD.Camera(KEYS), marks=[
                     BD.Note('un culte partagé', 84, (50650, 660), t(10, 'partage')),
                     BD.Note('de nombreux peuples mésopotamiens', 64, (50650, 790), t(10, 'nombreux')),
                     BD.Note('« nouveaux récits, nouvelles divinités »', 64, (50650, 920), t(10, 'nouveaux'))],
                 before_marks=act4.MARKS)
G, chain = chainer(ENTRIES)
for _e in ENTRIES:                 # felt-tip marker colouring: the user's own colours
    MK.colour(_e)

chain('G25', [(lambda at: under('An', at, size=96), t(9, 'An') + 0.3),
              (lambda at: BD.star(0.50, 0.10, 64, at, 1.0), t(9, 'ciel')),
              (lambda at: under('dieu du ciel', at, line=1.6, size=66), t(9, 'ciel') + 0.3)])
chain('G26', [(lambda at: under('Ki, la Terre', at, size=72), t(9, 'Terre')),
              (lambda at: over('Enlil', at, size=88), t(9, 'Enlil')),
              (lambda at: side('chef du panthéon', at, size=66, y=0.50), t(9, 'chef'))])
chain('G27', [(lambda at: over('Enki', at, size=88), t(9, 'Anki') + 0.4),
              (lambda at: write('Eridu', 70, 0.84, 0.12, at, frac='box'), t(9, "d'Eridu"))])
_P = __import__('json').load(open('assets/M02.json'))['pins']
chain('M02', [(lambda at: write('Hourrites', 64, _P[1][0] + 0.09, _P[1][1] + 0.03, at, frac='box', anchor='l'), t(9, 'Hourrites')),
              (lambda at: write('Hittites', 64, _P[2][0], _P[2][1] - 0.07, at, frac='box'), t(9, 'Hittites')),
              (lambda at: write('Eridu', 58, _P[0][0] - 0.03, _P[0][1] + 0.05, at, frac='box', anchor='r'), t(9, 'Hittites') + 0.3)])
chain('G28', [(lambda at: write('Nanna', 72, 0.68, 0.08, at, frac='box', anchor='l'), t(9, 'Lune')),
              (lambda at: under('Utu, le Soleil', at, size=76), t(9, 'Soleil'))])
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
