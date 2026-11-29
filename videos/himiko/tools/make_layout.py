"""The board's layout for Himiko: a timeline. One row per act, every drawing to the right of the one
before, so every travel of the camera means « later ». Each row starts a little further right than
the one above (the story moves on), and act 6 (after Himiko's death) sits lower and apart, its own
region of the board. Two drawings that share one view (a comparison) sit closer together.
    python tools/make_layout.py   ->  layout.json
"""
import json, random
ROWS = [
    ['G01', 'M01', 'G02', 'G03', 'G04', 'G05', 'G06', 'G07', 'G08', 'G09'],
    ['G10', 'G11', 'G12', 'G13', 'G14', 'G15', 'G16', 'G17'],
    ['G18', 'G19', 'G20', 'G21', 'G22', 'G23'],
    ['G24', 'G25', 'G26', 'G27', 'G28', 'G29', 'G30', 'G31'],
    ['M02', 'G32', 'G33', 'G34', 'G35', 'G36', 'G37', 'G38', 'G39', 'C01', 'G40', 'G41', 'G42'],
    ['G43', 'G44', 'G45', 'G46', 'G47', 'G48', 'G49', 'G50', 'G51', 'G52', 'G53'],
]
SX, SY = 1930, 1300           # step along a row, and between rows
SHIFT = 700                   # each row starts this much further right than the one above
APART = 900                   # extra gap above the last act's region
PAIRS = {'G17': 0.86}         # drawn beside the previous one, in the same view
JX, JY = 60, 70               # hand-placed jitter

if __name__ == '__main__':
    rnd = random.Random(248)
    out = {}
    for r, row in enumerate(ROWS):
        x = r * SHIFT + (SHIFT if r == 5 else 0)
        y = r * SY + (APART if r == 5 else 0)
        for i, c in enumerate(row):
            if i:
                x += SX * PAIRS.get(c, 1.0)
            out[c] = (round(x + rnd.uniform(-JX, JX)), round(y + rnd.uniform(-JY, JY)))
    json.dump(out, open('layout.json', 'w'), indent=0)
    print(len(out), 'placed')
