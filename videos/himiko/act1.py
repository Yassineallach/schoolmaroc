"""Acte 1 : L'Enfant du Soleil. Narration clips 1-5.

One continuous shot on the big board (board.py): a timeline, one row per act, every travel to the
right. One drawing per view, drawn by one pen as the camera lands. The hook (G01) carries no word.
The motif, the sun in the accent ink, appears for the first time on « Fille du Soleil » (G04), and
only there in this act. G05 (villagers bowing) was left out: its sentence is too quick for a view.
Words written by the pen: Yamatai ?, 30 royaumes, Himiko, Fille du Soleil, Amaterasu.
"""
import math
import sys
from vox import *  # noqa: F401,F403
import style as st
import annotate as A
import board as BD

CLIPS = (1, 2, 3, 4, 5)
cue = make_cue(CLIPS)
LAND = 1.2                     # the camera sets off on the sentence's first word and lands just after it


def arrive(clip, phrase, n=1):
    return cue(clip, phrase, n) + LAND


E = BD.Entry
ENTRIES = [
    E('G01', 'Himiko, le miroir', 0.0, max_dur=4.6, scale=1.35),                   # hook: « Après des années de conflits… Yamatai… »
    E('M01', 'carte du Japon', arrive(2, 'Ou'), max_dur=1.5),           # « Où se trouvait Yamatai ? »
    E('G02', 'villages yayoi sur la côte', arrive(3, 'A')),             # « trente royaumes yayoi… contacts avec la Chine »
    E('G03', 'les chefs reconnaissent la reine', arrive(3, 'Tous')),   # « Tous se sont réunis… »
    E('G04', 'Fille du Soleil', arrive(4, 'En'), max_dur=3.6, scale=1.3),          # « Enfant du Soleil, Fille du Soleil… »
    E('G06', 'Amaterasu', arrive(4, 'Rappelez'), max_dur=2.0, scale=1.3),                       # « Amaterasu, la déesse du Soleil… »
    E('G07', 'les empereurs', cue(4, 'Tous') + 1.0, scale=1.25),                       # « Tous les empereurs du Japon… »
    E('G08', 'la confédération', arrive(5, 'Yamatai')),                 # « une confédération de trente royaumes… »
    E('G09', 'royaumes rivaux', arrive(5, 'Des')),                      # « Des conflits entre Yamatai et d'autres royaumes »
]
MARKS = []
END = cue.total + 1.2          # silence before the next act
BOARD = BD.Board(ENTRIES, end=END, marks=MARKS)
G = {e.code: e for e in ENTRIES}
G['G03'].still = True          # locked off: the pen is the only movement
DONE = {c: e.start + e.dur + 0.15 for c, e in G.items()}   # one pen at a time: marks after their drawing


def ring(cx, cy, rx, ry, at, dur=1.2):
    """A dashed pen ring around part of a drawing (fractions of its box): the confederation."""
    def fn(c, lt, e):
        bx, by, bw, bh = e.d.box
        pts = [(bx + (cx + rx * math.cos(a)) * bw, by + (cy + ry * math.sin(a)) * bh)
               for a in [2 * math.pi * k / 72 - 2.2 for k in range(73)]]
        A.connect(c, pts, lt, at - e.start, dur=dur, dashed=True, dots=False, width=7, sound=False,
                  colour=INK, arrowhead=False)
    fn.sound = (at, dur, lambda: ((0.0, 1.0),))
    return fn


def chain(code, items):
    """One pen at a time: each mark starts when the previous one is finished, never before it is said."""
    t = DONE[code]
    for make, said in items:
        at = max(t, said)
        fn = make(at)
        G[code].extras.append(fn)
        t = at + fn.sound[1] + 0.15


chain('M01', [(lambda at: BD.write('Yamatai ?', 84, 0.5, 1.10, at, frac='ink'), cue(2, 'Yamatai'))])
chain('G02', [(lambda at: BD.write('30 royaumes', 80, 0.80, -0.10, at, frac='ink'), cue(3, 'trente'))])
chain('G03', [(lambda at: BD.write('Himiko', 84, 0.5, -0.12, at, frac='ink'), cue(3, 'Himiko'))])
chain('G04', [(lambda at: BD.sun(0.76, 0.30, 105, at, 1.5), cue(4, 'Fille')),
              (lambda at: BD.write('Fille du Soleil', 80, 0.80, 0.64, at, frac='box'), cue(4, 'Fille'))])
chain('G06', [(lambda at: BD.write('Amaterasu', 80, 1.06, 0.38, at, frac='ink', anchor='l'), cue(4, 'deesse'))])
chain('G08', [(lambda at: ring(0.50, 0.52, 0.25, 0.33, at), cue(5, 'confederation'))])

# every word and mark is finished before the camera leaves its drawing
for i, e in enumerate(ENTRIES[:-1]):
    leave = ENTRIES[i + 1].arrive - ENTRIES[i + 1].pan
    last = max([e.start + e.dur] + [f.sound[0] + f.sound[1] for f in e.extras])
    if last > leave:
        print(f'[act1] {e.code}: pen until {last:.2f}, camera leaves at {leave:.2f}', file=sys.stderr)

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
