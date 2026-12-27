"""Himiko act 1's spread, copied literally (the user: « I want them like Act 1 »): its steps from one
drawing to the next and its sizes, repeated for a longer act (the step from act 1's last drawing to act 2's
first joins the repeats), everything ×1.1 (steps and sizes together), so the spread keeps Himiko's exact proportions:
the paintings as big next to each other as Himiko's drawings (the user: « update scale »)."""
STEPS = [(1950, -300), (-600, 1450), (1900, -100), (1350, -1070), (120, 950), (1530, -160 - 590),
         (1530, 240), (-300, 1280), (1800, -100), (1850, -100)]
SIZES = [1.0] * 10      # Himiko's were 0.85 to 1.35: the camera zoomed by up to 48 % between two paintings (the user, on the
#                         oni: « zooming in and out is too disturbing »). One size: the camera keeps one height for the whole film
SPREAD = 1.1
STEPS = [(min(dx, 1590), dy) for dx, dy in STEPS]   # with one size, longer steps only made the travels faster


def spread(codes, start):
    x, y = start
    out = {}
    for i, c in enumerate(codes):
        out[c] = (round(x), round(y), round(SIZES[i % 10] * SPREAD, 3))
        dx, dy = STEPS[i % 10]
        x, y = x + dx * SPREAD, y + dy * SPREAD
    return out


def overlaps(plan):
    bad = []
    items = list(plan.items())
    for i, (a, (ax, ay, sa)) in enumerate(items):
        for b, (bx, by, sb) in items[i + 1:]:
            if abs(ax - bx) < 660 * (sa + sb) and abs(ay - by) < 440 * (sa + sb):
                bad.append((a, b))
    return bad
