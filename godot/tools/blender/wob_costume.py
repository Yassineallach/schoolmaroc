"""Costumes, hats and accessories for the Wobbler.

Every outfit is one skinned mesh object using the shared "Costume" material: colour comes from
vertex colours, UV2 holds (metallic, roughness) and UV1.x holds emission strength. So all costumes
together cost a single material, recolourable per piece in Godot. Glass parts use "Glass".
Shells are derived from the body profile, so they hug the bean and bend with it.
"""
import math

import bpy
from mathutils import Matrix, Vector

import wob_geo as G
from wob_geo import ring

BODY = None  # list of (t, r, sy, oy) from the builder


def body_r(z):
    """Cage radius, depth scale and forward offset of the body at height z."""
    pts = BODY
    if z <= pts[0][0]:
        return pts[0][1:]
    for a, b in zip(pts, pts[1:]):
        if a[0] <= z <= b[0]:
            k = (z - a[0]) / (b[0] - a[0])
            return tuple(a[i] + (b[i] - a[i]) * k for i in range(1, 4))
    # above the last ring: dome of the cap (height 0.14)
    t, r, sy, oy = pts[-1]
    k = min(1.0, (z - t) / 0.14)
    return (r * math.sqrt(max(0.0, 1 - k * k)), sy, oy)


class Piece:
    def __init__(self, verts, faces, color, metal=0.0, rough=0.5, emit=0.0, weights="body", glass=False):
        self.verts, self.faces = verts, faces
        self.color, self.metal, self.rough, self.emit = color, metal, rough, emit
        self.weights = weights
        self.glass = glass


def hexc(h):
    h = h.lstrip("#")
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple((x / 12.92) if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c)  # sRGB -> linear


# ------------------------------------------------------------------ shape builders
def shell(z_front, z_back, scale=1.06, top=True, rings_n=6, z_top=None, rim_in=0.94, lobes=None):
    """A cap hugging the body from a tilted lower edge up over the crown."""
    t0 = (z_front + z_back) / 2
    r0, sy0, oy0 = body_r(t0)
    tz0 = (z_back - z_front) / (2 * r0 * sy0)
    z_top = z_top or BODY[-1][0]
    R = []
    r, sy, oy = body_r(t0)
    R.append(ring(t0, r * rim_in, 1, sy, 0, oy, tz0))          # rim tucked into the body
    R.append(ring(t0 + 0.004, r * scale, 1, sy, 0, oy, tz0))
    for i in range(1, rings_n + 1):
        k = i / rings_n
        t = t0 + (z_top - t0) * (k ** 0.9)
        r, sy, oy = body_r(t)
        R.append(ring(t, r * scale, 1, sy, 0, oy, tz0 * (1 - k) ** 1.2))
    v, f, _ = G.lathe(R, 16, None, (0.145 * scale, 0.6) if top else None)
    return v, f


def band(z, h, scale=1.07, tilt=0.0, bulge=0.0, inner=0.95):
    """A belt / collar around the body between z and z+h."""
    R = []
    for t, s in ((z, inner), (z + 0.003, scale), (z + h * 0.5, scale + bulge), (z + h - 0.003, scale), (z + h, inner)):
        r, sy, oy = body_r(t)
        R.append(ring(t, r * s, 1, sy, 0, oy, tilt))
    v, f, _ = G.lathe(R, 16)
    return v, f


def blob(center, radii, segs=8, rot=None):
    """Ellipsoid (pole-free, quad caps)."""
    rx, ry, rz = radii
    R = [ring(-rz * math.cos(a), math.sin(a), rx, ry) for a in (0.6, 1.1, 1.571, 2.04, 2.54)]
    v, f, _ = G.lathe(R, segs, (rz * 0.17, 0.6), (rz * 0.17, 0.6))
    m = Matrix.Translation(center) @ (rot or Matrix())
    return [m @ p for p in v], f


def cone(base, direction, radius, height, segs=8, sx=1.0, sy=1.0, tip=0.25):
    """Rounded cone (spike, tooth, beak) from base along direction."""
    R = [ring(0.0, radius * 0.9, sx, sy), ring(height * 0.05, radius, sx, sy),
         ring(height * 0.5, radius * 0.62, sx, sy), ring(height * 0.85, radius * tip, sx, sy)]
    v, f, _ = G.lathe(R, segs, (radius * 0.2, 0.6), (height * 0.12, 0.6))
    m = G.frame(base, direction)
    return [m @ p for p in v], f


