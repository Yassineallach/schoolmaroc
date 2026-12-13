"""Acte 3 : Chasseurs d'ours et pêcheurs de saumon. Narration clips 15-24. Paintings soak in, words
are written with the nib in cursive; paintings fill the frame's height. The act opens at rest on act
2's last painting (the kofun).

 15. « …dans le nord… épi-Jômon… »: up and right to the map of the north, Hokkaido and Sakhalin;
     « épi-Jômon » beside Hokkaido;
 16. « …les Okhotsk… par l'île de Sakhaline »: a push north; the ink route runs down Sakhalin to
     Hokkaido on « Sakhaline », « Okhotsk · Ve siècle » beside it;
 17. « …fusion des épi-Jômon et de ces peuples de la mer du Nord »: straight down to the sea hunter
     meeting the fisher; « Aïnous »;
 18-19. « …divisés en tribus… chasse et cueillette »: right, level, the hunter in the snow, a slow push;
 20. « Au printemps… ours bruns sortant d'hibernation… »: up to the bear leaving its den; « au printemps »;
 21-22. « …excellents chasseurs… poison d'aconit… ipakke-ni »: right, level, the hunter blowing the
     deer call, a pan to the stag answering; « aconit », « ipakke-ni »; then « pièges à arc »: down to the bow trap;
 23. « …la pêche au saumon… en automne »: right, level, the fisher and the leaping salmon; « en automne »;
 24. « …séché pour durer toute l'année »: right, level, the drying rack, a slow push.
"""
import json
import sys
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import soak as SK
import act1
import act2
from ta import chainer, fit
from soak import trickle as route
from soak import nib as write             # words written with a dip pen, in cursive (the user)

CLIPS = (15, 16, 17, 18, 19, 20, 21, 22, 23, 24)
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = act1.ZF

POS = {'M04': (16550, -650), 'G10': (16650, 650), 'G11': (18450, 650), 'G12': (18350, -650),
       'G13': (20150, -650), 'G14': (20250, 650), 'G15': (22050, 650), 'G16': (23850, 650)}
BD.LAYOUT.update(POS)

t = lambda c, w, n=1: cue(c, w, n)
E = BD.Entry
ENTRIES = [
    SK.soak(E('M04', 'le nord : Hokkaido et Sakhaline', t(15, 'Pendant') + 1.8, scale=1.0), dur=2.2),
    SK.soak(E('G10', 'le chasseur okhotsk et le pêcheur', t(17, 'Ces') + 1.0, scale=1.0), dur=2.4),
    SK.soak(E('G11', 'le chasseur dans la neige', t(18, 'Les') + 1.0, scale=1.0), dur=2.4),
    SK.soak(E('G12', "l'ours quitte sa tanière", t(20, 'Au') + 0.9, scale=1.0), dur=2.2),
    SK.soak(E('G13', 'l’appeau et la flèche empoisonnée', t(21, 'Les') + 1.0, scale=1.0), dur=2.2),
    SK.soak(E('G14', 'le piège à arc', t(22, 'pièges') + 0.3, scale=1.0), dur=2.0),
    SK.soak(E('G15', 'la pêche au saumon', t(23, 'L’aspect') + 1.0, scale=1.0), dur=2.2),
    SK.soak(E('G16', 'le saumon séché', t(24, 'Pêché') + 0.9, scale=1.0), dur=2.2),
]
END = cue.total + 1.2

G09 = act2.POS['G09']
KEYS = [
    # opens at rest on the kofun, where act 2 ended
    (0.0, G09[0] + 50, G09[1] - 40, ZF * 1.06),
    (0.6, G09[0] + 50, G09[1] - 40, ZF * 1.06, 'drift'),
    # 15. up and right to the map of the north
    (t(15, 'Pendant') + 2.3, 16550, -650, ZF, 'go'),
    # 16. a push north toward Sakhalin as the Okhotsk come down
    (t(17, 'Ces') - 0.1, 16600, -690, ZF * 1.04, 'drift'),
    # 17. straight down to the meeting on the shore
    (t(17, 'Ces') + 1.5, 16650, 650, ZF, 'go'),
    (t(18, 'Les') - 0.1, 16700, 620, ZF * 1.05, 'drift'),
    # 18-19. right, level, the hunter in the snow, a slow push to him
    (t(18, 'Les') + 1.5, 18450, 650, ZF, 'go'),
    (t(20, 'Au') - 0.1, 18380, 600, ZF * 1.08, 'drift'),
    # 20. up to the bear leaving its den
    (t(20, 'Au') + 1.4, 18350, -650, ZF, 'go'),
    (t(21, 'Les') - 0.1, 18330, -690, ZF * 1.06, 'drift'),
    # 21-22. right, level, the hunter blowing the deer call, a pan to the stag
    (t(21, 'Les') + 1.5, 20150, -650, ZF, 'go'),
    (t(22, 'pièges') - 0.6, 20280, -650, ZF * 1.05, 'drift'),
    # 22. « pièges à arc »: down to the bow trap
    (t(22, 'pièges') + 0.9, 20250, 650, ZF, 'go'),
    (t(23, 'L’aspect') - 0.1, 20300, 640, ZF * 1.05, 'drift'),
    # 23. right, level, the fisher and the leaping salmon
    (t(23, 'L’aspect') + 1.5, 22050, 650, ZF, 'go'),
    (t(24, 'Pêché') - 0.1, 22150, 620, ZF * 1.06, 'drift'),
    # 24. right, level, the drying rack, a slow push
    (t(24, 'Pêché') + 1.4, 23850, 650, ZF, 'go'),
    (END, 23880, 630, ZF * 1.06, 'drift'),
]
KEYS = fit(KEYS)                          # each painting stays in the frame while the camera rests on it
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES, end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)

M4 = json.load(open(asset('M04.json')))
chain('M04', [(lambda at: write('épi-Jômon', 64, 0.585, 0.76, at, frac='box', anchor='l'), t(15, 'Epi')),
              (lambda at: write('Okhotsk · Ve siècle', 60, 0.575, 0.27, at, frac='box', anchor='l'), t(16, 'Okhotsk')),
              (lambda at: route([(M4['SakhalinN'][0], M4['SakhalinN'][1] + 0.02), (M4['Sakhalin'][0], M4['Sakhalin'][1]),
                                 (M4['SakhalinS'][0] + 0.005, M4['SakhalinS'][1]), (M4['Hokkaido'][0] - 0.01, M4['Hokkaido'][1] - 0.07)],
                                at, dur=1.4, arrow=True), t(16, 'Sakhaline') - 0.6)])
chain('G10', [(lambda at: write('Aïnous', 92, 0.50, 0.12, at, frac='box'), t(17, 'Aïnous'))])
chain('G12', [(lambda at: write('au printemps', 72, 0.22, 0.10, at, frac='box'), t(20, 'printemps'))])
chain('G13', [(lambda at: write('aconit', 70, 0.80, 0.90, at, frac='box'), t(22, 'poison')),
              (lambda at: write('ipakke-ni', 70, 0.76, 0.12, at, frac='box'), t(22, 'ipak'))])
chain('G15', [(lambda at: write('en automne', 72, 0.74, 0.10, at, frac='box'), t(23, 'automne'))])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
