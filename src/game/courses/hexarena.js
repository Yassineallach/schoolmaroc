import * as THREE from 'three';
import { R, WORLD_GROUPS } from '../physics.js';
import { stripeTex } from '../materials.js';

const SIZE = 1.62; // layout circumradius (includes a hairline gap)
const TILE_R = 1.56;

function hexHull(r, h) {
  const pts = [];
  for (let i = 0; i < 6; i++) {
    const a = (i / 6) * Math.PI * 2;
    pts.push(Math.sin(a) * r, h / 2, Math.cos(a) * r, Math.sin(a) * r, -h / 2, Math.cos(a) * r);
  }
  return new Float32Array(pts);
}

// Hexagon floors that crumble a moment after being stepped on. One instanced draw per layer.
export class HexArena {
  constructor(kit, { layers, rings = 6, colors, shake = 0.5 }) {
    this.kit = kit;
    this.layers = [];
    this.tiles = [];
    this.shake = shake;
    const world = kit.world;
    const geo = new THREE.CylinderGeometry(TILE_R, TILE_R * 0.92, 0.8, 6, 1);
    const hull = hexHull(TILE_R, 0.8);
    const coords = [];
    for (let q = -rings; q <= rings; q++)
      for (let r = Math.max(-rings, -q - rings); r <= Math.min(rings, -q + rings); r++) coords.push([q, r]);
    this.coords = coords;

    layers.forEach((y, li) => {
      const material = new THREE.MeshStandardMaterial({ roughness: 0.35, color: '#ffffff' });
      const inst = new THREE.InstancedMesh(geo, material, coords.length);
      inst.receiveShadow = true;
      inst.castShadow = false;
      const base = new THREE.Color(colors[li % colors.length]);
      const layer = { y, inst, tiles: [], base };
      const m = new THREE.Matrix4();
      coords.forEach(([q, r], i) => {
        const x = Math.sqrt(3) * SIZE * (q + r / 2);
        const z = 1.5 * SIZE * r;
        const ring = Math.max(Math.abs(q), Math.abs(r), Math.abs(-q - r));
        const col = base.clone().offsetHSL(0, 0, ((q * 7 + r * 3) % 3) * 0.03 - (ring % 2) * 0.05);
        m.makeTranslation(x, y, z);
        inst.setMatrixAt(i, m);
        inst.setColorAt(i, col);
        const desc = R.ColliderDesc.convexHull(hull).setTranslation(x, y, z).setFriction(0.8).setCollisionGroups(WORLD_GROUPS);
        const collider = world.createCollider(desc, kit.fixed);
        const tile = { layer: li, idx: i, x, y, z, q, r, ring, state: 'idle', t: 0, col, collider, neighbors: [] };
        kit.game.surfaces.set(collider.handle, { tile });
        layer.tiles.push(tile);
        this.tiles.push(tile);
      });
      // neighbours
      const key = (q, r) => `${q},${r}`;
      const map = new Map(layer.tiles.map((t) => [key(t.q, t.r), t]));
      for (const t of layer.tiles) {
        for (const [dq, dr] of [[1, 0], [-1, 0], [0, 1], [0, -1], [1, -1], [-1, 1]]) {
          const n = map.get(key(t.q + dq, t.r + dr));
          if (n) t.neighbors.push(n);
        }
      }
      inst.instanceColor.needsUpdate = true;
      kit.group.add(inst);
      this.layers.push(layer);
      // a soft rim ring under each layer edge for depth
      const rimR = Math.sqrt(3) * SIZE * rings + 1.6;
      const rim = new THREE.Mesh(new THREE.TorusGeometry(rimR, 0.35, 8, 48).rotateX(Math.PI / 2), new THREE.MeshStandardMaterial({ map: stripeTex(colors[li % colors.length], '#ffffff', 8, true), roughness: 0.4 }));
      rim.position.y = y - 0.3;
      kit.group.add(rim);
    });
    this.radius = Math.sqrt(3) * SIZE * rings + TILE_R;
    this.m = new THREE.Matrix4();
    this.c = new THREE.Color();
    this.white = new THREE.Color('#ffffff');
    this.dirty = new Set();
  }

  touch(tile) {
    if (tile.state !== 'idle') return;
    tile.state = 'shake';
    tile.t = 0;
    this.dirty.add(tile);
  }