def cylinder(base, direction, r_list, segs=16, caps=(True, True), y_hint=Vector((0, 0, 1)), sx=1.0, sy=1.0):
    """r_list: [(t, r), ...] along direction."""
    R = [ring(t, r, sx, sy) for t, r in r_list]
    v, f, _ = G.lathe(R, segs, (0.01, 0.6) if caps[0] else None, (0.01, 0.6) if caps[1] else None)
    m = G.frame(base, direction, y_hint)
    return [m @ p for p in v], f


def tube(points, radius_fn, segs=8, flat=1.0):
    """Swept tube along a polyline with rounded ends."""
    verts, faces = [], []
    n = len(points)
    prev_side = None
    for i, p in enumerate(points):
        tan = (points[min(i + 1, n - 1)] - points[max(i - 1, 0)]).normalized()
        ref = Vector((0, 0, 1)) if abs(tan.z) < 0.9 else Vector((1, 0, 0))
        side = (prev_side if prev_side else ref.cross(tan)).normalized()
        side = (side - tan * side.dot(tan)).normalized()
        prev_side = side
        up = tan.cross(side).normalized()
        r = radius_fn(i / (n - 1))
        for k in range(segs):
            a = 2 * math.pi * k / segs
            verts.append(p + side * math.cos(a) * r + up * math.sin(a) * r * flat)
    for i in range(n - 1):
        for k in range(segs):
            k1 = (k + 1) % segs
            a, b = i * segs, (i + 1) * segs
            faces.append((a + k, a + k1, b + k1, b + k))
    for end, nb in ((0, 1), (n - 1, n - 2)):
        tip = points[end] + (points[end] - points[nb]).normalized() * radius_fn(0.0 if end == 0 else 1.0) * 0.6
        ti = len(verts)
        verts.append(tip)
        base = end * segs
        for k in range(segs):
            k1 = (k + 1) % segs
            faces.append((base + k1, base + k, ti) if end == 0 else (base + k, base + k1, ti))
    return verts, faces


def on_body(x, z, out=0.0, scale=1.0):
    """Point on the body cage surface in front (-Y side) at x, z (approx), pushed out along the normal."""
    r, sy, oy = body_r(z)
    r *= scale
    xx = max(-r * 0.999, min(r * 0.999, x))
    y = oy - sy * math.sqrt(max(0.0, r * r - xx * xx))
    n = Vector((xx / r, (y - oy) / (sy * sy * r) * r, 0)).normalized()
    return Vector((xx, y, z)) + n * out, n


def around(z, ang, out=0.0, scale=1.0):
    """Point on the body at height z and angle (0 = +X, 90deg = back +Y, 270deg = front)."""
    r, sy, oy = body_r(z)
    p = Vector((math.cos(ang) * r * scale, oy + math.sin(ang) * r * sy * scale, z))
    n = Vector((math.cos(ang) / 1.0, math.sin(ang) / sy, 0)).normalized()
    return p + n * out, n


