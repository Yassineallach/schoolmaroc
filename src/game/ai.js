import { R, PROBE_NO_CHARS } from './physics.js';

const rand = (a, b) => a + Math.random() * (b - a);
const pick = (arr) => arr[Math.floor(Math.random() * arr.length)];
const gauss = () => (Math.random() + Math.random() + Math.random() - 1.5) / 1.5;

export const PERSONAS = {
  speedy: { label: 'Speedy', speed: [0.97, 1.01], skill: [0.75, 0.95], caution: [0.25, 0.55], aggression: [0.05, 0.2], mistake: [0.02, 0.07], wobble: [0.1, 0.3], dive: 0.6 },
  steady: { label: 'Steady', speed: [0.86, 0.93], skill: [0.82, 0.97], caution: [0.75, 0.97], aggression: [0, 0.08], mistake: [0.01, 0.04], wobble: [0.05, 0.15], dive: 0.2 },
  bully: { label: 'Bully', speed: [0.9, 0.97], skill: [0.6, 0.85], caution: [0.2, 0.5], aggression: [0.55, 0.95], mistake: [0.04, 0.1], wobble: [0.15, 0.35], dive: 0.5 },
  chaotic: { label: 'Chaotic', speed: [0.84, 1.0], skill: [0.4, 0.8], caution: [0.0, 0.5], aggression: [0.15, 0.5], mistake: [0.08, 0.18], wobble: [0.45, 0.85], dive: 0.9 },
  clumsy: { label: 'Clumsy', speed: [0.8, 0.9], skill: [0.3, 0.6], caution: [0.4, 0.8], aggression: [0, 0.15], mistake: [0.12, 0.25], wobble: [0.3, 0.6], dive: 0.3 },
};

const DIFFICULTY = {
  easy: { speed: 0.9, skill: -0.2, mistake: 1.6 },
  normal: { speed: 0.97, skill: 0, mistake: 1 },
  hard: { speed: 1.02, skill: 0.12, mistake: 0.55 },
};

export function makePersona(difficulty = 'normal') {
  const r = Math.random();
  const type = r < 0.22 ? 'speedy' : r < 0.47 ? 'steady' : r < 0.62 ? 'bully' : r < 0.82 ? 'chaotic' : 'clumsy';
  const P = PERSONAS[type];
  const D = DIFFICULTY[difficulty] || DIFFICULTY.normal;
  return {
    type,
    speed: Math.min(1.03, rand(...P.speed) * D.speed),
    skill: Math.max(0.15, Math.min(1, rand(...P.skill) + D.skill)),
    caution: rand(...P.caution),
    aggression: rand(...P.aggression),
    mistake: rand(...P.mistake) * D.mistake,
    wobble: rand(...P.wobble),
    dive: P.dive,
  };
}

const TAUS = [0.1, 0.2, 0.3, 0.4, 0.5, 0.65, 0.8];
const DOWN = { x: 0, y: -1, z: 0 };

export class BotBrain {
  constructor(contestant, round, persona) {
    this.c = contestant;
    this.round = round;
    this.p = persona;
    this.course = round.course;
    this.idx = 0;
    this.thinkT = Math.random() * 0.1;
    this.decision = 'go';
    this.decisionT = 0;
    this.recklessT = 0;
    this.jumpedIdx = -1;
    this.bestProg = -Infinity;
    this.stuckT = 0;
    this.unstickT = 0;
    this.unstickDir = 1;
    this.grabT = 0;
    this.wanderPh = Math.random() * 10;
    this.homeX = 0;
    this.homeZ = 0;
    this.retargetT = 0;
    this.target = null;
    this.memo = {};
    if (this.course.nav) this.resolvePath();
  }

  resolvePath() {
    const out = [];
    const walk = (list) => {
      for (const n of list) {
        if (n.choose) {
          const w = n.weights || n.choose.map(() => 1);
          // Cautious bots prefer the safer (later-weighted) routes when a hint is present.
          let total = w.reduce((a, b) => a + b, 0);
          let r = Math.random() * total;
          let k = 0;
          for (; k < w.length; k++) {
            r -= w[k];
            if (r <= 0) break;
          }
          walk(n.choose[Math.min(k, n.choose.length - 1)]);
        } else out.push(n);
      }
    };
    walk(this.course.nav);
    this.path = out;
    this.xs = out.map((n) => {
      if (n.lanes) return pick(n.lanes) + gauss() * 0.4;
      return (n.p ? n.p[0] : 0) + gauss() * (n.w || 0) * (0.5 + this.p.wobble * 0.5);
    });
  }

  onRespawn(z) {
    if (!this.path) return;
    let i = 0;
    const t = this.round.time;
    while (i < this.path.length - 1 && this.nodePos(this.path[i], t)[2] > z + 0.5) i++;
    this.idx = i;
    this.jumpedIdx = -1;
    this.stuckT = 0;
    this.bestProg = -Infinity;
  }

  nodePos(n, t) {
    return n.pf ? n.pf(t, this) : n.p;
  }

