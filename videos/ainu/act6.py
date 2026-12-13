"""Acte 6 : Les Emishi, fantômes des samouraïs. Narration clips 46-58. Paintings soak in, words are
written with the nib in cursive. The camera follows acts 3 and 4: a meander on two rows, each
painting straight above or below its neighbour, level steps between them, always moving right; each
sentence an eased travel on its first word, then one slow push or pan; no pull-back. Opens at rest
on act 5's last painting.

 46-47. « …relations avec les Japonais… le nord de Honshu… les Emishi »: up to the map, a push to
     Tōhoku; « huitième siècle », « Emishi »;
 48. « …très velue… apparentés aux Aïnous »: straight down to the Emishi horse archer;
 49. « …construire des forts »: right, level, the stockade on its hill; « 709 »;
 50. « …razzier… guerre ouverte en 773 »: straight up to the riders past the burning fort; « 773 »;
 51-52. « …au moins dix armées… infanterie lourde »: right, level, the column, one slow pan; « au moins 10 armées »;
 53-54. « tribus désunies… 794… jusqu'en 811 »: straight down to the chief laying down his bow; « 794 », « 811 »;
 55-56. « …ont fui vers le nord, à Hokkaido »: right, level, Tōhoku and Hokkaido, the ink trickles north;
 57-58. « …proto-samouraïs… le fantôme des Emishi »: straight up to the early samurai archer.
"""
import sys
import json
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import soak as SK
import act1
import act2
import act3
import act4
import act5
from ta import chainer, fit
from soak import nib as write             # words written with a dip pen, in cursive (the user)
from soak import trickle as route         # routes on maps: an ink trickle (the user)

CLIPS = tuple(range(46, 59))
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = act1.ZF

POS = {'M08': (41950, -600), 'G31': (42050, 700), 'G32': (43850, 700), 'G33': (43750, -600),
       'G34': (45550, -600), 'G35': (45650, 700), 'M09': (47450, 700), 'G36': (47350, -600)}
BD.LAYOUT.update(POS)

t = lambda c, w, n=1: cue(c, w, n)
E = BD.Entry
ENTRIES = [
    SK.soak(E('M08', 'le nord de Honshu', t(46, 'L’histoire') + 1.8, scale=1.0), dur=2.4),
    SK.soak(E('G31', "l'archer emishi", t(48, 'Avec') + 1.0, scale=1.0), dur=2.2),
    SK.soak(E('G32', 'les forts', t(49, 'Les') + 1.0, scale=1.0), dur=2.2),
    SK.soak(E('G33', 'le raid', t(50, 'En') + 1.0, scale=1.0), dur=2.2),
    SK.soak(E('G34', "l'armée impériale", t(51, 'Pendant') + 1.0, scale=1.0), dur=2.2),
    SK.soak(E('G35', 'la reddition', t(53, 'Malgré') + 1.0, scale=1.0), dur=2.4),
    SK.soak(E('M09', 'la fuite vers Hokkaido', t(55, 'Dans') + 1.0, scale=1.0), dur=2.2),
    SK.soak(E('G36', 'le premier samouraï', t(57, 'L’adoption') + 1.0, scale=1.0), dur=2.4),
]
END = cue.total + 1.2

