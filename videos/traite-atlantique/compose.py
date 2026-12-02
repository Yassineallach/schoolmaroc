"""The whole board, composed by hand (the directed camera, section 19): every drawing's place and
size. One loop: act 1 top left; acts 2-3 go right along the upper row; act 4 comes down and goes
back left along the lower row (the crossing), acts 5-6 continue left, and the last drawing, the
freed hands, is drawn beside the bound hands of the first view. Sizes vary with importance."""
import board as BD

POS = {
    # act 1 (see act1.py)
    'G01': (0, 0, 1.3), 'G02': (2350, -700, 0.95), 'M01': (3800, 600, 1.6), 'G05': (3630, 730, 0.42),
    'G03': (2600, 2500, 1.2), 'G06': (3780, 2880, 0.6),
    # act 2, upper row, going right
    'G04': (5900, 2700, 1.0), 'G05b': (7600, 2350, 1.15), 'G06b': (9400, 2750, 0.95), 'G07': (11000, 2350, 1.0),
    'G08': (12700, 2750, 1.05), 'M02': (14800, 2450, 1.4), 'G09': (17000, 2750, 1.0), 'G10': (18500, 2350, 0.75),
    'G11': (19900, 2750, 0.95), 'G12': (21600, 2400, 1.2),
    # act 3
    'G13': (23500, 2750, 0.9), 'G14': (25200, 2350, 1.2), 'G15': (27000, 2750, 1.0), 'M03': (29000, 2450, 1.3),
    'G16': (31000, 2750, 1.0), 'G17': (32700, 2350, 1.15), 'G18': (34300, 2750, 0.8), 'G19': (36000, 2450, 1.25),
    # act 4, lower row, going back left (the crossing)
    'G20': (36400, 7400, 1.1), 'G21': (34600, 7050, 1.0), 'G39': (33200, 7450, 0.7), 'G22': (31800, 7100, 0.9),
    'M04': (29800, 7400, 1.3), 'G23': (27000, 7200, 1.4), 'G24': (24600, 7450, 1.0), 'G25': (23000, 7050, 0.85),
    'G26': (21400, 7450, 0.9), 'G27': (19700, 7100, 1.05), 'G28': (18000, 7450, 1.0), 'G29': (16500, 7100, 0.8),
    'G30': (14800, 7400, 1.15),
    # act 5
    'G31': (12900, 7100, 0.95), 'M05': (10900, 7400, 1.3), 'G32': (8600, 7150, 1.3), 'G33': (6300, 7450, 1.05),
    'M06': (4100, 7200, 1.35),
    # act 6, and the last drawing beside the first
    'G34': (2300, 7450, 0.95), 'G35': (300, 7100, 0.85), 'G36': (-1700, 7450, 1.05), 'G37': (-3500, 7100, 1.0),
    'G38': (-5900, 7450, 0.95), 'G44': (-1700, 0, 1.0),
}
BD.LAYOUT.update({c: (x, y) for c, (x, y, _) in POS.items()})
BD.CW, BD.CH = 2800, 1900          # room for the large maps and their words


def scale(code):
    return POS[code][2]


def place(entries):
    """Give each entry its composed size (the layout positions are already set)."""
    for e in entries:
        if not e.look and e.code in POS:
            e.scale = POS[e.code][2] * BD.SCALE
    return entries
