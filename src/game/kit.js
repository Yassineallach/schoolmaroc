import * as THREE from 'three';
import { RoundedBoxGeometry } from 'three/addons/geometries/RoundedBoxGeometry.js';
import { R, WORLD_GROUPS, OBST_GROUPS } from './physics.js';
import { mat, stripeTex, checkerTex, padTex, arrowTex, makeTexture, roundRect, COURSE, shade } from './materials.js';

const _q = new THREE.Quaternion();
const _qi = new THREE.Quaternion();
const _v = new THREE.Vector3();
const _e = new THREE.Euler();

export function quatFromEuler(rx = 0, ry = 0, rz = 0) {
  return new THREE.Quaternion().setFromEuler(new THREE.Euler(rx, ry, rz));
}

function scaleUV(geo, su, sv) {
  const uv = geo.attributes.uv;
  if (!uv) return geo;
  for (let i = 0; i < uv.count; i++) uv.setXY(i, uv.getX(i) * su, uv.getY(i) * sv);
  return geo;
}

function rbox(w, h, d, r) {
  const rr = Math.min(r, w / 2 - 0.01, h / 2 - 0.01, d / 2 - 0.01);
  return new RoundedBoxGeometry(w, h, d, 2, Math.max(0.01, rr));
}

export class Kit {
  constructor(game) {
    this.game = game;
    this.world = game.world;
    this.group = new THREE.Group();
    game.scene.add(this.group);
    this.fixed = this.world.createRigidBody(R.RigidBodyDesc.fixed());
    this.movers = [];
    this.hazards = [];
    this.updaters = [];
    this.dynamics = [];
  }

  dispose() {
    this.game.scene.remove(this.group);
    this.group.traverse((o) => {
      if (o.isMesh || o.isInstancedMesh) {
        o.geometry.dispose();
      }
    });
  }

  addCollider(desc, body = this.fixed, surface = null) {
    desc.setCollisionGroups(body === this.fixed ? WORLD_GROUPS : OBST_GROUPS);
    const col = this.world.createCollider(desc, body);
    if (surface) this.game.surfaces.set(col.handle, surface);
    return col;
  }

  // Static rounded slab with a coloured skirt underneath: the basic floor piece.
  plat({ p, s, color = COURSE.floorA, color2 = COURSE.floorB, skirt = COURSE.edge, tex = 'pad', rot = null, surface = null, r = 0.35, cast = false, collide = true, texScale = 4 }) {
    const [w, h, d] = s;
    const g = new THREE.Group();
    g.position.set(...p);
    if (rot) g.rotation.set(...rot);
    let map = null;
    if (tex === 'pad') map = padTex(color2, color);
    else if (tex === 'stripe') map = stripeTex(color, color2, 4);
    else if (tex === 'diag') map = stripeTex(color, color2, 6, true);
    else if (tex === 'check') map = checkerTex(color, color2, 2);
    else if (tex === 'arrow') map = arrowTex(color, color2);
    const topH = Math.min(0.5, h);
    const topGeo = scaleUV(rbox(w, topH, d, r), w / texScale, d / texScale);
    const top = new THREE.Mesh(topGeo, map ? mat('#ffffff', { map, rough: 0.5 }) : mat(color, { rough: 0.5 }));
    top.position.y = h / 2 - topH / 2;
    top.receiveShadow = true;
    top.castShadow = cast;
    g.add(top);
    if (h > topH + 0.05) {
      const sk = new THREE.Mesh(rbox(w - 0.2, h - topH + 0.1, d - 0.2, r), mat(skirt, { rough: 0.45 }));
      sk.position.y = -topH / 2;
      sk.receiveShadow = true;
      g.add(sk);
    }
    this.group.add(g);
    let col = null;
    if (collide) {
      const desc = R.ColliderDesc.cuboid(w / 2, h / 2, d / 2).setTranslation(...p).setFriction(0.8);
      if (rot) desc.setRotation(quatFromEuler(...rot));
      col = this.addCollider(desc, this.fixed, surface);
    }
    return { mesh: g, collider: col };
  }