# ------------------------------------------------------------------ outfits
def astronaut():
    white, orange, grey = hexc("f4f5fb"), hexc("ff8a2b"), hexc("9aa3b8")
    P = []
    v, f = blob(Vector((0, -0.015, 1.36)), (0.575, 0.545, 0.49), segs=16)
    P.append(Piece(v, f, hexc("dff2ff"), 0, 0.04, glass=True))
    v, f = band(0.99, 0.13, 1.085, bulge=0.03)
    P.append(Piece(v, f, white, 0, 0.45))
    v, f = band(1.035, 0.04, 1.125)
    P.append(Piece(v, f, orange, 0, 0.4))
    # backpack with twin tanks and a stubby antenna
    v, f = blob(Vector((0, 0.50, 0.86)), (0.27, 0.13, 0.27), segs=8)
    P.append(Piece(v, f, white, 0, 0.45))
    for x in (-0.12, 0.12):
        v, f = cylinder(Vector((x, 0.60, 0.70)), Vector((0, 0, 1)), [(0, 0.075), (0.02, 0.085), (0.30, 0.085), (0.32, 0.075)])
        P.append(Piece(v, f, grey, 0.8, 0.3))
    v, f = cylinder(Vector((0.17, 0.52, 1.08)), Vector((0.1, 0.1, 1)), [(0, 0.014), (0.24, 0.012)], 8)
    P.append(Piece(v, f, grey, 0.8, 0.3))
    v, f = blob(Vector((0.19, 0.545, 1.33)), (0.035, 0.035, 0.035))
    P.append(Piece(v, f, hexc("ff3b3b"), 0, 0.3, emit=1.5))
    # chest control panel with three lit buttons
    c, n = on_body(0, 0.80, 0.0, 1.0)
    rot = G.frame(Vector(), n).to_3x3().to_4x4()
    v, f = blob(c + n * 0.01, (0.17, 0.11, 0.045), segs=8, rot=rot)
    P.append(Piece(v, f, white, 0, 0.4))
    for i, col in enumerate(("ff4d6d", "ffd23f", "3ddc97")):
        b, nb = on_body(-0.08 + i * 0.08, 0.80, 0.0)
        v, f = blob(b + nb * 0.05, (0.026, 0.026, 0.02), rot=G.frame(Vector(), nb).to_3x3().to_4x4())
        P.append(Piece(v, f, hexc(col), 0, 0.25, emit=1.2))
    return P


def knight():
    steel, gold, red = hexc("c8cfdc"), hexc("ffc53d"), hexc("e8344e")
    P = []
    v, f = shell(1.455, 1.22, 1.065)
    P.append(Piece(v, f, steel, 0.9, 0.28))
    v, f = band(1.43, 0.035, 1.10, tilt=(1.22 - 1.455) / (2 * 0.43 * 0.92) * 0.98)
    P.append(Piece(v, f, gold, 0.9, 0.3))
    # nose guard between the eyes
    pts = []
    for i in range(6):
        z = 1.47 - i * 0.04
        p, n = on_body(0, z, 0.035)
        pts.append(p)
    v, f = tube(pts, lambda u: 0.026 * (1 - 0.3 * u), flat=0.55)
    P.append(Piece(v, f, steel, 0.9, 0.28))
    # crest plume running front to back over the crown
    pts = []
    for i in range(13):
        a = math.radians(-70 + 150 * i / 12)
        r = 0.49
        pts.append(Vector((0, -math.cos(a + math.pi / 2) * -r * 0.98, 1.27 + math.sin(a + math.pi / 2) * r)))
    pts = [Vector((0, -0.40 * math.cos(math.radians(a)), 1.38 + 0.42 * math.sin(math.radians(a)))) for a in range(20, 175, 12)]
    v, f = tube(pts, lambda u: 0.055 + 0.035 * math.sin(math.pi * u), 8, flat=1.6)
    P.append(Piece(v, f, red, 0, 0.7))
    # breastplate and belt
    v, f = band(0.74, 0.32, 1.075, bulge=0.025)
    P.append(Piece(v, f, steel, 0.9, 0.3))
    v, f = band(0.70, 0.06, 1.095)
    P.append(Piece(v, f, gold, 0.9, 0.32))
    # pauldrons on the upper arms
    for s, k in (("L", 1), ("R", -1)):
        c, n = around(1.03, 0 if k > 0 else math.pi, 0.03)
        v, f = blob(c + Vector((0.04 * k, 0, 0.02)), (0.13, 0.13, 0.09), rot=Matrix.Rotation(-0.5 * k, 4, "Y"))
        P.append(Piece(v, f, steel, 0.9, 0.28, weights="upper_arm." + s))
    return P


