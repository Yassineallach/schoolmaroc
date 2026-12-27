"""How far each camera key lets a painting slide out of the frame (board units), act by act."""
import sys, importlib
import board as BD

MOD = None


def nearest(x, y):
    return min(BD.LAYOUT.items(), key=lambda kv: (kv[1][0] - x) ** 2 + (kv[1][1] - y) ** 2)


def overshoot(k):
    t, x, y, z = k[:4]
    code, (cx, cy) = nearest(x, y)
    sc = getattr(MOD, 'SCALE', {}).get(code, 1.0)
    PW, PH = 1320 * sc, 880 * sc
    ax = abs(1920 / z - PW) / 2               # whole across the frame, or (a close view) filling it
    ay = abs(PH - 1080 / z) / 2               # and covers it top to bottom
    if 1080 / z > PH:
        ay = (1080 / z - PH) / 2
    return code, max(0.0, abs(x - cx) - ax), max(0.0, abs(y - cy) - ay)


if __name__ == '__main__':
    for n in sys.argv[1:]:
        m = MOD = importlib.import_module(f'act{n}')
        bad = [(round(k[0], 1),) + overshoot(k) for k in m.KEYS[2:]]
        bad = [b for b in bad if b[2] > 15 or b[3] > 15]
        print(f'act{n}', len(bad), [(b[0], b[1], int(b[2]), int(b[3])) for b in bad])
