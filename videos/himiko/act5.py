"""Acte 5 : Le sceau et les miroirs. Narration clips 13-17. Directed camera, one move per sentence.

The act opens at rest on act 4's last view (the queen, older) and travels on:
  1. « la Chine des Han… trois États, dont celui des Wei… missions aux Wei »: the map of China, Korea
     and Japan; « Han » written, the pen splits China in three, « Wei », then the dashed sea route
     from Kyushu to the Wei capital;
  2. « en tant qu'État tributaire »: the envoys kneeling before the Wei official;
  3. « reine de Wa, amie des Wei »: the title written on the blank scroll;
  4. « un sceau en or et… des miroirs en bronze »: the seal and the chest; the sun in the mirror;
  5. « structurée en uji, c'est-à-dire en clans »: three clans, each before its village;
  6. « les relations religieuses entre ces clans »: two chiefs exchange a mirror;
  7. « pas de séparation de l'Église et de l'État »: one chief, sword and branch;
  8. « Les deux ne faisaient qu'un »: the sacred tree in the rice field;
  9. « chaque clan avait un kami »: the chief before the sacred rock, his clan behind him;
 10. « Fille du Soleil… une divinité solaire »: the priestess at the sea; the sun drawn rising;
 11. « ses clans vassaux la leur, par association »: the hall and its villages; the sun above, power
     flowing down to the hall, then to the villages;
 12. « du kami vers le chef… jusque dans les années 1950 »: the stairway of power; the sun in the mirror.
"""
import sys
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import act1
import act2
import act3
import act4
import marker as MK
from ta import chainer, write, side, over, big, under

CLIPS = (13, 14, 15, 16, 17)
cue = make_cue(CLIPS)

POS = {'M02': (50400, 1700), 'G32': (52500, 2750), 'G33': (54300, 1700), 'G34': (56200, 2700),
       'G35': (58400, 1700), 'G36': (60700, 2750), 'G37': (62450, 1650), 'G38': (64200, 2650),
       'G39': (66200, 1650), 'G40': (68200, 2600), 'G41': (70400, 1600), 'G42': (72600, 2600)}
BD.LAYOUT.update(POS)

t = lambda c, w, n=1: cue(c, w, n)
E = BD.Entry
ENTRIES = [
    E('M02', 'Chine, Corée, Japon', 1.6, scale=1.05, max_dur=2.2),
    E('G32', 'le tribut', t(13, 'tributaire') - 0.6, scale=1.05, max_dur=1.8),
    E('G33', 'le titre', t(14, 'lorsque') + 0.6, scale=1.05, max_dur=1.8),
    E('G34', 'le sceau et les miroirs', t(14, 'Elle') + 0.6, scale=1.0, max_dur=1.8),
    E('G35', 'les clans', t(15, 'yayoi') + 0.3, scale=1.3, max_dur=2.4),
    E('G36', 'deux chefs, un miroir', t(15, 'politique') + 0.8, scale=1.05, max_dur=2.0),
    E('G37', 'le chef, l’épée et la branche', t(15, 'temps') + 0.8, scale=1.0, max_dur=1.6),
    E('G38', 'l’arbre sacré', t(15, 'gens') + 0.8, scale=1.05, max_dur=2.2),
    E('G39', 'le kami du clan', t(16, 'Un') + 0.8, scale=1.05, max_dur=2.6),
    E('G40', 'vers le soleil levant', t(17, 'Fille') + 0.4, scale=1.15, max_dur=2.2),
    E('G41', 'le palais et ses villages', t(17, 'Si') + 0.8, scale=1.15, max_dur=2.4),
    E('G42', 'les marches du pouvoir', t(17, 'Cette') + 0.8, scale=1.15, max_dur=3.0),
]
END = cue.total + 1.8               # the date is written as the act ends: a little more hold


SHIFT = {'G39': (160, 0), 'G42': (0, 70)}   # room for the word beside / under the drawing