def robot():
    metal, dark, cyan = hexc("b9c3d4"), hexc("3a4256"), hexc("3fe0ff")
    P = []
    v, f = cylinder(Vector((0, 0, 1.70)), Vector((0, 0, 1)), [(0, 0.05), (0.03, 0.055), (0.06, 0.03), (0.24, 0.016)], 8)
    P.append(Piece(v, f, metal, 0.9, 0.3))
    v, f = blob(Vector((0, 0, 1.97)), (0.05, 0.05, 0.05))
    P.append(Piece(v, f, hexc("ff3b5c"), 0, 0.2, emit=2.0))
    for k in (1, -1):
        c, n = around(1.30, 0 if k > 0 else math.pi, 0.0)
        v, f = cylinder(c - n * 0.02, n, [(0, 0.10), (0.04, 0.11), (0.07, 0.10), (0.085, 0.06), (0.15, 0.03)], 16)
        P.append(Piece(v, f, metal, 0.9, 0.3))
        v, f = blob(c + n * 0.095, (0.045, 0.045, 0.02), rot=G.frame(Vector(), n).to_3x3().to_4x4())
        P.append(Piece(v, f, cyan, 0, 0.2, emit=1.5))
    v, f = band(1.50, 0.035, 1.075)
    P.append(Piece(v, f, dark, 0.6, 0.35))
    # chest screen with glowing bars
    c, n = on_body(0, 0.86, 0.0)
    rot = G.frame(Vector(), n).to_3x3().to_4x4()
    v, f = blob(c + n * 0.012, (0.20, 0.15, 0.05), rot=rot)
    P.append(Piece(v, f, dark, 0.5, 0.3))
    for i in range(3):
        b, nb = on_body(0, 0.80 + i * 0.055, 0.0)
        v, f = blob(b + nb * 0.055, (0.13 - 0.03 * i, 0.016, 0.012), rot=G.frame(Vector(), nb).to_3x3().to_4x4())
        P.append(Piece(v, f, cyan, 0, 0.2, emit=1.6))
    for z in (0.66, 0.70, 0.74):
        v, f = band(z, 0.026, 1.075, bulge=0.01)
        P.append(Piece(v, f, metal, 0.9, 0.32))
    return P


def dinosaur():
    green, belly, spike, white = hexc("5ccf6a"), hexc("d9f27a"), hexc("ff9f43"), hexc("fffdf2")
    P = []
    v, f = shell(1.47, 0.60, 1.07)
    P.append(Piece(v, f, green, 0, 0.55))
    # upper jaw overhanging the eyes, with a row of soft teeth
    c, n = on_body(0, 1.50, 0.02)
    v, f = blob(c + Vector((0, -0.10, 0.03)), (0.33, 0.21, 0.10), segs=16)
    P.append(Piece(v, f, green, 0, 0.55))
    for i in range(7):
        x = -0.24 + i * 0.08
        p, nn = on_body(x * 0.95, 1.46, 0.0)
        p = Vector((x, c.y - 0.10 - 0.17 * math.sqrt(max(0.0, 1 - (x / 0.33) ** 2)) + 0.025, 1.44))
        v, f = cone(p, Vector((0, -0.15, -1)), 0.03, 0.085, 8)
        P.append(Piece(v, f, white, 0, 0.35))
    for x in (-0.07, 0.07):
        p, nn = on_body(x, 1.53, 0.17)
        v, f = blob(p + Vector((0, -0.08, 0.06)), (0.026, 0.014, 0.014))
        P.append(Piece(v, f, hexc("2f7a3a"), 0, 0.6))
    # spikes down the spine and onto the tail
    for i in range(7):
        a = math.radians(98 + i * 0)
        z = 1.72 - i * 0.17
        if z > BODY[-1][0] + 0.05:
            p, nn = Vector((0, 0.05, z)), Vector((0, 0.3, 1)).normalized()
        else:
            p, nn = around(z, math.pi / 2, 0.035)
            nn = (nn + Vector((0, 0, 0.35 - i * 0.05))).normalized()
        s = 1.0 - i * 0.07
        v, f = cone(p - nn * 0.02, nn, 0.075 * s, 0.17 * s, 8, sx=0.45)
        P.append(Piece(v, f, spike, 0, 0.5))
    # tail following the tail bones
    pts = [Vector((0, 0.34, 0.62)), Vector((0, 0.52, 0.52)), Vector((0, 0.68, 0.45)), Vector((0, 0.84, 0.40)), Vector((0, 0.98, 0.39))]
    v, f = tube(pts, lambda u: 0.14 * (1 - u) + 0.03, 12)
    P.append(Piece(v, f, green, 0, 0.55, weights="tail"))
    for i, (y, z, s) in enumerate(((0.55, 0.62, 0.9), (0.72, 0.53, 0.75), (0.87, 0.47, 0.6))):
        v, f = cone(Vector((0, y, z - 0.02)), Vector((0, 0.3, 1)), 0.06 * s, 0.13 * s, 8, sx=0.45)
        P.append(Piece(v, f, spike, 0, 0.5, weights="tail"))
    return P


