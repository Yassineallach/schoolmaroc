"""How open each place of the paper is to the sky: rays from its triangles against the whole figure."""
import multiprocessing
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from scipy.ndimage import gaussian_filter, map_coordinates

EVERY, RAYS, FAR = 4, 40, 85.0
APART = ("Eyes", "Brows", "Mouth")  # they lie on the skin and must not darken it
# Arms and cape move about, so they leave no shadow on what they hang beside.
GROUPS = [("Head", "Ears", "Eyes", "Brows", "Mouth", "Hair_"), ("Sleeves", "Cuffs", "Hands"), ("Cape", "Shoulder_Cloth", "Hood"), ("",)]
ALSO = {3: ("Hood", "Shoulder_Cloth"), 1: ("Hood", "Shoulder_Cloth")}


def group(name):
    return next(i for i, g in enumerate(GROUPS) if name.startswith(g))


def _look(job):
    p, n, kind, trees, seed = job
    rng = np.random.default_rng(seed)
    out = np.empty(len(p))
    z = rng.random((RAYS, 1)) ** 0.5
    a = 2 * np.pi * (np.arange(RAYS)[:, None] + rng.random((RAYS, 1))) / RAYS * 7
    local = np.concatenate([np.sqrt(1 - z * z) * np.cos(a), np.sqrt(1 - z * z) * np.sin(a), z], 1)
    for i, (q, m) in enumerate(zip(p, n)):
        tree = trees[kind[i]]
        x = np.cross(m, [0, 0, 1.0] if abs(m[2]) < .9 else [1.0, 0, 0])
        x /= np.linalg.norm(x)
        d = local @ np.array([x, np.cross(m, x), m])
        o = Vector(q + m * 0.6)
        light = 0.0
        for way in d:
            hit = tree.ray_cast(o, Vector(way), FAR)[3]
            light += 1.0 if hit is None else 0.55 * hit / FAR
        out[i] = light / RAYS
    return out


def openness(skin):
    trees = []
    for g in range(len(GROUPS)):
        p, f, k = [], [], 0
        for m in skin.parts:
            if m["name"] in APART or not (group(m["name"]) == g or m["name"].startswith(ALSO.get(g, ("-",)))):
                continue
            q = m["shape"].all()
            p.append(q)
            f += [[i + k for i in t] for t in m["shape"].f]
            k += len(q)
        trees.append(BVHTree.FromPolygons([Vector(q) for q in np.concatenate(p)], f))
    small = np.s_[EVERY // 2::EVERY, EVERY // 2::EVERY]
    face = skin.face[small]
    on = face >= 0
    at, nor = skin.at[small][on], skin.nor[face[on]]
    kind = np.array([group(n) for n in skin.owner])[face[on]]
    parts = np.array_split(np.arange(len(at)), 32)
    with multiprocessing.get_context("fork").Pool(4, _keep, (trees,)) as pool:
        v = np.concatenate(pool.starmap(_part, [(at[i], nor[i], kind[i], j) for j, i in enumerate(parts)]))
    a, w = np.zeros(on.shape), on.astype(float)
    a[on] = v
    # Soft inside one triangle's surroundings, and blind for the empty paper between the nets.
    a, w = gaussian_filter(a, 0.7), gaussian_filter(w, 0.7)
    a = np.where(w > 1e-3, a / np.maximum(w, 1e-3), 1)
    n = skin.size
    y, x = (np.mgrid[0:n, 0:n] - EVERY // 2) / EVERY
    return map_coordinates(a, [y, x], order=1, mode="nearest")


_trees = None


def _keep(trees):
    global _trees
    _trees = trees


def _part(p, n, kind, seed):
    return _look((p, n, kind, _trees, seed))
