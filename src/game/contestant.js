import * as THREE from 'three';
import { R, CHAR_GROUPS, PROBE_ALL, PROBE_NO_CHARS } from './physics.js';
import { BeanModel } from './bean.js';

export const RUN_SPEED = 8.2;
export const JUMP_V = 10.8;
const DIVE_SPEED = 11;
const DIVE_UP = 4.8;
const GROUND_ACC = 50;
const GROUND_DEC = 42;
const AIR_ACC = 15;

const DOWN = { x: 0, y: -1, z: 0 };
const IDENT = { x: 0, y: 0, z: 0, w: 1 };
const _q = new THREE.Quaternion();
const _q2 = new THREE.Quaternion();
const _e = new THREE.Euler();
const UP = new THREE.Vector3(0, 1, 0);

function moveTowards(cx, cz, tx, tz, maxDelta) {
  const dx = tx - cx;
  const dz = tz - cz;
  const d = Math.hypot(dx, dz);
  if (d <= maxDelta || d < 1e-6) return [tx, tz];
  return [cx + (dx / d) * maxDelta, cz + (dz / d) * maxDelta];
}

function angleLerp(a, b, t) {
  let d = b - a;
  while (d > Math.PI) d -= Math.PI * 2;
  while (d < -Math.PI) d += Math.PI * 2;
  return a + d * t;
}

export class Contestant {
  constructor(game, { id, name, isPlayer = false, look }) {
    this.game = game;
    this.id = id;
    this.name = name;
    this.isPlayer = isPlayer;
    this.look = look;
    this.model = new BeanModel(look);
    this.input = { x: 0, z: 0, jump: false, dive: false, grab: false };
    this.speedMul = 1;
    this.ai = null;
    this.body = null;
    this.status = 'active';
    this.resetState();
  }

  resetState() {
    this.state = 'normal';
    this.stateT = 0;
    this.grounded = false;
    this.wasGrounded = false;
    this.coyote = 0;
    this.jumpBuffer = 0;
    this.canDive = true;
    this.diveGroundT = 0;
    this.yaw = 0;
    this.groundVel = { x: 0, y: 0, z: 0 };
    this.groundCollider = null;
    this.groundInfo = null;
    this.groundY = 0;
    this.prevVy = 0;
    this.grabTarget = null;
    this.grabbedBy = null;
    this.grabT = 0;
    this.grabCooldown = 0;
    this.bounceCd = 0;
    this.recoverT = 0;
    this.recoverFrom = new THREE.Quaternion();
    this.lastDiveEdge = false;
    this.celebrate = false;
    this.sad = false;
    this.finishTime = 0;
    this.placement = 0;
    this.fallT = 0;
    this.hidden = false;
    this.airT = 0;
  }

  attach(world, pos, yaw = 0) {
    this.world = world;
    const bd = R.RigidBodyDesc.dynamic()
      .setTranslation(pos.x, pos.y, pos.z)
      .lockRotations()
      .setCcdEnabled(true)
      .setLinearDamping(0.05)
      .setAngularDamping(1.2);
    this.body = world.createRigidBody(bd);
    const cd = R.ColliderDesc.capsule(0.4, 0.45)
      .setFriction(0)
      .setFrictionCombineRule(R.CoefficientCombineRule.Min)
      .setRestitution(0.05)
      .setDensity(1.2)
      .setCollisionGroups(CHAR_GROUPS)
      .setActiveEvents(R.ActiveEvents.COLLISION_EVENTS);
    this.collider = world.createCollider(cd, this.body);
    this.game.charByCollider.set(this.collider.handle, this);
    this.probe = new R.Ball(0.36);
    this.resetState();
    this.yaw = yaw;
    this.model.root.visible = true;
    this.model.blob.visible = true;
    this.model.root.position.set(pos.x, pos.y, pos.z);
    this.model.root.quaternion.setFromAxisAngle(UP, yaw);
  }

  detach() {
    if (this.body && this.world) {
      this.game.charByCollider.delete(this.collider.handle);
      this.world.removeRigidBody(this.body);
    }
    this.body = null;
    this.collider = null;
  }

  hide() {
    this.hidden = true;
    this.model.root.visible = false;
    this.model.blob.visible = false;
    if (this.body) {
      this.releaseGrab();
      if (this.grabbedBy) this.grabbedBy.releaseGrab();
      this.detach();
    }
  }

  get pos() {
    return this.body ? this.body.translation() : this.model.root.position;
  }

  get vel() {
    return this.body ? this.body.linvel() : { x: 0, y: 0, z: 0 };
  }

  facing() {
    return { x: Math.sin(this.yaw), z: Math.cos(this.yaw) };
  }