def penguin():
    black, orange = hexc("2b2f45"), hexc("ffa21f")
    P = []
    v, f = shell(1.49, 0.42, 1.065)
    P.append(Piece(v, f, black, 0, 0.45))
    c, n = on_body(0, 1.47, 0.03)
    v, f = cone(c + Vector((0, 0.03, -0.01)), Vector((0, -1, -0.28)), 0.11, 0.22, 8, sx=1.35, sy=0.7)
    P.append(Piece(v, f, orange, 0, 0.35))
    v, f = cone(Vector((0, 0.40, 0.46)), Vector((0, 1, -0.5)), 0.10, 0.18, 8, sx=1.6, sy=0.5)
    P.append(Piece(v, f, black, 0, 0.45, weights="tail"))
    for s, k in (("L", 1), ("R", -1)):
        v, f = blob(Vector((0.162 * k, -0.07, 0.035)), (0.12, 0.20, 0.035))
        P.append(Piece(v, f, orange, 0, 0.45, weights="foot." + s))
        c, n = around(0.98, 0 if k > 0 else math.pi, 0.0)
        v, f = blob(c + Vector((0.02 * k, 0.03, -0.12)), (0.05, 0.11, 0.24), rot=Matrix.Rotation(0.25 * k, 4, "Y"))
        P.append(Piece(v, f, black, 0, 0.45))
    return P


def pirate():
    black, gold, brown, red = hexc("26222e"), hexc("ffc53d"), hexc("7a4a2b"), hexc("d63447")
    P = []
    # tricorn: crown dome plus a three-lobed brim curled up at the edges
    R = [ring(1.56, 0.26, 1, 0.95, 0, -0.02), ring(1.60, 0.36, 1, 0.95, 0, -0.02),
         ring(1.66, 0.40, 1, 0.95, 0, -0.02, 0, 3, 0.10, math.pi / 2, 0.02),
         ring(1.70, 0.47, 1, 0.95, 0, -0.02, 0, 3, 0.14, math.pi / 2, 0.06),
         ring(1.76, 0.48, 1, 0.95, 0, -0.02, 0, 3, 0.16, math.pi / 2, 0.10),
         ring(1.74, 0.40, 1, 0.95, 0, -0.02, 0, 3, 0.10, math.pi / 2, 0.06),
         ring(1.80, 0.27, 1, 0.92, 0, -0.02),
         ring(1.88, 0.20, 1, 0.92, 0, -0.02)]
    v, f, _ = G.lathe(R, 24, None, (0.05, 0.6))
    P.append(Piece(v, f, black, 0, 0.6))
    R = [ring(1.755, 0.475, 1, 0.95, 0, -0.02, 0, 3, 0.16, math.pi / 2, 0.10),
         ring(1.785, 0.485, 1, 0.95, 0, -0.02, 0, 3, 0.16, math.pi / 2, 0.10),
         ring(1.77, 0.44, 1, 0.95, 0, -0.02, 0, 3, 0.13, math.pi / 2, 0.08)]
    v, f, _ = G.lathe(R, 24)
    P.append(Piece(v, f, gold, 0.85, 0.35))
    c, n = on_body(0, 1.70, 0.0)
    v, f = blob(Vector((0, -0.41, 1.80)), (0.06, 0.02, 0.06), rot=Matrix.Rotation(0.3, 4, "X"))
    P.append(Piece(v, f, gold, 0.85, 0.3))
    # eye patch over the right eye with its strap
    c, n = on_body(-0.142, 1.29, 0.06)
    v, f = blob(c, (0.11, 0.035, 0.135), rot=G.frame(Vector(), n, Vector((0, 0, 1))).to_3x3().to_4x4() @ Matrix.Rotation(math.pi / 2, 4, "X"))
    P.append(Piece(v, f, black, 0, 0.5))
    v, f = band(1.40, 0.03, 1.07, tilt=0.5)
    P.append(Piece(v, f, black, 0, 0.5))
    v, f = band(0.70, 0.075, 1.085, bulge=0.01)
    P.append(Piece(v, f, brown, 0, 0.55))
    c, n = on_body(0, 0.735, 0.05)
    v, f = blob(c, (0.075, 0.03, 0.06), rot=G.frame(Vector(), n).to_3x3().to_4x4() @ Matrix.Rotation(math.pi / 2, 4, "X"))
    P.append(Piece(v, f, gold, 0.9, 0.3))
    v, f = band(0.78, 0.05, 1.08)
    P.append(Piece(v, f, red, 0, 0.6))
    return P