  // Ground under a point within a few metres below?
  groundAt(x, y, z, depth = 3.5) {
    const ray = new R.Ray({ x, y: y + 0.2, z }, DOWN);
    const hit = this.round.world.castRay(ray, depth, true, undefined, PROBE_NO_CHARS);
    return !!hit;
  }

  hazardCheck(pos, dx, dz, speed, t) {
    let threatT = null;
    let jumpable = false;
    const hz = this.course.kit.hazards;
    for (const h of hz) {
      const c = h.center();
      const d = Math.hypot(c.x - pos.x, c.z - pos.z);
      if (d > h.radius + 6) continue;
      if (h.noJump) continue;
      for (const tau of TAUS) {
        const px = pos.x + dx * speed * tau;
        const pz = pos.z + dz * speed * tau;
        if (h.occupies(px, pos.y, pz, t + tau, 0.65)) {
          if (threatT === null || tau < threatT) {
            threatT = tau;
            jumpable = h.jumpable;
          }
          break;
        }
      }
    }
    return { threatT, jumpable };
  }

  spotSafe(x, y, z, t, horizon = 0.8) {
    for (const h of this.course.kit.hazards) {
      if (h.jumpable || h.noJump) continue;
      const c = h.center();
      if (Math.hypot(c.x - x, c.z - z) > h.radius + 4) continue;
      for (const tau of TAUS) {
        if (tau > horizon) break;
        if (h.occupies(x, y, z, t + tau, 0.7)) return false;
      }
    }
    return true;
  }

  // Is a hazard that punishes jumping (high bar) about to pass over this spot?
  highThreat(x, y, z, t) {
    for (const h of this.course.kit.hazards) {
      if (!h.noJump) continue;
      for (const tau of [0.15, 0.3, 0.45, 0.6]) if (h.occupies(x, y + 1.6, z, t + tau, 0.5)) return true;
    }
    return false;
  }

  jump() {
    const c = this.c;
    if (!c.grounded && c.coyote <= 0) return false;
    // Mistake: sometimes a bot simply fails to jump
    if (Math.random() < this.p.mistake * 0.5) return false;
    c.input.jump = true;
    return true;
  }

  update(dt, t) {
    const c = this.c;
    if (!c.body) return;
    const inp = c.input;
    if (c.state === 'tumble') {
      inp.x = inp.z = 0;
      inp.grab = false;
      return;
    }
    this.thinkT -= dt;
    this.recklessT -= dt;
    const think = this.thinkT <= 0;
    if (think) this.thinkT = 0.09 + Math.random() * 0.04;

    let mx = 0;
    let mz = 0;
    if (c.status === 'qualified') {
      ({ mx, mz } = this.idleAround(dt, t, this.course.finishArea));
      c.celebrate = Math.hypot(mx, mz) < 0.1;
    } else if (this.course.botThink) {
      const r = this.course.botThink(this, dt, t, think);
      mx = r.x;
      mz = r.z;
    } else {
      ({ mx, mz } = this.raceThink(dt, t, think));
    }

    // grabbing: bullies latch on to nearby rivals
    if (this.grabT > 0) {
      this.grabT -= dt;
      inp.grab = true;
      if (this.grabT <= 0) inp.grab = false;
    } else if (think && this.p.aggression > 0.05 && c.status === 'active' && Math.random() < this.p.aggression * 0.06) {
      const f = c.facing();
      const p = c.pos;
      for (const o of this.round.contestants) {
        if (o === c || !o.body || o.status !== 'active') continue;
        const op = o.pos;
        const dx = op.x - p.x;
        const dz = op.z - p.z;
        const d = Math.hypot(dx, dz);
        if (d < 1.4 && (dx * f.x + dz * f.z) / d > 0.2) {
          this.grabT = rand(0.5, 1.6);
          break;
        }
      }
    } else inp.grab = false;

    inp.x = mx;
    inp.z = mz;
  }

  idleAround(dt, t, area) {
    const c = this.c;
    const p = c.pos;
    if (!this.target || this.retargetT <= 0) {
      this.retargetT = rand(2, 5);
      this.target = area ? [rand(area.x[0], area.x[1]), rand(area.z[0], area.z[1])] : [p.x, p.z];
    }
    this.retargetT -= dt;
    const dx = this.target[0] - p.x;
    const dz = this.target[1] - p.z;
    const d = Math.hypot(dx, dz);
    if (d < 0.8) return { mx: 0, mz: 0 };
    return { mx: (dx / d) * 0.5, mz: (dz / d) * 0.5 };
  }