  cylPlat({ p, radius, h = 1, color = COURSE.floorA, color2 = COURSE.floorB, skirt = COURSE.edge, surface = null, segments = 32 }) {
    const g = new THREE.Group();
    g.position.set(...p);
    const top = new THREE.Mesh(new THREE.CylinderGeometry(radius, radius, 0.4, segments), mat('#ffffff', { map: stripeTex(color, color2, 8, true), rough: 0.5 }));
    top.position.y = h / 2 - 0.2;
    top.receiveShadow = true;
    g.add(top);
    const sk = new THREE.Mesh(new THREE.CylinderGeometry(radius - 0.15, radius - 0.4, h - 0.3, segments), mat(skirt));
    sk.position.y = -0.15;
    g.add(sk);
    this.group.add(g);
    const desc = R.ColliderDesc.cylinder(h / 2, radius).setTranslation(...p);
    const col = this.addCollider(desc, this.fixed, surface);
    return { mesh: g, collider: col };
  }

  // Invisible or simple static collider (walls, rails)
  wall({ p, s, color = COURSE.blue, rot = null, visible = true, r = 0.25 }) {
    if (visible) {
      const m = new THREE.Mesh(rbox(s[0], s[1], s[2], r), mat(color));
      m.position.set(...p);
      if (rot) m.rotation.set(...rot);
      m.castShadow = true;
      m.receiveShadow = true;
      this.group.add(m);
    }
    const desc = R.ColliderDesc.cuboid(s[0] / 2, s[1] / 2, s[2] / 2).setTranslation(...p);
    if (rot) desc.setRotation(quatFromEuler(...rot));
    return this.addCollider(desc);
  }

  // Kinematic obstacle. motion(t) -> { p: Vector3, q: Quaternion }
  mover({ object, colliders, motion, hit = null, surface = null, hazard = null }) {
    const pose = motion(0);
    const bd = R.RigidBodyDesc.kinematicPositionBased().setTranslation(pose.p.x, pose.p.y, pose.p.z).setRotation(pose.q);
    const body = this.world.createRigidBody(bd);
    const cols = [];
    for (const c of colliders) {
      let desc;
      if (c.shape === 'box') desc = R.ColliderDesc.cuboid(c.s[0] / 2, c.s[1] / 2, c.s[2] / 2);
      else if (c.shape === 'cyl') desc = R.ColliderDesc.cylinder(c.h / 2, c.r);
      else if (c.shape === 'ball') desc = R.ColliderDesc.ball(c.r);
      else if (c.shape === 'capsule') desc = R.ColliderDesc.capsule(c.h / 2, c.r);
      if (c.p) desc.setTranslation(...c.p);
      if (c.rot) desc.setRotation(quatFromEuler(...c.rot));
      desc.setFriction(0.6);
      if (hit && c.hit !== false) desc.setActiveEvents(R.ActiveEvents.COLLISION_EVENTS);
      const col = this.addCollider(desc, body, c.surface || surface);
      cols.push(col);
      if (hit && c.hit !== false) this.game.hitters.set(col.handle, { body, ...hit });
    }
    object.position.copy(pose.p);
    object.quaternion.copy(pose.q);
    this.group.add(object);
    const mv = { body, object, motion, colliders: cols };
    this.movers.push(mv);
    if (hazard) this.addHazard({ ...hazard, motion });
    return mv;
  }

  // Hazards are used only by the AI to predict where obstacles will be.
  addHazard({ motion, boxes, jumpable = false, noJump = false, center, radius = 15 }) {
    const hz = {
      jumpable,
      noJump,
      radius,
      center: center || (() => motion(0).p),
      occupies(x, y, z, t, margin = 0.5) {
        const pose = motion(t);
        _qi.copy(pose.q).invert();
        _v.set(x - pose.p.x, y - pose.p.y, z - pose.p.z).applyQuaternion(_qi);
        for (const b of boxes) {
          if (
            Math.abs(_v.x - b.c[0]) < b.h[0] + margin &&
            Math.abs(_v.y - b.c[1]) < b.h[1] + 0.85 &&
            Math.abs(_v.z - b.c[2]) < b.h[2] + margin
          )
            return true;
        }
        return false;
      },
    };
    this.hazards.push(hz);
    return hz;
  }

  update(t, dt) {
    const tn = t + dt;
    for (const m of this.movers) {
      const pose = m.motion(tn);
      m.body.setNextKinematicTranslation(pose.p);
      m.body.setNextKinematicRotation(pose.q);
    }
    for (const u of this.updaters) u(t, dt);
  }

  sync() {
    for (const m of this.movers) {
      const p = m.body.translation();
      const q = m.body.rotation();
      m.object.position.set(p.x, p.y, p.z);
      m.object.quaternion.set(q.x, q.y, q.z, q.w);
    }
    for (const d of this.dynamics) {
      const p = d.body.translation();
      const q = d.body.rotation();
      d.object.position.set(p.x, p.y, p.z);
      d.object.quaternion.set(q.x, q.y, q.z, q.w);
    }
  }