def ninja():
    navy, red, steel = hexc("2a2f52"), hexc("e63946"), hexc("c8cfdc")
    P = []
    v, f = band(1.03, 0.17, 1.075, tilt=-0.08, bulge=0.012)
    P.append(Piece(v, f, navy, 0, 0.7))
    v, f = band(1.47, 0.075, 1.075, tilt=0.12, bulge=0.01)
    P.append(Piece(v, f, red, 0, 0.65))
    c, n = on_body(0, 1.505, 0.035)
    v, f = blob(c, (0.10, 0.02, 0.045), rot=G.frame(Vector(), n).to_3x3().to_4x4() @ Matrix.Rotation(math.pi / 2, 4, "X"))
    P.append(Piece(v, f, steel, 0.9, 0.25))
    # knot and two trailing tails at the back of the headband
    k, kn = around(1.53, math.pi / 2, 0.03)
    v, f = blob(k, (0.06, 0.05, 0.05))
    P.append(Piece(v, f, red, 0, 0.65))
    for s in (-1, 1):
        pts = [k + Vector((0.03 * s, 0.02, -0.02)), k + Vector((0.07 * s, 0.08, -0.12)), k + Vector((0.10 * s, 0.11, -0.26)),
               k + Vector((0.12 * s, 0.12, -0.38))]
        v, f = tube(pts, lambda u: 0.035, 8, flat=0.35)
        P.append(Piece(v, f, red, 0, 0.65))
    v, f = band(0.70, 0.08, 1.085, bulge=0.01)
    P.append(Piece(v, f, red, 0, 0.65))
    return P


def bunny():
    white, pink = hexc("fbf7ff"), hexc("ff9ec4")
    P = []
    for k in (1, -1):
        base = Vector((0.15 * k, 0.03, 1.62))
        d = Vector((0.28 * k, 0.05, 1)).normalized()
        m = G.frame(base, d, Vector((0, -1, 0)))
        R = [ring(0.0, 0.07, 1, 0.55), ring(0.12, 0.10, 1, 0.5), ring(0.30, 0.105, 1, 0.48), ring(0.44, 0.08, 1, 0.48)]
        v, f, _ = G.lathe(R, 8, (0.03, 0.6), (0.07, 0.6))
        P.append(Piece([m @ p for p in v], f, white, 0, 0.6))
        R = [ring(0.10, 0.06, 1, 0.3), ring(0.28, 0.07, 1, 0.3), ring(0.40, 0.05, 1, 0.3)]
        v, f, _ = G.lathe(R, 8, (0.03, 0.6), (0.04, 0.6))
        mi = m @ Matrix.Translation((0, -0.028, 0))
        P.append(Piece([mi @ p for p in v], f, pink, 0, 0.6))
    v, f = blob(Vector((0, 0.43, 0.52)), (0.11, 0.10, 0.11))
    P.append(Piece(v, f, white, 0, 0.8, weights="tail"))
    c, n = on_body(0, 0.72, 0.0)
    return P


# ------------------------------------------------------------------ hats & accessories
def crown():
    gold, gem = hexc("ffc53d"), hexc("ff3d7f")
    P = []
    R = [ring(1.66, 0.27), ring(1.67, 0.30), ring(1.77, 0.29), ring(1.78, 0.26)]
    v, f, _ = G.lathe(R, 16)
    P.append(Piece(v, f, gold, 0.95, 0.25))
    for i in range(5):
        a = 2 * math.pi * i / 5 - math.pi / 2
        p = Vector((math.cos(a) * 0.29, math.sin(a) * 0.29, 1.76))
        v, f = cone(p, Vector((math.cos(a) * 0.12, math.sin(a) * 0.12, 1)), 0.065, 0.14, 8, sx=0.6)
        P.append(Piece(v, f, gold, 0.95, 0.25))
        v, f = blob(p + Vector((0, 0, 0.15)), (0.03, 0.03, 0.03))
        P.append(Piece(v, f, gold, 0.95, 0.25))
    v, f = blob(Vector((0, -0.30, 1.72)), (0.05, 0.025, 0.04))
    P.append(Piece(v, f, gem, 0, 0.1, emit=0.4))
    return P