  raceThink(dt, t, think) {
    const c = this.c;
    const pos = c.pos;
    const path = this.path;
    // advance through passed nodes
    while (this.idx < path.length - 1) {
      const n = path[this.idx];
      const np = this.nodePos(n, t);
      const passedZ = pos.z < np[2] + (n.reach ?? 0.5) && pos.y > np[1] - 2.5;
      if (n.jump && this.jumpedIdx !== this.idx && !(pos.z < np[2] - 1.5)) break;
      if (!passedZ) break;
      this.idx++;
    }
    const n = path[this.idx];
    const np = this.nodePos(n, t);
    const tx = n.pf ? np[0] : this.xs[this.idx] + Math.sin(t * 0.7 + this.wanderPh) * this.p.wobble * Math.min(1, n.w || 0) * 0.8;
    const tz = np[2];
    let dx = tx - pos.x;
    let dz = tz - pos.z;
    let dist = Math.hypot(dx, dz);
    // Smooth lines: when a node is close, look toward the following one.
    if (dist < 2.5 && this.idx < path.length - 1 && !n.jump && !n.wait) {
      const nn = path[this.idx + 1];
      const nnp = this.nodePos(nn, t);
      const nx = nn.pf ? nnp[0] : this.xs[this.idx + 1];
      const bx = nx - pos.x;
      const bz = nnp[2] - pos.z;
      const bd = Math.hypot(bx, bz) || 1;
      const k = 1 - dist / 2.5;
      dx = (dx / (dist || 1)) * (1 - k) + (bx / bd) * k;
      dz = (dz / (dist || 1)) * (1 - k) + (bz / bd) * k;
      dist = Math.hypot(dx, dz);
    }
    if (dist < 1e-3) {
      dx = 0;
      dz = -1;
      dist = 1;
    }
    let dirx = dx / dist;
    let dirz = dz / dist;
    let throttle = this.p.speed * (n.speed || 1);
    if (n.final) throttle = this.p.speed;

    // waiting for moving platforms or gaps to line up
    let waiting = false;
    if (n.wait) {
      const d = Math.hypot(np[0] - pos.x, np[2] - pos.z);
      if (d < (n.waitDist || 2.2) && n.wait(this, t)) {
        waiting = true;
        throttle = 0;
      }
    }

    // explicit jump node
    if (n.jump && !waiting && this.jumpedIdx !== this.idx) {
      const ahead = pos.z - np[2];
      if (ahead < (n.jumpDist ?? 1.2) && c.grounded) {
        // skill-based timing error
        if (Math.random() > this.p.mistake * 0.6 || ahead < 0.2) {
          if (this.jump()) this.jumpedIdx = this.idx;
        }
      }
    }

    if (think) {
      const sp = 8.2 * Math.max(0.4, throttle);
      // hazards
      const { threatT, jumpable } = this.hazardCheck(pos, dirx, dirz, sp, t);
      this.decision = 'go';
      if (threatT !== null && this.recklessT <= 0) {
        if (jumpable) {
          const window = 0.22 + gauss() * (1 - this.p.skill) * 0.25;
          if (threatT <= Math.max(0.1, window)) this.decision = 'jump';
        } else {
          const safeHere = this.spotSafe(pos.x, pos.y, pos.z, t);
          if (safeHere) {
            if (Math.random() < this.p.caution + 0.3) this.decision = 'stop';
            else if (Math.random() < this.p.mistake) this.recklessT = 0.6;
          } else {
            const bx = pos.x - dirx * 1.6;
            const bz = pos.z - dirz * 1.6;
            this.decision = this.spotSafe(bx, pos.y, bz, t, 0.6) ? 'back' : 'go';
          }
        }
      }
      // gap probe: no ground ahead → jump
      if (c.grounded && throttle > 0.2) {
        const v = c.vel;
        const hs = Math.hypot(v.x, v.z);
        if (hs > 2.5) {
          const ax = pos.x + (v.x / hs) * 1.05;
          const az = pos.z + (v.z / hs) * 1.05;
          if (!this.groundAt(ax, pos.y - 0.85, az)) {
            if (Math.random() > this.p.mistake) this.decision = 'jump';
          }
        }
      }
      // stuck detection
      const prog = -pos.z;
      if (prog > this.bestProg + 0.4) {
        this.bestProg = prog;
        this.stuckT = 0;
      } else if (!waiting && this.decision !== 'stop') {
        this.stuckT += 0.1;
      }
      if (this.stuckT > 2.6 && this.unstickT <= 0) {
        this.unstickT = 0.7;
        this.unstickDir = Math.random() < 0.5 ? -1 : 1;
        this.stuckT = 1.2;
        this.jump();
        if (Math.random() < 0.5) this.xs[this.idx] = (n.p ? n.p[0] : pos.x) + gauss() * (n.w || 1);
      }
      // occasional dive: near the finish or chaotic bots on open floor
      if (c.grounded && n.final && Math.hypot(np[0] - pos.x, np[2] - pos.z) < 5 && Math.random() < this.p.dive * 0.5) c.input.dive = true;
    }

    if (this.unstickT > 0) {
      this.unstickT -= dt;
      const sx = -dirz * this.unstickDir;
      const sz = dirx * this.unstickDir;
      dirx = dirx * 0.3 + sx;
      dirz = dirz * 0.3 + sz;
    }

    if (this.decision === 'jump') {
      if (!this.highThreat(pos.x, pos.y, pos.z, t)) this.jump();
      this.decision = 'go';
    }
    if (this.decision === 'stop') throttle = 0;
    if (this.decision === 'back') {
      dirx = -dirx;
      dirz = -dirz;
      throttle = 0.7;
    }
    return { mx: dirx * throttle, mz: dirz * throttle };
  }
}