  respawn(pos, yaw) {
    if (!this.body) return;
    if (this.state === 'tumble') this.endTumble(true);
    this.releaseGrab();
    if (this.grabbedBy) this.grabbedBy.releaseGrab();
    this.body.setTranslation(pos, true);
    this.body.setLinvel({ x: 0, y: 0, z: 0 }, true);
    this.state = 'normal';
    this.stateT = 0;
    this.yaw = yaw;
    this.recoverT = 0;
    this.model.root.quaternion.setFromAxisAngle(UP, yaw);
    this.model.kick(1.2);
    this.game.fx?.poof(pos);
  }

  releaseGrab() {
    if (this.grabTarget) {
      this.grabTarget.grabbedBy = null;
      this.grabTarget = null;
      this.grabCooldown = 0.6;
    }
  }

  // Strong hits make the contestant tumble with free rotation; light hits only stun.
  knock(dv, strong = true) {
    if (!this.body) return;
    if (this.state === 'tumble' && this.stateT < 0.25) return;
    this.releaseGrab();
    if (this.grabbedBy) this.grabbedBy.releaseGrab();
    const v = this.body.linvel();
    this.body.setLinvel({ x: v.x * 0.25 + dv.x, y: Math.max(v.y * 0.3, 0) + dv.y, z: v.z * 0.25 + dv.z }, true);
    if (strong) {
      this.state = 'tumble';
      this.stateT = 0;
      this.body.lockRotations(false, true);
      const h = Math.hypot(dv.x, dv.z) || 1;
      const spin = 5 + Math.random() * 6;
      this.body.setAngvel({ x: (-dv.z / h) * spin, y: (Math.random() - 0.5) * 6, z: (dv.x / h) * spin }, true);
      this.collider.setFriction(0.6);
      this.collider.setRestitution(0.35);
    } else if (this.state !== 'tumble') {
      this.state = 'stun';
      this.stateT = 0;
    }
    this.model.kick(-2.5);
    this.game.audio?.play('hit', this.pos);
  }

  endTumble(instant = false) {
    const rot = this.body.rotation();
    this.recoverFrom.set(rot.x, rot.y, rot.z, rot.w);
    this.body.setRotation(IDENT, true);
    this.body.setAngvel({ x: 0, y: 0, z: 0 }, true);
    this.body.lockRotations(true, true);
    this.collider.setFriction(0);
    this.collider.setRestitution(0.05);
    // Pop the body up so the upright capsule does not start inside the floor.
    const p = this.body.translation();
    this.body.setTranslation({ x: p.x, y: p.y + 0.35, z: p.z }, true);
    this.recoverT = instant ? 0 : 0.35;
    // Face roughly the way we were tumbling
    _q.copy(this.recoverFrom);
    _e.setFromQuaternion(_q, 'YXZ');
    this.yaw = _e.y;
    this.state = 'getup';
    this.stateT = 0;
  }

  probeGround() {
    const p = this.body.translation();
    const hit = this.world.castShape(p, IDENT, DOWN, this.probe, 0, 0.75, true, undefined, PROBE_ALL, undefined, this.body);
    this.groundCollider = null;
    this.groundInfo = null;
    this.groundVel.x = this.groundVel.y = this.groundVel.z = 0;
    let grounded = false;
    if (hit) {
      const toi = hit.time_of_impact;
      const n = hit.normal1;
      if (toi < 0.56 && (n.y > 0.45 || toi === 0)) {
        grounded = true;
        this.groundY = p.y - 0.85 - Math.max(0, toi - 0.49);
        const col = hit.collider;
        this.groundCollider = col;
        this.groundInfo = this.game.surfaces.get(col.handle) || null;
        const other = this.game.charByCollider.get(col.handle);
        if (other && other.body) {
          const ov = other.body.linvel();
          this.groundVel.x = ov.x;
          this.groundVel.z = ov.z;
        } else {
          const pb = col.parent();
          if (pb && !pb.isFixed()) {
            const gv = pb.velocityAtPoint(hit.witness1);
            this.groundVel.x = gv.x;
            this.groundVel.y = gv.y;
            this.groundVel.z = gv.z;
          }
        }
        const info = this.groundInfo;
        if (info && info.conveyor) {
          this.groundVel.x += info.conveyor[0];
          this.groundVel.z += info.conveyor[1];
        }
      }
    }
    return grounded;
  }

