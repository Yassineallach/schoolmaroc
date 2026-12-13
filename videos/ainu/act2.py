"""Acte 2 : Des Jômon aux Yamato. Narration clips 6-14. No pen: paintings and words soak in (soak.py);
paintings fill the frame's height. The act opens at rest on act 1's last painting (the warriors).

  6. « Les origines… légendes… cent mille ans… »: down and right to the elder telling the legend by the
     fire, a push to him; « « depuis 100 000 ans » » on « ans »;
  7. « La réalité est un peu plus complexe. »: the push goes on;
  8. « Les premiers humains… il y a 40 000 ans… ponts de terre »: up to the Ice Age map, a push north
     to the bridges joining the islands to the continent;
  9. « …les Jômon… chasse et cueillette… pierre »: straight down to the hunters, a pan to the gatherer;
 10. « Dès 5000 av. J.-C… poteries »: right, level, to the flame pot, held still;
 11. « Vers 1000 av. J.-C… péninsule coréenne… Yangzi »: up to the map of the arrivals, the two routes
     drawn on their names;
 12. « C'était les Yayoi… riziculture… bronze »: down and right to the paddies, a pan to the bronze bell;
 13. « …petits royaumes rizicoles… »: right, level, to the moated village;
 14. « Vers 300… le clan Yamato… l'Empire »: right, level, to the kofun.
"""
import json
import sys
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import soak as SK
import act1
from ta import chainer, fit
from soak import trickle as route
from soak import nib as write             # words written with a dip pen (the user)

CLIPS = (6, 7, 8, 9, 10, 11, 12, 13, 14)
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = act1.ZF

POS = {'G04': (5600, 600), 'M02': (7450, -650), 'G05': (7550, 650), 'G06': (9350, 650),
       'M03': (9250, -650), 'G07': (11150, 600), 'G08': (12950, 600), 'G09': (14750, 600)}
BD.LAYOUT.update(POS)

t = lambda c, w, n=1: cue(c, w, n)
E = BD.Entry
ENTRIES = [
    SK.soak(E('G04', 'la légende au coin du feu', t(6, 'origines') + 1.2, scale=1.0), dur=2.6),
    SK.soak(E('M02', 'l’archipel glaciaire', t(8, 'Les') + 1.0, scale=1.0), dur=2.2),
    SK.soak(E('G05', 'chasseurs-cueilleurs Jômon', t(9, 'Ils') + 1.0, scale=1.0), dur=2.2),
    SK.soak(E('G06', 'poterie Jômon', t(10, 'Dès') + 0.9, scale=1.0), dur=2.0),
    SK.soak(E('M03', 'les migrations Yayoi', t(11, 'Vers') + 0.9, scale=1.0), dur=2.0),
    SK.soak(E('G07', 'rizières Yayoi', t(12, 'C') + 1.0, scale=1.0), dur=2.2),
    SK.soak(E('G08', 'village Yayoi', t(13, 'Au') + 1.0, scale=1.0), dur=2.2),
    SK.soak(E('G09', 'kofun du Yamato', t(14, 'Vers') + 1.0, scale=1.0), dur=2.4),
]
END = cue.total + 1.2