L5 = act5.KEYS[-1]
KEYS = [
    # The meander of acts 3 and 4: a painting straight above or below its neighbour, level steps
    # between the rows (down, right, up, right…); each sentence an eased travel then one slow push or pan.
    (0.0, L5[1], L5[2], L5[3]),
    (0.6, L5[1], L5[2], L5[3], 'drift'),
    # 46. up and right to the map; 47. a push to the north of Honshu
    (t(46, 'L’histoire') + 2.3, 41950, -600, ZF, 'go'),
    (t(47, 'Il') - 0.1, 41960, -610, ZF * 1.02, 'drift'),
    (t(48, 'Avec') - 0.2, 42050, -650, ZF * 1.09, 'drift'),
    # 48. straight down to the horse archer, a pan to his face
    (t(48, 'Avec') + 1.5, 42000, 680, ZF, 'go'),
    (t(49, 'Les') - 0.2, 42100, 650, ZF * 1.05, 'drift'),
    # 49. right, level, the stockade on its hill, a pan to the gate tower
    (t(49, 'Les') + 1.5, 43780, 660, ZF, 'go'),
    (t(50, 'En') - 0.2, 43990, 670, ZF * 1.04, 'drift'),
    # 50. straight up to the riders and the burning fort, a pan toward the fire
    (t(50, 'En') + 1.4, 43690, -630, ZF, 'go'),
    (t(51, 'Pendant') - 0.2, 43900, -620, ZF * 1.04, 'drift'),
    # 51-52. right, level, the column of heavy infantry, one slow pan along it to the officer
    (t(51, 'Pendant') + 1.4, 45480, -630, ZF, 'go'),
    (t(52, 'Les') - 0.1, 45650, -630, ZF * 1.04, 'drift'),
    (t(53, 'Malgré') - 0.2, 45760, -640, ZF * 1.07, 'drift'),
    # 53-54. straight down to the surrender, a push to the bow on the ground
    (t(53, 'Malgré') + 1.5, 45620, 670, ZF, 'go'),
    (t(54, 'Les') - 0.1, 45620, 670, ZF * 1.03, 'drift'),
    (t(55, 'Dans') - 0.2, 45660, 720, ZF * 1.06, 'drift'),
    # 55-56. right, level, to Tōhoku and Hokkaido, a push north as the ink trickles
    (t(55, 'Dans') + 1.5, 47450, 700, ZF, 'go'),
    (t(56, 'D') - 0.1, 47460, 660, ZF * 1.04, 'drift'),
    (t(57, 'L’adoption') - 0.2, 47470, 630, ZF * 1.07, 'drift'),
    # 57-58. straight up to the early samurai, a pan along his bow
    (t(57, 'L’adoption') + 1.5, 47300, -610, ZF, 'go'),
    (t(58, 'D') - 0.1, 47400, -630, ZF * 1.04, 'drift'),
    (END, 47450, -640, ZF * 1.07, 'drift'),
]
KEYS = fit(KEYS)                          # each painting stays in the frame while the camera rests on it
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES + act3.ENTRIES + act4.ENTRIES + act5.ENTRIES,
                 end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)

M8 = json.load(open(asset('M08.json')))
M9 = json.load(open(asset('M09.json')))
chain('M08', [(lambda at: write('huitième siècle', 60, M8['Taga'][0] + 0.05, M8['Taga'][1] + 0.03, at, frac='box', anchor='l'), t(47, 'huitième')),
              (lambda at: write('Emishi', 80, M8['Tohoku'][0] + 0.05, M8['Tohoku'][1] - 0.02, at, frac='box', anchor='l'), t(47, 'emishi.'))])
chain('G32', [(lambda at: write('709', 96, 0.20, 0.12, at, frac='box'), t(49, 'sept'))])
chain('G33', [(lambda at: write('773', 96, 0.22, 0.14, at, frac='box'), t(50, 'sept'))])
chain('G34', [(lambda at: write('au moins 10 armées', 64, 0.56, 0.08, at, frac='box'), t(51, 'moins'))])
chain('G35', [(lambda at: write('794', 90, 0.17, 0.14, at, frac='box'), t(54, 'sept')),
              (lambda at: write('811', 90, 0.38, 0.14, at, frac='box'), t(54, 'jusqu’en'))])
chain('M09', [(lambda at: route([(M9['Tohoku'][0] - 0.01, M9['Tohoku'][1] + 0.06), (M9['Tsugaru'][0], M9['Tsugaru'][1]),
                                 (M9['Hakodate'][0] + 0.01, M9['Hakodate'][1]), (M9['Ishikari'][0], M9['Ishikari'][1] + 0.03)],
                                at, dur=1.6, arrow=True), t(55, 'Hokkaido,') - 0.4)])
chain('G36', [(lambda at: write('le fantôme des Emishi', 58, 0.80, 0.09, at, frac='box'), t(58, 'fantôme'))])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