  fixedUpdate(dt) {
    if (!this.body) return;
    const b = this.body;
    const v = b.linvel();
    this.stateT += dt;
    this.grabCooldown -= dt;
    this.bounceCd -= dt;
    this.jumpBuffer -= dt;
    this.coyote -= dt;
    if (this.recoverT > 0) this.recoverT -= dt;

    this.wasGrounded = this.grounded;
    this.grounded = this.probeGround();
    if (this.grounded) {
      this.coyote = 0.12;
      this.canDive = true;
      this.airT = 0;
    } else this.airT += dt;

    const info = this.groundInfo;
    if (this.grounded && info && info.tile) this.game.round?.onTileTouched(info.tile, this);

    // landing
    if (this.grounded && !this.wasGrounded && this.prevVy < -6.5) {
      const k = Math.min(1, -this.prevVy / 22);
      this.model.kick(-3.2 * k);
      if (k > 0.45) {
        this.game.audio?.play('land', this.pos);
        this.game.fx?.dust(this.pos, this.groundY);
      }
    }

    const inp = this.input;
    if (inp.jump) {
      this.jumpBuffer = 0.13;
      inp.jump = false;
    }
    const diveEdge = inp.dive;
    inp.dive = false;

    let mx = inp.x;
    let mz = inp.z;
    const ml = Math.hypot(mx, mz);
    if (ml > 1) {
      mx /= ml;
      mz /= ml;
    }
    const moving = ml > 0.08;

    let vx = v.x;
    let vy = v.y;
    let vz = v.z;
    const gv = this.grounded ? this.groundVel : { x: 0, y: 0, z: 0 };

    // bounce pads
    if (this.grounded && info && info.bounce && this.bounceCd <= 0 && this.state !== 'tumble') {
      vy = info.bounce;
      if (info.push) {
        vx += info.push[0];
        vz += info.push[1];
      }
      this.bounceCd = 0.35;
      this.grounded = false;
      this.coyote = 0;
      this.model.kick(3.5);
      this.game.audio?.play('bounce', this.pos);
      if (this.state === 'dive' || this.state === 'getup') this.state = 'normal';
    }

    let maxSpeed = RUN_SPEED * this.speedMul;
    if (this.grabTarget) maxSpeed *= 0.55;
    if (this.grabbedBy) maxSpeed *= 0.4;
    const slip = info && info.slip ? info.slip : 1;

    switch (this.state) {
      case 'normal': {
        let rx = vx - gv.x;
        let rz = vz - gv.z;
        if (this.grounded) {
          const acc = (moving ? GROUND_ACC : GROUND_DEC) * slip;
          [rx, rz] = moveTowards(rx, rz, mx * maxSpeed, mz * maxSpeed, acc * dt);
        } else if (moving) {
          // Air control: steer, but do not bleed momentum gained from bounces.
          const sp = Math.hypot(rx, rz);
          const cap = Math.max(maxSpeed, sp);
          [rx, rz] = moveTowards(rx, rz, mx * cap, mz * cap, AIR_ACC * dt);
        }
        vx = rx + gv.x;
        vz = rz + gv.z;
        if (this.jumpBuffer > 0 && (this.grounded || this.coyote > 0) && !this.grabbedBy) {
          vy = JUMP_V + Math.max(0, gv.y);
          this.jumpBuffer = 0;
          this.coyote = 0;
          this.grounded = false;
          this.model.kick(2.6);
          this.game.audio?.play('jump', this.pos);
        }
        if (diveEdge && this.canDive) {
          const f = moving ? { x: mx, z: mz } : this.facing();
          const fl = Math.hypot(f.x, f.z) || 1;
          const sp = Math.max(DIVE_SPEED * this.speedMul, Math.hypot(rx, rz) + 2);
          vx = (f.x / fl) * sp + gv.x;
          vz = (f.z / fl) * sp + gv.z;
          vy = this.grounded ? DIVE_UP : Math.max(vy, 2.5);
          this.yaw = Math.atan2(f.x, f.z);
          this.state = 'dive';
          this.stateT = 0;
          this.diveGroundT = 0;
          this.canDive = false;
          this.grounded = false;
          this.releaseGrab();
          this.game.audio?.play('dive', this.pos);
        }
        break;
      }
      case 'dive': {
        if (this.grounded && this.stateT > 0.12) {
          this.diveGroundT += dt;
          let rx = vx - gv.x;
          let rz = vz - gv.z;
          [rx, rz] = moveTowards(rx, rz, 0, 0, 16 * dt);
          vx = rx + gv.x;
          vz = rz + gv.z;
          if (this.diveGroundT > 0.32) {
            this.state = 'getup';
            this.stateT = 0;
            this.model.kick(1.5);
          }
        }
        if (this.stateT > 2.5) {
          this.state = 'normal';
        }
        break;
      }
      case 'getup':
      case 'stun': {
        let rx = vx - gv.x;
        let rz = vz - gv.z;
        if (this.grounded) [rx, rz] = moveTowards(rx, rz, mx * 2, mz * 2, 30 * dt);
        vx = rx + gv.x;
        vz = rz + gv.z;
        const dur = this.state === 'getup' ? 0.3 : 0.5;
        if (this.stateT > dur) {
          this.state = 'normal';
          this.stateT = 0;
        }
        break;
      }
      case 'tumble': {
        const sp = Math.hypot(vx, vz);
        if ((this.stateT > 0.9 && this.grounded && sp < 3) || this.stateT > 2.8) this.endTumble();
        b.setLinvel({ x: vx, y: vy, z: vz }, true);
        this.prevVy = vy;
        return;
      }
      default:
        break;
    }

    // grabbing
    if (inp.grab && this.state === 'normal' && this.grabCooldown <= 0) {
      if (!this.grabTarget) this.tryGrab();
      if (this.grabTarget) {
        this.grabT += dt;
        const t = this.grabTarget;
        const tp = t.pos;
        const p = b.translation();
        const d = Math.hypot(tp.x - p.x, tp.z - p.z);
        if (!t.body || d > 2.1 || this.grabT > 3 || t.state === 'tumble' || t.status !== 'active') this.releaseGrab();
      }
    } else if (this.grabTarget) {
      this.releaseGrab();
    }

    // being grabbed: dragged along by the grabber
    if (this.grabbedBy && this.grabbedBy.body) {
      const gp = this.grabbedBy.pos;
      const gvv = this.grabbedBy.body.linvel();
      const p = b.translation();
      const dx = gp.x - p.x;
      const dz = gp.z - p.z;
      const d = Math.hypot(dx, dz) || 1;
      const pull = Math.max(0, d - 1.1) * 9;
      vx += (gvv.x - vx) * 0.12 + (dx / d) * pull * dt * 8;
      vz += (gvv.z - vz) * 0.12 + (dz / d) * pull * dt * 8;
    }

    // facing
    if (this.state === 'normal' || this.state === 'getup') {
      let fx = mx;
      let fz = mz;
      if (this.grabTarget) {
        const tp = this.grabTarget.pos;
        const p = b.translation();
        fx = tp.x - p.x;
        fz = tp.z - p.z;
      }
      if (Math.hypot(fx, fz) > 0.1) this.yaw = angleLerp(this.yaw, Math.atan2(fx, fz), Math.min(1, dt * 14));
    }

    b.setLinvel({ x: vx, y: vy, z: vz }, true);
    this.prevVy = vy;
  }