  // ---------- reusable obstacles ----------

  // Horizontal bar rotating around a vertical pole. Low bars can be jumped.
  sweeper({ center, length = 10, height = 0.6, speed = 1.5, phase = 0, arms = 2, barR = 0.38, color = COURSE.red, poleColor = COURSE.pole, power = 11, jumpable = true, noJump = false, poleH = 2.4, pole = true }) {
    const g = new THREE.Group();
    const barM = mat('#ffffff', { map: stripeTex(color, '#ffffff', 8, true), rough: 0.35 });
    const colliders = [];
    const boxes = [];
    for (let i = 0; i < arms; i++) {
      const a = (i / arms) * Math.PI;
      const bar = new THREE.Mesh(new THREE.CapsuleGeometry(barR, length * 2 - barR * 2, 6, 14), barM);
      bar.rotation.set(0, a, Math.PI / 2);
      bar.position.y = height;
      bar.castShadow = true;
      g.add(bar);
      colliders.push({ shape: 'capsule', r: barR, h: length * 2 - barR * 2, p: [0, height, 0], rot: [0, a, Math.PI / 2] });
      // Hazard box in the bar's local frame
      const ca = Math.cos(a);
      const sa = Math.sin(a);
      boxes.push({ c: [0, height, 0], h: [Math.abs(ca) * length + barR, barR, Math.abs(sa) * length + barR], a });
    }
    if (pole) {
      const pm = new THREE.Mesh(new THREE.CylinderGeometry(0.7, 0.85, poleH, 20), mat(poleColor));
      pm.position.y = poleH / 2;
      pm.castShadow = true;
      g.add(pm);
      const cap = new THREE.Mesh(new THREE.SphereGeometry(0.75, 20, 12), mat(color));
      cap.position.y = poleH;
      g.add(cap);
      colliders.push({ shape: 'cyl', r: 0.8, h: poleH, p: [0, poleH / 2, 0], hit: false });
    }
    const base = new THREE.Vector3(...center);
    const angleAt = (t) => (typeof speed === 'function' ? speed(t) : speed * t) + phase;
    const motion = (t) => ({ p: base, q: new THREE.Quaternion().setFromAxisAngle(new THREE.Vector3(0, 1, 0), angleAt(t)) });
    const mv = this.mover({ object: g, colliders, motion, hit: { power, up: 0.55 } });
    // hazard: approximate each arm as a thin box in rotating frame
    this.addHazard({
      motion,
      boxes: boxes.map((b) => {
        // For arms at angle a in local frame, express as axis-aligned box only when a is 0 or pi/2
        return b.a === 0 ? { c: b.c, h: [length + barR, barR, barR] } : { c: b.c, h: [barR, barR, length + barR] };
      }),
      jumpable,
      noJump,
      center: () => base,
      radius: length + 2,
    });
    if (pole) this.addHazard({ motion: () => ({ p: base, q: new THREE.Quaternion() }), boxes: [{ c: [0, poleH / 2, 0], h: [0.9, poleH / 2, 0.9] }], center: () => base, radius: 3 });
    return mv;
  }