def beanie():
    mustard, cream = hexc("ffb627"), hexc("fff3d6")
    P = []
    v, f = shell(1.50, 1.40, 1.075)
    P.append(Piece(v, f, mustard, 0, 0.85))
    v, f = band(1.43, 0.07, 1.10, tilt=(1.40 - 1.50) / (2 * 0.42 * 0.92), bulge=0.02)
    P.append(Piece(v, f, cream, 0, 0.85))
    v, f = blob(Vector((0, -0.02, 1.84)), (0.10, 0.10, 0.09), segs=16)
    P.append(Piece(v, f, cream, 0, 0.95))
    return P


def tophat():
    black, ribbon = hexc("2a2533"), hexc("e8344e")
    R = [ring(1.64, 0.24), ring(1.665, 0.44), ring(1.69, 0.45), ring(1.71, 0.30), ring(2.06, 0.285), ring(2.08, 0.27)]
    v, f, _ = G.lathe(R, 16, None, (0.015, 0.6))
    m = Matrix.Translation((0, 0.0, 0.0)) @ Matrix.Rotation(-0.10, 4, "Y")
    P = [Piece([m @ p for p in v], f, black, 0, 0.45)]
    R = [ring(1.715, 0.30), ring(1.72, 0.31), ring(1.80, 0.305), ring(1.805, 0.295)]
    v, f, _ = G.lathe(R, 16)
    P.append(Piece([m @ p for p in v], f, ribbon, 0, 0.5))
    return P


def scarf():
    red, cream = hexc("ff5a5f"), hexc("fff3d6")
    P = []
    v, f = band(0.97, 0.13, 1.10, tilt=-0.05, bulge=0.035)
    P.append(Piece(v, f, red, 0, 0.9))
    c, n = on_body(0.20, 1.02, 0.07)
    pts = [c, c + Vector((0.03, -0.04, -0.12)), c + Vector((0.05, -0.05, -0.25)), c + Vector((0.06, -0.05, -0.36))]
    v, f = tube(pts, lambda u: 0.065, 8, flat=0.35)
    P.append(Piece(v, f, red, 0, 0.9))
    for z in (0.08, 0.20):
        q = [c + Vector((0.03, -0.075, -0.12 - z + 0.08)), c + Vector((0.05, -0.08, -0.12 - z + 0.04))]
    return P


def backpack():
    teal, strap, yellow = hexc("2ec4b6"), hexc("1d7874"), hexc("ffd23f")
    P = []
    v, f = blob(Vector((0, 0.49, 0.86)), (0.25, 0.14, 0.28), segs=16)
    P.append(Piece(v, f, teal, 0, 0.6))
    v, f = blob(Vector((0, 0.60, 0.78)), (0.17, 0.06, 0.13))
    P.append(Piece(v, f, yellow, 0, 0.6))
    for k in (1, -1):
        pts = [around(z, math.radians(a), 0.004)[0] for z, a in ((1.08, 90 - 22 * k), (1.12, 90 - 55 * k), (1.10, 90 - 100 * k), (1.0, 90 - 125 * k), (0.84, 90 - 128 * k), (0.70, 90 - 112 * k))]
        v, f = tube(pts, lambda u: 0.028, 8, flat=0.4)
        P.append(Piece(v, f, strap, 0, 0.6))
    return P


def bowtie():
    col = hexc("7b61ff")
    P = []
    c, n = on_body(0, 1.0, 0.05)
    for k in (1, -1):
        v, f = cone(c + Vector((0.17 * k, -0.01, 0)), Vector((-k, 0, 0)), 0.11, 0.18, 8, sx=0.45, tip=0.55)
        P.append(Piece(v, f, col, 0, 0.5))
    v, f = blob(c, (0.05, 0.04, 0.055))
    P.append(Piece(v, f, col, 0, 0.5))
    return P


