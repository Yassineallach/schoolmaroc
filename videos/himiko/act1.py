"""Acte 1 : L'Enfant du Soleil. Narration clips 1-5. Directed camera (section 19, « A directed camera »).

The pen still draws every picture and writes every word; the camera is choreographed, one eased move
per sentence, across one spread composed by hand:
  1. « conflits… Yamatai a fini par l'emporter »: tight on Himiko's face, one slow pull back that
     reveals the lowered spears (the hook carries no word);
  2. « Où se trouvait Yamatai ? »: to the map of Japan, a slow push while « Yamatai ? » is written;
  3. « trente royaumes… contacts avec la Chine »: down onto the coast, a pan toward the boat at sea;
  4. « ont reconnu la reine Himiko »: to the chiefs kneeling before her, a push while her name is written;
  5. « Fille du Soleil »: to Himiko, arms raised; the sun (the motif, in the accent ink) is drawn beside her;
  6. « la vénération »: down from her to the people bowing below;
  7. « Amaterasu »: to the goddess leaving her cave;
  8. « Tous les empereurs… »: a pan along the line of emperors;
  9. « une confédération de trente royaumes… »: down to the villages joined together;
 10. « Des conflits… une poignée d'États »: to the warriors facing each other across the river.
No pen marks besides the motif; words carry the information (the user's notes on La traite atlantique).
"""
import sys
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import marker as MK
from ta import chainer, write, side, over, big, under

CLIPS = (1, 2, 3, 4, 5)
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700          # room around the larger drawings for their words

POS = {'G01': (0, 0), 'M01': (1950, -300), 'G02': (1350, 1150), 'G03': (3250, 1050),
       'G04': (4600, -20), 'G05': (4720, 930), 'G06': (6250, 180), 'G07': (7750, 420),
       'G08': (7450, 1700), 'G09': (9250, 1600)}
BD.LAYOUT.update(POS)

t = lambda c, w, n=1: cue(c, w, n)
E = BD.Entry
ENTRIES = [
    E('G01', 'Himiko, le miroir', 0.4, scale=1.35, max_dur=4.6),                   # the hook
    E('M01', 'carte du Japon', t(2, 'Ou') + 0.9, scale=1.0, max_dur=1.6),
    E('G02', 'villages yayoi sur la côte', t(3, 'A') + 1.0, scale=1.0, max_dur=2.6),
    E('G03', 'les chefs reconnaissent la reine', t(3, 'Tous') + 1.0, scale=0.95, max_dur=2.4),
    E('G04', 'Fille du Soleil', t(4, 'En') + 1.0, scale=1.3, max_dur=3.0),
    E('G05', 'la vénération', t(4, 'Voila') + 1.0, scale=0.7, max_dur=1.1),
    E('G06', 'Amaterasu', t(4, 'Rappelez') + 1.0, scale=1.2, max_dur=2.0),
    E('G07', 'les empereurs', t(4, 'Tous') + 0.8, scale=1.1, max_dur=1.5),
    E('G08', 'la confédération', t(5, 'Yamatai') + 1.9, scale=1.0, max_dur=2.4),
    E('G09', 'royaumes rivaux', t(5, 'Des') + 1.0, scale=1.0, max_dur=2.8),
]
END = cue.total + 1.2              # silence before the next act

KEYS = [
    # 1. the hook: tight on her face, one slow pull back that reveals the spears
    (0.0, 0, -260, 1.22),
    (t(2, 'Ou') - 0.1, 0, -30, 0.90, 'drift'),
    # 2. to the map, then a slow push while « Yamatai ? » is written
    (t(2, 'Ou') + 1.5, 1950, -260, 0.92, 'go'),
    (t(3, 'A') - 0.2, 1950, -240, 1.00, 'drift'),
    # 3. down onto the coast, then a pan toward the boat (« contacts avec la Chine »)
    (t(3, 'A') + 1.6, 1250, 1120, 0.95, 'go'),
    (t(3, 'Tous') - 0.2, 1650, 1080, 0.99, 'drift'),
    # 4. to the chiefs and the queen, a push while her name is written
    (t(3, 'Tous') + 1.6, 3250, 1000, 0.95, 'go'),
    (t(4, 'En') - 0.2, 3250, 980, 1.03, 'drift'),
    # 5. to Himiko, arms raised, with room on her right for the sun
    (t(4, 'En') + 1.6, 4720, -40, 0.92, 'go'),
    (t(4, 'Voila') - 0.2, 4720, -40, 0.98, 'drift'),
    # 6. down from her to the people bowing (« la vénération »)
    (t(4, 'Voila') + 1.2, 4720, 560, 0.86, 'go'),
    (t(4, 'Rappelez') - 0.2, 4720, 600, 0.89, 'drift'),
    # 7. to Amaterasu leaving her cave
    (t(4, 'Rappelez') + 1.6, 6330, 160, 0.92, 'go'),
    (t(4, 'Tous') - 0.2, 6330, 160, 0.98, 'drift'),
    # 8. a pan along the line of emperors, toward the farthest
    (t(4, 'Tous') + 1.3, 7450, 640, 0.93, 'go'),
    (t(5, 'Yamatai') + 0.9, 7950, 620, 0.96, 'drift'),
    # 9. down to the villages joined together
    (t(5, 'Yamatai') + 2.4, 7450, 1840, 0.92, 'go'),
    (t(5, 'Des') - 0.2, 7450, 1840, 0.98, 'drift'),
    # 10. to the warriors facing each other across the river, a slow push to the end of the act
    (t(5, 'Des') + 1.6, 9250, 1760, 0.92, 'go'),
    (END, 9250, 1760, 0.99, 'drift'),
]
BOARD = BD.Board(ENTRIES, end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)
for _e in ENTRIES:                 # felt-tip marker colouring (VOX_MARKER=0 for ink only)
    MK.colour(_e)

chain('M01', [(lambda at: under('Yamatai ?', at, size=84), t(2, 'Yamatai'))])
chain('G02', [(lambda at: over('30 royaumes', at, size=80), t(3, 'trente'))])
chain('G03', [(lambda at: over('Himiko', at, size=96), t(3, 'Himiko'))])
chain('G04', [(lambda at: BD.sun(0.76, 0.30, 105, at, 1.5), t(4, 'Fille')),
              (lambda at: write('Fille du Soleil', 80, 0.80, 0.64, at, frac='box'), t(4, 'Fille'))])
chain('G06', [(lambda at: side('Amaterasu', at, size=80, y=0.40), t(4, 'deesse'))])
chain('G07', [(lambda at: under('descendants d’Amaterasu', at, size=68, dur=1.3), t(4, 'descendre'))])
chain('G08', [(lambda at: under('une confédération', at, size=76), t(5, 'confederation'))])
chain('G09', [(lambda at: under('une poignée d’États puissants', at, size=68), t(5, 'poignee'))])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