  // Pendulum swinging around a horizontal axis
  pendulum({ pivot, length = 10, ballR = 1.6, amp = 0.9, speed = 1.6, phase = 0, axis = 'z', color = COURSE.purple, power = 14 }) {
    const g = new THREE.Group();
    const rod = new THREE.Mesh(new THREE.CylinderGeometry(0.12, 0.12, length, 8), mat('#d8d8e8', { metal: 0.5, rough: 0.3 }));
    rod.position.y = -length / 2;
    g.add(rod);
    const ball = new THREE.Mesh(new THREE.SphereGeometry(ballR, 28, 18), mat('#ffffff', { map: stripeTex(color, '#ffffff', 6), rough: 0.3 }));
    ball.position.y = -length;
    ball.castShadow = true;
    g.add(ball);
    const hub = new THREE.Mesh(new THREE.SphereGeometry(0.4, 12, 8), mat(COURSE.yellow));
    g.add(hub);
    const base = new THREE.Vector3(...pivot);
    const ax = axis === 'z' ? new THREE.Vector3(0, 0, 1) : new THREE.Vector3(1, 0, 0);
    const motion = (t) => ({ p: base, q: new THREE.Quaternion().setFromAxisAngle(ax, Math.sin(t * speed + phase) * amp) });
    const mv = this.mover({ object: g, colliders: [{ shape: 'ball', r: ballR, p: [0, -length, 0] }], motion, hit: { power, up: 0.5 } });
    this.addHazard({ motion, boxes: [{ c: [0, -length, 0], h: [ballR, ballR, ballR] }], center: () => base, radius: length + 4 });
    // support frame
    const frameM = mat(COURSE.blue);
    const span = length * Math.sin(amp) + ballR + 1.2;
    for (const s of [-1, 1]) {
      const leg = new THREE.Mesh(new THREE.CylinderGeometry(0.35, 0.45, base.y + 4, 10), frameM);
      if (axis === 'z') leg.position.set(base.x + s * span, base.y / 2 - 2, base.z);
      else leg.position.set(base.x, base.y / 2 - 2, base.z + s * span);
      this.group.add(leg);
    }
    const beam = new THREE.Mesh(new THREE.CapsuleGeometry(0.4, span * 2, 4, 10), frameM);
    beam.position.copy(base);
    if (axis === 'z') beam.rotation.z = Math.PI / 2;
    else beam.rotation.x = Math.PI / 2;
    this.group.add(beam);
    return mv;
  }

  // Hammer spinning around a horizontal axis (windmill style)
  hammer({ pivot, arm = 5, speed = 2, phase = 0, axis = 'z', color = COURSE.orange, power = 15 }) {
    const g = new THREE.Group();
    const armM = mat('#e7e9f5', { metal: 0.3, rough: 0.3 });
    const a = new THREE.Mesh(new THREE.CylinderGeometry(0.22, 0.22, arm, 10), armM);
    a.position.y = -arm / 2;
    g.add(a);
    const headLen = axis === 'z' ? [2.6, 1.8, 1.8] : [1.8, 1.8, 2.6];
    const head = new THREE.Mesh(new THREE.CylinderGeometry(0.95, 0.95, 2.6, 20), mat('#ffffff', { map: stripeTex(color, '#ffffff', 4), rough: 0.35 }));
    head.position.y = -arm;
    head.rotation.set(axis === 'z' ? Math.PI / 2 : 0, 0, axis === 'z' ? 0 : Math.PI / 2);
    head.castShadow = true;
    g.add(head);
    const hub = new THREE.Mesh(new THREE.CylinderGeometry(0.6, 0.6, 0.8, 16), mat(COURSE.yellow));
    hub.rotation.set(axis === 'z' ? Math.PI / 2 : 0, 0, axis === 'z' ? 0 : Math.PI / 2);
    g.add(hub);
    const base = new THREE.Vector3(...pivot);
    const ax = axis === 'z' ? new THREE.Vector3(0, 0, 1) : new THREE.Vector3(1, 0, 0);
    const motion = (t) => ({ p: base, q: new THREE.Quaternion().setFromAxisAngle(ax, t * speed + phase) });
    const mv = this.mover({
      object: g,
      colliders: [{ shape: 'cyl', r: 0.95, h: 2.6, p: [0, -arm, 0], rot: [axis === 'z' ? Math.PI / 2 : 0, 0, axis === 'z' ? 0 : Math.PI / 2] }],
      motion,
      hit: { power, up: 0.6 },
    });
    this.addHazard({ motion, boxes: [{ c: [0, -arm, 0], h: [headLen[0] / 2 + 0.3, 1.1, headLen[2] / 2 + 0.3] }], center: () => base, radius: arm + 5 });
    // stand
    const post = new THREE.Mesh(new THREE.CylinderGeometry(0.3, 0.4, base.y + 3, 10), mat(COURSE.blue));
    if (axis === 'z') post.position.set(base.x, base.y / 2 - 1.5, base.z - 1.6);
    else post.position.set(base.x - 1.6, base.y / 2 - 1.5, base.z);
    this.group.add(post);
    return mv;
  }