G03 = act1.POS['G03']
KEYS = [
    # opens at rest on the warriors, where act 1 ended
    (0.0, G03[0] + 50, G03[1] - 20, ZF * 1.06),
    (0.6, G03[0] + 50, G03[1] - 20, ZF * 1.06, 'drift'),
    # 6. down and right to the legend by the fire; then a push to the elder telling it
    (t(6, 'origines') + 1.7, 5600, 490, ZF, 'go'),           # a little high: the legend's words above the painting
    (t(7, 'La'), 5610, 480, ZF * 1.02, 'drift'),
    # 7. the push goes on through « La réalité est un peu plus complexe »
    (t(8, 'Les') - 0.1, 5740, 560, ZF * 1.14, 'drift'),
    # 8. up to the Ice Age map, a push north to the land bridges
    (t(8, 'Les') + 1.5, 7450, -650, ZF, 'go'),
    (t(9, 'Ils') - 0.1, 7560, -760, ZF * 1.08, 'drift'),
    # 9. straight down to the hunters, a pan to the gatherer
    (t(9, 'Ils') + 1.5, 7470, 650, ZF, 'go'),
    (t(10, 'Dès') - 0.1, 7700, 650, ZF * 1.04, 'drift'),
    # 10. right, level, the flame pot, held still
    (t(10, 'Dès') + 1.4, 9350, 650, ZF, 'go'),
    (t(11, 'Vers') - 0.1, 9350, 650, ZF, 'drift'),
    # 11. up to the map of the arrivals, a push toward Kyushu as the routes arrive
    (t(11, 'Vers') + 1.4, 9250, -650, ZF, 'go'),
    (t(12, 'C') - 0.1, 9200, -610, ZF * 1.06, 'drift'),
    # 12. down and right to the paddies, a pan to the bronze bell
    (t(12, 'C') + 1.5, 11100, 600, ZF, 'go'),
    (t(13, 'Au') - 0.1, 11330, 600, ZF * 1.05, 'drift'),
    # 13. right, level, the moated village, a slow push to its gate
    (t(13, 'Au') + 1.5, 12950, 600, ZF, 'go'),
    (t(14, 'Vers') - 0.1, 13000, 640, ZF * 1.07, 'drift'),
    # 14. right, level, the kofun, a slow push
    (t(14, 'Vers') + 1.5, 14750, 600, ZF, 'go'),
    (END, 14800, 560, ZF * 1.06, 'drift'),
]
KEYS = fit(KEYS)                          # each painting stays in the frame while the camera rests on it
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES, end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)

M2 = json.load(open(asset('M02.json')))
M3 = json.load(open(asset('M03.json')))
chain('G04', [(lambda at: write('« depuis 100 000 ans »', 62, 0.50, -0.07, at, frac='box'), t(6, 'ans'))])
chain('M02', [(lambda at: write('il y a ~40 000 ans', 62, 0.83, 0.14, at, frac='box'), t(8, 'ans'))])
chain('G05', [(lambda at: write('Jômon', 84, 0.26, 0.085, at, frac='box'), t(9, 'Jômon'))])
chain('G06', [(lambda at: write('5000 av. J.-C.', 70, 0.17, 0.86, at, frac='box'), t(10, 'Christ'))])
chain('M03', [(lambda at: write('vers 1000 av. J.-C.', 64, 0.76, 0.86, at, frac='box'), t(11, 'Christ')),
              (lambda at: route([(M3['Korea'][0] - 0.01, M3['Korea'][1] + 0.02), (M3['Busan'][0] + 0.01, M3['Busan'][1] + 0.05),
                                 (M3['Fukuoka'][0], M3['Fukuoka'][1])], at, dur=1.0, arrow=True), t(11, 'coréenne')),
              (lambda at: write('Corée', 56, 0.49, 0.24, at, frac='box'), t(11, 'coréenne') + 1.0),
              (lambda at: route([(M3['Yangzi'][0] + 0.01, M3['Yangzi'][1]), (0.36, 0.66), (M3['Nagasaki'][0] - 0.005, M3['Nagasaki'][1] + 0.01)],
                                at, dur=1.0, arrow=True), t(11, 'Yangzi')),
              (lambda at: write('Yangzi', 56, 0.31, 0.73, at, frac='box'), t(11, 'Jiang'))])
chain('G07', [(lambda at: write('Yayoi', 84, 0.18, 0.13, at, frac='box'), t(12, 'Yayoi'))])
chain('G09', [(lambda at: write('Yamato · vers 300', 66, 0.74, 0.09, at, frac='box'), t(14, 'Yamato'))])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