  update(dt) {
    const m = this.m;
    for (const tile of this.dirty) {
      tile.t += dt;
      const layer = this.layers[tile.layer];
      let y = tile.y;
      let x = tile.x;
      if (tile.state === 'shake') {
        const k = Math.min(1, tile.t / this.shake);
        this.c.copy(tile.col).lerp(this.white, 0.35 + k * 0.5);
        layer.inst.setColorAt(tile.idx, this.c);
        layer.inst.instanceColor.needsUpdate = true;
        x += Math.sin(tile.t * 70) * 0.05;
        y -= k * 0.12;
        if (tile.t > this.shake) {
          tile.state = 'fall';
          tile.t = 0;
          tile.collider.setEnabled(false);
        }
      } else if (tile.state === 'fall') {
        y = tile.y - 0.12 - 7 * tile.t * tile.t;
        if (tile.t > 0.9) {
          tile.state = 'gone';
          this.dirty.delete(tile);
          m.makeScale(0, 0, 0);
          layer.inst.setMatrixAt(tile.idx, m);
          layer.inst.instanceMatrix.needsUpdate = true;
          continue;
        }
      }
      m.makeTranslation(x, y, tile.z);
      layer.inst.setMatrixAt(tile.idx, m);
      layer.inst.instanceMatrix.needsUpdate = true;
    }
  }

  layerAt(y) {
    let best = -1;
    let bd = Infinity;
    this.layers.forEach((l, i) => {
      const d = Math.abs(y - 0.85 - (l.y + 0.4));
      if (d < bd) {
        bd = d;
        best = i;
      }
    });
    return bd < 3 ? best : -1;
  }

  idleCount(layer) {
    return this.layers[layer].tiles.reduce((n, t) => n + (t.state === 'idle' ? 1 : 0), 0);
  }

  // AI helper: pick a nearby intact tile with intact neighbours.
  pickTarget(x, z, layer, caution) {
    if (layer < 0) return null;
    let best = null;
    let bs = -Infinity;
    for (const t of this.layers[layer].tiles) {
      if (t.state !== 'idle') continue;
      const d = Math.hypot(t.x - x, t.z - z);
      if (d < 1.2 || d > 7.5) continue;
      let ni = 0;
      for (const n of t.neighbors) if (n.state === 'idle') ni++;
      const s = ni * (0.6 + caution) - d * 0.25 - Math.hypot(t.x, t.z) * 0.08 * caution + Math.random() * 2.2;
      if (s > bs) {
        bs = s;
        best = t;
      }
    }
    if (!best) {
      // nothing close: head to the nearest intact tile anywhere on the layer
      let bd = Infinity;
      for (const t of this.layers[layer].tiles) {
        if (t.state !== 'idle') continue;
        const d = Math.hypot(t.x - x, t.z - z);
        if (d < bd) {
          bd = d;
          best = t;
        }
      }
    }
    return best;
  }

  randomIdleOnTop() {
    for (const l of this.layers) {
      const idle = l.tiles.filter((t) => t.state === 'idle');
      if (idle.length) return idle[Math.floor(Math.random() * idle.length)];
    }
    return null;
  }
}

// Shared bot behaviour on hex floors: keep moving between safe tiles, hop gaps.
export function hexBotThink(arena, b, dt, t, think) {
  const c = b.c;
  const p = c.pos;
  const layer = arena.layerAt(p.y);
  if (think) {
    b.retargetT = (b.retargetT ?? 0) - 0.1;
    const tgt = b.target;
    const bad = !tgt || tgt.state !== 'idle' || tgt.layer !== layer;
    const reached = tgt && Math.hypot(tgt.x - p.x, tgt.z - p.z) < 0.7;
    if (bad || reached || b.retargetT <= 0) {
      b.target = arena.pickTarget(p.x, p.z, layer, b.p.caution);
      b.retargetT = 0.8 + Math.random() * 1.5;
    }
    // hop when the floor ahead is gone
    if (c.grounded) {
      const v = c.vel;
      const hs = Math.hypot(v.x, v.z);
      if (hs > 1.5) {
        const ax = p.x + (v.x / hs) * 1.0;
        const az = p.z + (v.z / hs) * 1.0;
        if (!b.groundAt(ax, p.y - 0.85, az, 2) && Math.random() > b.p.mistake) b.jump();
      }
      // standing tile is crumbling: chance to hop forward
      if (c.groundInfo?.tile && c.groundInfo.tile.state === 'shake' && Math.random() < 0.15 * b.p.skill) b.jump();
    }
  }
  const tg = b.target;
  if (!tg) return { x: 0, z: 0 };
  const dx = tg.x - p.x;
  const dz = tg.z - p.z;
  const d = Math.hypot(dx, dz) || 1;
  const sp = 0.55 + b.p.speed * 0.35;
  return { x: (dx / d) * sp, z: (dz / d) * sp };
}

export function ringSpawns(n, y, radius) {
  const out = [];
  for (let i = 0; i < n; i++) {
    const ring = i < 12 ? 0 : 1;
    const k = ring ? n - 12 : Math.min(n, 12);
    const idx = ring ? i - 12 : i;
    const a = (idx / k) * Math.PI * 2 + ring * 0.2;
    const r = ring ? radius : radius * 0.55;
    out.push({ x: Math.cos(a) * r, y, z: Math.sin(a) * r, yaw: Math.atan2(-Math.cos(a), -Math.sin(a)) });
  }
  return out;
}