  bouncePad({ p, s = [4, 4], power = 17, push = [0, 0], color = COURSE.mint }) {
    const g = new THREE.Group();
    g.position.set(...p);
    const base = new THREE.Mesh(rbox(s[0], 0.5, s[1], 0.2), mat('#5b5f86'));
    base.position.y = -0.15;
    g.add(base);
    const pad = new THREE.Mesh(rbox(s[0] - 0.4, 0.3, s[1] - 0.4, 0.14), mat(color, { emissive: color, emissiveIntensity: 0.25, rough: 0.3 }));
    pad.position.y = 0.15;
    g.add(pad);
    const ring = new THREE.Mesh(new THREE.TorusGeometry(Math.min(s[0], s[1]) * 0.28, 0.08, 6, 24).rotateX(Math.PI / 2), mat('#ffffff', { emissive: '#ffffff', emissiveIntensity: 0.4 }));
    ring.position.y = 0.32;
    g.add(ring);
    this.group.add(g);
    this.updaters.push((t) => {
      const k = 1 + Math.sin(t * 8) * 0.06;
      pad.scale.set(1, k, 1);
      ring.scale.setScalar(1 + ((t * 0.8) % 1) * 0.6);
      ring.material.opacity = 1 - ((t * 0.8) % 1);
    });
    const desc = R.ColliderDesc.cuboid(s[0] / 2, 0.3, s[1] / 2).setTranslation(p[0], p[1], p[2]);
    return this.addCollider(desc, this.fixed, { bounce: power, push });
  }

  conveyor({ p, s, dir = [0, 1], speed = 4, color = COURSE.blue }) {
    const [w, h, d] = s;
    const tex = arrowTex(color, shade(color, 0.18)).clone();
    tex.needsUpdate = true;
    tex.wrapS = tex.wrapT = THREE.RepeatWrapping;
    const geo = rbox(w, h, d, 0.25);
    const along = Math.abs(dir[1]) > 0.5;
    scaleUV(geo, w / 3, d / 3);
    const top = new THREE.Mesh(geo, new THREE.MeshStandardMaterial({ map: tex, roughness: 0.6 }));
    top.position.set(...p);
    top.receiveShadow = true;
    if (!along) tex.rotation = (Math.PI / 2) * Math.sign(dir[0]);
    else if (dir[1] > 0) tex.rotation = Math.PI;
    tex.center.set(0.5, 0.5);
    this.group.add(top);
    this.updaters.push((t, dt) => {
      tex.offset.y -= (speed / 3) * dt;
    });
    const desc = R.ColliderDesc.cuboid(w / 2, h / 2, d / 2).setTranslation(...p);
    return this.addCollider(desc, this.fixed, { conveyor: [dir[0] * speed, dir[1] * speed] });
  }

  // ---------- decoration ----------

  arch({ p, width = 14, color = COURSE.blue, color2 = '#ffffff', label = null, rotY = 0, checker = false }) {
    const g = new THREE.Group();
    g.position.set(...p);
    g.rotation.y = rotY;
    const r = width / 2;
    const tex = checker ? checkerTex('#222', '#fff', 6) : stripeTex(color, color2, 10);
    const arc = new THREE.Mesh(new THREE.TorusGeometry(r, 0.75, 12, 40, Math.PI), mat('#ffffff', { map: tex, rough: 0.35 }));
    arc.castShadow = true;
    g.add(arc);
    if (label) {
      const c = document.createElement('canvas');
      c.width = 512;
      c.height = 128;
      const x = c.getContext('2d');
      x.fillStyle = color;
      roundRect(x, 4, 4, 504, 120, 40);
      x.fill();
      x.strokeStyle = '#ffffff';
      x.lineWidth = 8;
      x.stroke();
      x.fillStyle = '#ffffff';
      x.font = '900 78px "Titan One", sans-serif';
      x.textAlign = 'center';
      x.textBaseline = 'middle';
      x.fillText(label, 256, 68);
      const t = makeTexture(c);
      const sign = new THREE.Mesh(new THREE.PlaneGeometry(7, 1.75), new THREE.MeshBasicMaterial({ map: t, transparent: true, side: THREE.DoubleSide }));
      sign.position.y = r + 0.2;
      g.add(sign);
    }
    this.group.add(g);
    return g;
  }

  finishStrip({ p, width = 20 }) {
    const m = new THREE.Mesh(new THREE.PlaneGeometry(width, 1.6), mat('#ffffff', { map: checkerTex('#222', '#fff', 8), rough: 0.6 }));
    m.material.map.repeat.set(width / 3, 0.5);
    m.rotation.x = -Math.PI / 2;
    m.position.set(p[0], p[1] + 0.02, p[2]);
    this.group.add(m);
  }

