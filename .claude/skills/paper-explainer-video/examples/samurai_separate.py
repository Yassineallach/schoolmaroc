"""Paintings kept apart (the user: « slightly move the position of the scene that is playing … need to
not be attached to the previous scene »): Himiko act 1's spread (himiko_spread) places every painting,
then each painting, in film order, is pushed a little further along its own step from the painting
before until no other painting shows in the frame while the camera rests on it, and it shows in no
other painting's rest frame. Everything after it moves with it, so the spread keeps Himiko's shape:
only steps that were too short get longer.

The rest frame: the camera covers the painting top to bottom (zoom 1080/880 / scale), so it sees
1564 x 880 x scale of the board, plus the drift (±75 across). Paintings are 1320 x 880 x scale."""
import glob, os, re, importlib.util

HERE = os.path.dirname(os.path.abspath(__file__))
PW, PH = 1320, 880
FW = 1920 * 880 / 1080          # the rest frame's width on the board, at scale 1
DRIFT = 75
GAP = 40                         # a little paper between a frame's edge and the next painting
STEP = 10


def _plans():
    files = sorted(glob.glob(os.path.join(HERE, 'plan_act*.py')), key=lambda f: int(re.findall(r'\d+', os.path.basename(f))[0]))
    raw = []
    for f in files:
        spec = importlib.util.spec_from_file_location(os.path.basename(f)[:-3], f)
        m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
        raw += [(c, v[0], v[1], v[2]) for c, v in m.PLAN.items()]
    return raw


def _clash(x, y, s, others):
    for ox, oy, os_ in others:
        # this painting's rest frame against the other painting, and the other's frame against this one
        rx = max(FW / 2 * s + DRIFT + PW / 2 * os_, FW / 2 * os_ + DRIFT + PW / 2 * s) + GAP
        ry = PH / 2 * (s + os_) + GAP
        if abs(x - ox) < rx and abs(y - oy) < ry:
            return True
    return False


def _separate():
    out, placed = {}, []
    sx = sy = 0.0
    prev = None
    for c, x, y, s in _plans():
        x, y = x + sx, y + sy
        if prev is not None:
            dx, dy = x - prev[0], y - prev[1]
            n = (dx * dx + dy * dy) ** 0.5 or 1.0
            ux, uy = dx / n, dy / n
            k = 0
            while _clash(x + ux * k, y + uy * k, s, placed):
                k += STEP
            x, y = x + ux * k, y + uy * k
            sx, sy = sx + ux * k, sy + uy * k
        out[c] = (round(x), round(y))
        placed.append((x, y, s))
        prev = (x, y)
    return out


POS = _separate()
