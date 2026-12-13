"""Geometry helpers for the Wobbler character: all-quad lathe surfaces with pole-free caps.

A lathe is a stack of elliptical rings around a local +Z axis. Each open end is closed with a
quad grid (n x n, boundary 4n == segs) instead of a triangle fan, so subdivision stays smooth and
there are no poles: clean edge flow that subdivides into even, round surfaces.
"""
import math
import bmesh
import bpy
from mathutils import Matrix, Vector


def ring(t, r, sx=1.0, sy=1.0, ox=0.0, oy=0.0, tz=0.0, lobes=0, lobe_amp=0.0, lobe_ph=0.0, lobe_lift=0.0):
    """tz tilts the ring (z += tz * y). lobes / lobe_amp / lobe_lift modulate the radius and
    height around the ring (e.g. 3 lobes for a tricorn brim)."""
    return {"t": t, "r": r, "sx": sx, "sy": sy, "ox": ox, "oy": oy, "tz": tz,
            "lobes": lobes, "lobe_amp": lobe_amp, "lobe_ph": lobe_ph, "lobe_lift": lobe_lift}


def _ring_point(rg, ang, frac=1.0):
    r = rg["r"]
    z = rg["t"]
    if rg.get("lobes"):
        c = math.cos(rg["lobes"] * ang + rg["lobe_ph"])
        r *= 1 + rg["lobe_amp"] * c
        z += rg["lobe_lift"] * c * frac
    x = rg["ox"] + math.cos(ang) * r * rg["sx"] * frac
    y = rg["oy"] + math.sin(ang) * r * rg["sy"] * frac
    return Vector((x, y, z + rg.get("tz", 0.0) * (y - rg["oy"])))


def lathe(rings, segs=16, cap0=None, cap1=None):
    """Returns (verts, faces, params) in local space.

    rings: list of ring() dicts ordered along +Z.
    cap0 / cap1: None (open) or (dome_height, boundary_fraction) for the first / last ring.
    params[i] = (angle, axial t) per vertex, used for cylindrical UVs.
    """
    assert segs % 8 == 0, "segs must be a multiple of 8 for pole-free caps"
    verts, faces, params = [], [], []
    for rg in rings:
        for k in range(segs):
            a = 2.0 * math.pi * k / segs
            verts.append(_ring_point(rg, a))
            params.append((a, rg["t"]))
    for i in range(len(rings) - 1):
        a0, a1 = i * segs, (i + 1) * segs
        for k in range(segs):
            k1 = (k + 1) % segs
            faces.append((a0 + k, a0 + k1, a1 + k1, a1 + k))

    def add_cap(rg, ring_start, dome, frac, direction):
        n = segs // 4
        # walk the square boundary counter-clockwise starting at (+1, 0)
        walk = []
        i, j = n, n // 2
        steps = [(0, 1)] * (n // 2) + [(-1, 0)] * n + [(0, -1)] * n + [(1, 0)] * n + [(0, 1)] * (n // 2)
        for di, dj in steps:
            walk.append((i, j))
            i += di
            j += dj
        assert len(walk) == segs
        gid = {}
        for gi in range(n + 1):
            for gj in range(n + 1):
                u, v = -1 + 2 * gi / n, -1 + 2 * gj / n
                if (gi, gj) in walk:
                    k = walk.index((gi, gj))
                    ang = 2 * math.pi * k / segs
                    rho = frac
                    p = _ring_point(rg, ang, frac)
                else:
                    dx = u * math.sqrt(1 - v * v / 2)
                    dy = v * math.sqrt(1 - u * u / 2)
                    rho = frac * math.hypot(dx, dy)
                    ang = math.atan2(dy, dx) % (2 * math.pi)
                    p = Vector((rg["ox"] + dx * frac * rg["r"] * rg["sx"],
                                rg["oy"] + dy * frac * rg["r"] * rg["sy"], rg["t"]))
                    p.z += rg.get("tz", 0.0) * (p.y - rg["oy"])
                p.z += direction * dome * math.sqrt(max(0.0, 1 - rho * rho))
                gid[(gi, gj)] = len(verts)
                verts.append(p)
                params.append((ang, p.z))
        for k in range(segs):
            k1 = (k + 1) % segs
            faces.append((ring_start + k, ring_start + k1, gid[walk[k1]], gid[walk[k]]))
        for gi in range(n):
            for gj in range(n):
                faces.append((gid[(gi, gj)], gid[(gi + 1, gj)], gid[(gi + 1, gj + 1)], gid[(gi, gj + 1)]))

    if cap0:
        add_cap(rings[0], 0, cap0[0], cap0[1], -1.0)
    if cap1:
        add_cap(rings[-1], (len(rings) - 1) * segs, cap1[0], cap1[1], 1.0)
    return verts, faces, params


def frame(origin, z_dir, y_hint=Vector((0, 0, 1))):
    """Matrix whose local +Z points along z_dir, local +Y as close as possible to y_hint."""
    z = Vector(z_dir).normalized()
    y_hint = Vector(y_hint)
    if abs(z.dot(y_hint.normalized())) > 0.99:
        y_hint = Vector((0, -1, 0))
    x = y_hint.cross(z).normalized()
    y = z.cross(x).normalized()
    m = Matrix((x, y, z)).transposed().to_4x4()
    m.translation = Vector(origin)
    return m


def build_mesh(name, verts, faces, matrix=Matrix(), params=None, smooth=True):
    me = bpy.data.meshes.new(name)
    me.from_pydata([matrix @ v for v in verts], [], faces)
    me.update()
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    if smooth:
        me.shade_smooth()
    if params is not None:
        set_cyl_uv(me, params)
    return me


def set_cyl_uv(me, params, name="UVMap"):
    """Cylindrical UVs: u = angle / 2pi, v = axial position normalised; seams fixed per face."""
    uv = me.uv_layers.get(name) or me.uv_layers.new(name=name)
    ts = [p[1] for p in params]
    t0, t1 = min(ts), max(ts)
    for poly in me.polygons:
        us = [params[me.loops[li].vertex_index][0] / (2 * math.pi) for li in poly.loop_indices]
        if max(us) - min(us) > 0.5:
            us = [u + 1.0 if u < 0.5 else u for u in us]
        for li, u in zip(poly.loop_indices, us):
            vi = me.loops[li].vertex_index
            uv.data[li].uv = (u, (params[vi][1] - t0) / max(1e-6, t1 - t0))


def new_object(name, me, collection=None, subsurf=0):
    ob = bpy.data.objects.new(name, me)
    (collection or bpy.context.scene.collection).objects.link(ob)
    if subsurf:
        m = ob.modifiers.new("Subdivision", "SUBSURF")
        m.levels = subsurf
        m.render_levels = subsurf
        m.quality = 3
    return ob


def evaluated_copy(ob, name=None):
    """Mesh with all modifiers applied (in rest pose)."""
    dg = bpy.context.evaluated_depsgraph_get()
    ev = ob.evaluated_get(dg)
    me = bpy.data.meshes.new_from_object(ev, preserve_all_data_layers=True, depsgraph=dg)
    me.name = name or (ob.name + "_eval")
    return me