  bunting({ from, to, sag = 1.5, colors = ['#ff6fae', '#ffd23f', '#4cc9f0', '#3ccf7a', '#8b5cf6'] }) {
    const a = new THREE.Vector3(...from);
    const b = new THREE.Vector3(...to);
    const n = Math.max(4, Math.floor(a.distanceTo(b) / 1.3));
    const geo = new THREE.ConeGeometry(0.35, 0.8, 3);
    geo.rotateX(Math.PI);
    for (let i = 0; i <= n; i++) {
      const t = i / n;
      const p = a.clone().lerp(b, t);
      p.y -= Math.sin(t * Math.PI) * sag;
      const f = new THREE.Mesh(geo, mat(colors[i % colors.length], { rough: 0.7 }));
      f.position.copy(p);
      f.position.y -= 0.4;
      f.rotation.y = Math.atan2(b.x - a.x, b.z - a.z);
      this.group.add(f);
    }
    for (const p of [a, b]) {
      const pole = new THREE.Mesh(new THREE.CylinderGeometry(0.12, 0.12, p.y + 2, 8), mat('#ffffff'));
      pole.position.set(p.x, p.y / 2 - 1, p.z);
      this.group.add(pole);
      const knob = new THREE.Mesh(new THREE.SphereGeometry(0.25, 8, 6), mat(COURSE.yellow));
      knob.position.copy(p);
      this.group.add(knob);
    }
  }

  // Tall striped support pillar under a platform, reaching into the sea.
  pillar({ p, r = 1.2, top = 0, bottom = -16, color = COURSE.edge }) {
    const h = top - bottom;
    const m = new THREE.Mesh(new THREE.CylinderGeometry(r, r * 1.15, h, 16), mat('#ffffff', { map: stripeTex(color, shade(color, 0.2), 6), rough: 0.5 }));
    m.material.map.repeat?.set(1, h / 6);
    m.position.set(p[0], bottom + h / 2, p[2]);
    this.group.add(m);
  }

  balloon({ p, color = '#ff6fae' }) {
    const g = new THREE.Group();
    const b = new THREE.Mesh(new THREE.SphereGeometry(1, 16, 12), mat(color, { rough: 0.2 }));
    b.scale.set(1, 1.2, 1);
    g.add(b);
    const str = new THREE.Mesh(new THREE.CylinderGeometry(0.02, 0.02, 4, 4), mat('#ffffff'));
    str.position.y = -3.1;
    g.add(str);
    g.position.set(...p);
    this.group.add(g);
    const base = p[1];
    const ph = Math.random() * 6;
    this.updaters.push((t) => {
      g.position.y = base + Math.sin(t * 1.2 + ph) * 0.4;
      g.rotation.z = Math.sin(t * 0.9 + ph) * 0.08;
    });
  }

  // Decorative crowd stand: blocky bleachers with bobbing spectator blobs (one instanced draw).
  bleachers({ p, rotY = 0, width = 16 }) {
    const g = new THREE.Group();
    g.position.set(...p);
    g.rotation.y = rotY;
    for (let i = 0; i < 3; i++) {
      const step = new THREE.Mesh(rbox(width, 1, 2, 0.2), mat(i % 2 ? COURSE.purple : COURSE.blue));
      step.position.set(0, i * 1, -i * 2);
      g.add(step);
    }
    const n = Math.floor(width / 1.3) * 3;
    const geo = new THREE.CapsuleGeometry(0.4, 0.5, 4, 8);
    const inst = new THREE.InstancedMesh(geo, new THREE.MeshStandardMaterial({ roughness: 0.35 }), n);
    const cols = ['#ff6fae', '#ffd23f', '#4cc9f0', '#3ccf7a', '#8b5cf6', '#ff8c42', '#ffffff'].map((c) => new THREE.Color(c));
    const m4 = new THREE.Matrix4();
    const seats = [];
    let k = 0;
    for (let row = 0; row < 3; row++)
      for (let i = 0; i < n / 3; i++) {
        const x = -width / 2 + 0.8 + i * 1.3;
        seats.push([x, row * 1 + 1.05, -row * 2, Math.random() * 6]);
        inst.setColorAt(k, cols[k % cols.length]);
        k++;
      }
    g.add(inst);
    this.group.add(g);
    this.updaters.push((t) => {
      for (let i = 0; i < seats.length; i++) {
        const s = seats[i];
        m4.makeTranslation(s[0], s[1] + Math.abs(Math.sin(t * 5 + s[3])) * 0.35, s[2]);
        inst.setMatrixAt(i, m4);
      }
      inst.instanceMatrix.needsUpdate = true;
    });
  }
}