def _keys():
    k = [(0.0, 48000, 1680, 0.97), (0.3, 48000, 1680, 0.97, 'drift')]
    # 1. the map: arrive, then a slow push while the split, « Wei » and the route are drawn
    k += [(1.9, 50400, 1700, 0.86, 'go'), (t(13, 'tributaire') - 0.8, 50550, 1680, 0.94, 'drift')]
    stops = [  # (cue the travel starts on, x, y, zoom on landing, zoom at the end)
        ('G32', t(13, 'tributaire') - 0.6, 0.92, 0.98),
        ('G33', t(14, 'lorsque') + 0.6, 0.92, 0.99),
        ('G34', t(14, 'Elle') + 0.6, 0.95, 1.01),
        ('G35', t(15, 'yayoi') + 0.3, 0.82, 0.86),
        ('G36', t(15, 'politique') + 0.8, 0.92, 0.97),
        ('G37', t(15, 'temps') + 0.8, 0.92, 0.97),
        ('G38', t(15, 'gens') + 0.8, 0.92, 0.97),
        ('G39', t(16, 'Un') + 0.8, 0.92, 0.98),
        ('G40', t(17, 'Fille') + 0.4, 0.88, 0.94),
        ('G41', t(17, 'Si') + 0.8, 0.86, 0.92),
        ('G42', t(17, 'Cette') + 0.8, 0.80, 0.86),
    ]
    for i, (code, at, z0, z1) in enumerate(stops):
        x, y = POS[code]
        x, y = x + SHIFT.get(code, (0, 0))[0], y + SHIFT.get(code, (0, 0))[1]
        nxt = stops[i + 1][1] if i + 1 < len(stops) else END
        k += [(at + 1.4, x, y, z0, 'go'), (nxt - 0.2 if i + 1 < len(stops) else END, x, y, z1, 'drift')]
    return k


KEYS = _keys()
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES + act3.ENTRIES + act4.ENTRIES, end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)
for _e in ENTRIES:
    if _e.code != 'M02':
        MK.colour(_e)


# the map: lon/lat -> board point (M02 spans 100-146 E, 18-46 N; fitted on its two pins)
def _map_pt(lon, lat):
    lines = G['M02'].d.layers(G['M02'].scale)[0]
    fx = 0.258 + (lon - 112.45) * 0.01855
    fy = 0.414 - (lat - 34.62) * 0.0324
    return (POS['M02'][0] + (fx - 0.5) * lines.width, POS['M02'][1] + (fy - 0.5) * lines.height)


chain('M02', [(lambda at: write('Han', 76, 0.17, 0.62, at, frac='box'), t(13, 'Han'))])
BOARD.marks += [
    BD.Line([_map_pt(103.5, 33.6), _map_pt(110, 32.4), _map_pt(121.5, 32.6)], t(13, 'trois'), dur=1.0, arrow=False, width=4),
    BD.Line([_map_pt(110, 32.4), _map_pt(110.5, 24.5)], t(13, 'trois') + 0.9, dur=0.7, arrow=False, width=4),
    BD.Note('Wei', 72, _map_pt(109.5, 38.8), t(13, 'Wei')),
    BD.Line([_map_pt(130.2, 33.4), _map_pt(129.2, 34.6), _map_pt(126.6, 35.8), _map_pt(124.6, 37.8),
             _map_pt(120.5, 37.6), _map_pt(113.2, 34.9)], t(13, 'missions'), dur=1.6, dashed=True, arrow=True, width=4),
]
chain('G32', [(lambda at: under('tributaire', at, size=80), t(13, 'tributaire'))])
chain('G33', [(lambda at: write('reine de Wa,', 58, 0.59, 0.31, at, frac='box', dur=0.9), t(14, 'reine')),
              (lambda at: write('amie des Wei', 58, 0.59, 0.41, at, frac='box', dur=0.9), t(14, 'amie'))])
chain('G34', [(lambda at: BD.sun(0.58, 0.66, 78, at, 1.3), t(14, 'miroirs'))])
chain('G35', [(lambda at: under('uji = clans', at, size=84), t(15, 'clans'))])
chain('G39', [(lambda at: side('kami', at, size=88, y=0.30), t(16, 'kami'))])
chain('G40', [(lambda at: BD.sun(0.80, 0.40, 100, at, 1.5), t(17, 'Soleil')),
              (lambda at: write('Fille du Soleil', 72, 0.22, 0.22, at, frac='box'), t(17, 'Soleil'))])
chain('G41', [(lambda at: BD.sun(0.50, 0.06, 70, at, 1.3), t(17, 'puissance'))])
chain('G42', [(lambda at: BD.sun(0.50, 0.07, 52, at, 1.2), t(17, 'kami')),
              (lambda at: under('années 1950', at, size=80, dur=1.0), t(17, '1950'))])


def _pt(code, fx, fy):
    lines = G[code].d.layers(G[code].scale)[0]
    return (POS[code][0] + (fx - 0.5) * lines.width, POS[code][1] + (fy - 0.5) * lines.height)


# the power flowing down: from the sun to the hall, then from the hall to the villages
BOARD.marks += [
    BD.Line([_pt('G41', 0.50, 0.11), _pt('G41', 0.50, 0.20)], t(17, 'puissance') + 1.4, dur=0.5, dashed=False, width=5),
    BD.Line([_pt('G41', 0.41, 0.37), _pt('G41', 0.27, 0.49)], t(17, 'association'), dur=0.6, dashed=False, width=5),
    BD.Line([_pt('G41', 0.59, 0.37), _pt('G41', 0.73, 0.52)], t(17, 'association') + 0.4, dur=0.6, dashed=False, width=5),
]

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