OUTFITS = {
    "Costume_Astronaut": astronaut,
    "Costume_Knight": knight,
    "Costume_Robot": robot,
    "Costume_Dinosaur": dinosaur,
    "Costume_Penguin": penguin,
    "Costume_Pirate": pirate,
    "Costume_Ninja": ninja,
    "Costume_Bunny": bunny,
    "Hat_Crown": crown,
    "Hat_Beanie": beanie,
    "Hat_TopHat": tophat,
    "Acc_Scarf": scarf,
    "Acc_Backpack": backpack,
    "Acc_Bowtie": bowtie,
}


# ------------------------------------------------------------------ materials & assembly
def costume_material():
    mat = bpy.data.materials.get("Costume")
    if mat:
        return mat
    mat = bpy.data.materials.new("Costume")
    mat.use_nodes = True
    nt = mat.node_tree
    b = nt.nodes["Principled BSDF"]
    col = nt.nodes.new("ShaderNodeVertexColor")
    col.layer_name = "Col"
    nt.links.new(col.outputs["Color"], b.inputs["Base Color"])
    mr = nt.nodes.new("ShaderNodeUVMap"); mr.uv_map = "Region"
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(mr.outputs["UV"], sep.inputs[0])
    nt.links.new(sep.outputs["X"], b.inputs["Metallic"])
    nt.links.new(sep.outputs["Y"], b.inputs["Roughness"])
    em = nt.nodes.new("ShaderNodeUVMap"); em.uv_map = "UVMap"
    sep2 = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(em.outputs["UV"], sep2.inputs[0])
    nt.links.new(col.outputs["Color"], b.inputs["Emission Color"])
    nt.links.new(sep2.outputs["X"], b.inputs["Emission Strength"])
    b.inputs["Specular IOR Level"].default_value = 0.45
    b.inputs["Coat Weight"].default_value = 0.08
    return mat


def glass_material():
    mat = bpy.data.materials.get("Glass")
    if mat:
        return mat
    mat = bpy.data.materials.new("Glass")
    mat.use_nodes = True
    b = mat.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (0.85, 0.95, 1.0, 1)
    b.inputs["Roughness"].default_value = 0.03
    b.inputs["Alpha"].default_value = 0.22
    b.inputs["Specular IOR Level"].default_value = 0.9
    mat.blend_method = "BLEND" if hasattr(mat, "blend_method") else None
    mat.surface_render_method = "BLENDED"
    return mat


def build(name, pieces, coll, weight_fns, subsurf=2):
    verts, faces, finfo = [], [], []
    for pc in pieces:
        o = len(verts)
        verts += [Vector(v) for v in pc.verts]
        faces += [tuple(i + o for i in f) for f in pc.faces]
        finfo += [pc] * len(pc.faces)
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    me.update()
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    me.shade_smooth()
    me.materials.append(costume_material())
    if any(p.glass for p in pieces):
        me.materials.append(glass_material())
    me.uv_layers.new(name="UVMap")
    me.uv_layers.new(name="Region")
    me.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
    uv0, uv1, col = me.uv_layers["UVMap"], me.uv_layers["Region"], me.color_attributes["Col"]
    for poly, pc in zip(me.polygons, finfo):
        poly.material_index = 1 if pc.glass else 0
        for li in poly.loop_indices:
            col.data[li].color = (*pc.color, 1.0)
            uv1.data[li].uv = (pc.metal, pc.rough)
            uv0.data[li].uv = (pc.emit, 0.0)
    ob = G.new_object(name, me, coll, subsurf=subsurf)
    # per-vertex skinning: each vertex takes the weights of the piece it belongs to
    vpiece = [None] * len(verts)
    for poly, pc in zip(me.polygons, finfo):
        for vi in poly.vertices:
            vpiece[vi] = pc
    groups = {}
    for v in me.vertices:
        pc = vpiece[v.index]
        fn = weight_fns[pc.weights] if pc.weights in weight_fns else weight_fns["bone"](pc.weights)
        for bone, w in fn(v.co).items():
            g = groups.get(bone) or ob.vertex_groups.get(bone) or ob.vertex_groups.new(name=bone)
            groups[bone] = g
            g.add([v.index], w, "REPLACE")
    return ob
