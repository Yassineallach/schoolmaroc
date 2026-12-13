"""Acte 6 : Les Emishi, fantômes des samouraïs. Narration clips 46-58. Paintings soak in, words are
written with the nib in cursive. Camera keys as in the Anunnaki act 1 (the user): two rows, the
camera moving right through the act, up or down only on a word that gives it a reason; each sentence
an eased travel on its first word, then one slow pan or push; no pull-back. Opens at rest on act 5's
last painting (the inau scolded by the boat).

 46-47. « …ses relations avec les Japonais… le nord de Honshu… les Emishi »: up to the map, a push
     to Tōhoku; « huitième siècle », « Emishi »;
 48. « …très velue… apparentés aux Aïnous »: down to the Emishi horse archer, a pan to his face;
 49. « …construire des forts »: up to the stockade on its hill; « 709 »;
 50. « …razzier… guerre ouverte en 773 »: right, level, the riders past the burning fort; « 773 »;
 51. « …au moins dix armées »: straight down to the column of heavy infantry; « au moins 10 armées »;
 52. « …maîtres de l'archerie à cheval »: straight back up to the riders, a push to the leader;
 53-54. « tribus désunies… 794… jusqu'en 811 »: down and right to the chief laying down his bow; « 794 », « 811 »;
 55-56. « …ont fui vers le nord, à Hokkaido »: up and right to the north (Tōhoku, Hokkaido), the ink trickles north;
 57-58. « …proto-samouraïs… le fantôme des Emishi »: down and right to the early samurai archer.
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
from ta import chainer
from soak import nib as write             # words written with a dip pen, in cursive (the user)
from soak import trickle as route         # routes on maps: an ink trickle (the user)

CLIPS = tuple(range(46, 59))
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = act1.ZF

POS = {'M08': (41950, -600), 'G31': (43750, 700), 'G32': (45550, -600), 'G33': (47350, -600),
       'G34': (47350, 700), 'G35': (49150, 700), 'M09': (50950, -600), 'G36': (52750, 700)}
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
    # opens at rest where act 5 ended
    (0.0, L5[1], L5[2], L5[3]),
    (0.6, L5[1], L5[2], L5[3], 'drift'),
    # 46. up and right to the map; 47. a push to the north of Honshu
    (t(46, 'L’histoire') + 2.3, 41950, -600, ZF, 'go'),
    (t(47, 'Il') - 0.1, 41960, -610, ZF * 1.02, 'drift'),
    (t(48, 'Avec') - 0.2, 42050, -650, ZF * 1.09, 'drift'),
    # 48. down and right to the horse archer, a pan to his face
    (t(48, 'Avec') + 1.5, 43700, 680, ZF, 'go'),
    (t(49, 'Les') - 0.2, 43800, 650, ZF * 1.05, 'drift'),
    # 49. « construire des forts »: up and right to the stockade on its hill, a pan to the gate tower
    (t(49, 'Les') + 1.5, 45450, -640, ZF, 'go'),
    (t(50, 'En') - 0.2, 45720, -630, ZF * 1.04, 'drift'),
    # 50. right, level, the riders and the burning fort, a pan toward the fire
    (t(50, 'En') + 1.4, 47280, -630, ZF, 'go'),
    (t(51, 'Pendant') - 0.2, 47520, -620, ZF * 1.04, 'drift'),
    # 51. « dix armées »: straight down to the column, a pan along it to the officer
    (t(51, 'Pendant') + 1.4, 47300, 670, ZF, 'go'),
    (t(52, 'Les') - 0.2, 47560, 670, ZF * 1.04, 'drift'),
    # 52. « maîtres de l'archerie à cheval »: straight back up to the riders, a push to the leader
    (t(52, 'Les') + 1.3, 47250, -600, ZF, 'go'),
    (t(53, 'Malgré') - 0.2, 47130, -580, ZF * 1.07, 'drift'),
    # 53-54. down and right to the surrender, a push to the bow on the ground
    (t(53, 'Malgré') + 1.5, 49120, 670, ZF, 'go'),
    (t(54, 'Les') - 0.1, 49120, 670, ZF * 1.03, 'drift'),
    (t(55, 'Dans') - 0.2, 49060, 720, ZF * 1.06, 'drift'),
    # 55-56. « ont fui vers le nord »: up and right to Tōhoku and Hokkaido, a push north
    (t(55, 'Dans') + 1.5, 50950, -580, ZF, 'go'),
    (t(56, 'D') - 0.1, 50960, -620, ZF * 1.04, 'drift'),
    (t(57, 'L’adoption') - 0.2, 50970, -650, ZF * 1.07, 'drift'),
    # 57-58. down and right to the early samurai, a pan along his bow
    (t(57, 'L’adoption') + 1.5, 52700, 690, ZF, 'go'),
    (t(58, 'D') - 0.1, 52800, 670, ZF * 1.04, 'drift'),
    (END, 52850, 660, ZF * 1.07, 'drift'),
]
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
chain('G36', [(lambda at: write('le fantôme des Emishi', 58, 0.80, 0.07, at, frac='box'), t(58, 'fantôme'))])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