  tryGrab() {
    const p = this.body.translation();
    const f = this.facing();
    let best = null;
    let bestD = 1.45;
    for (const c of this.game.contestants) {
      if (c === this || !c.body || c.status !== 'active' || c.grabbedBy || c.state === 'tumble') continue;
      const cp = c.pos;
      const dx = cp.x - p.x;
      const dz = cp.z - p.z;
      const dy = Math.abs(cp.y - p.y);
      const d = Math.hypot(dx, dz);
      if (d < bestD && dy < 1.2 && (dx * f.x + dz * f.z) / (d || 1) > 0.3) {
        best = c;
        bestD = d;
      }
    }
    if (best) {
      this.grabTarget = best;
      best.grabbedBy = this;
      this.grabT = 0;
      this.game.audio?.play('grab', p);
    } else {
      this.grabCooldown = 0.25;
    }
  }

  // Visual sync, called once per rendered frame.
  render(dt) {
    if (!this.body || this.hidden) return;
    const p = this.body.translation();
    const root = this.model.root;
    root.position.set(p.x, p.y, p.z);
    if (this.state === 'tumble') {
      const r = this.body.rotation();
      root.quaternion.set(r.x, r.y, r.z, r.w);
    } else {
      _q2.setFromAxisAngle(UP, this.yaw);
      if (this.recoverT > 0) {
        _q.copy(this.recoverFrom).slerp(_q2, 1 - this.recoverT / 0.35);
        root.quaternion.copy(_q);
      } else root.quaternion.copy(_q2);
    }
    const v = this.body.linvel();
    const sp = Math.hypot(v.x - this.groundVel.x, v.z - this.groundVel.z);
    this.model.update(dt, {
      speed: sp,
      grounded: this.grounded,
      state: this.state === 'getup' && this.stateT < 0.12 ? 'dive' : this.state,
      vy: v.y,
      grabbing: !!this.grabTarget,
      celebrate: this.celebrate && this.grounded,
      sad: this.sad,
    });

    // blob shadow
    const blob = this.model.blob;
    let gy = this.grounded ? this.groundY : null;
    if (gy === null) {
      const ray = new R.Ray({ x: p.x, y: p.y - 0.5, z: p.z }, DOWN);
      const hit = this.world.castRay(ray, 40, true, undefined, PROBE_NO_CHARS);
      gy = hit ? p.y - 0.5 - hit.timeOfImpact : null;
    }
    if (gy === null) blob.visible = false;
    else {
      blob.visible = true;
      const h = Math.max(0, p.y - 0.85 - gy);
      const s = Math.max(0.35, 1 - h / 9);
      blob.position.set(p.x, gy + 0.03, p.z);
      blob.scale.setScalar(s);
    }
  }
}
