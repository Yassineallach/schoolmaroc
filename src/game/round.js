import * as THREE from 'three';
import { R, GRAVITY } from './physics.js';
import { Kit } from './kit.js';
import { BotBrain } from './ai.js';
import { inRegion } from './courses/common.js';

export const FIXED_DT = 1 / 60;

export class Round {
  constructor(game, def, contestants, target, opts = {}) {
    this.game = game;
    this.def = def;
    this.contestants = contestants;
    this.target = Math.max(1, Math.min(target, contestants.length));
    this.isFinal = !!opts.isFinal;
    this.index = opts.index ?? 0;
    this.total = opts.total ?? 1;
    this.course = def.create(game, { count: contestants.length, isFinal: this.isFinal });
    this.mode = this.course.mode;
    this.time = 0;
    this.playTime = 0;
    this.phase = 'loading';
    this.qualified = [];
    this.eliminated = [];
    this.overT = 0;
    this.ended = false;
  }

  build() {
    const game = this.game;
    this.world = new R.World({ x: 0, y: GRAVITY, z: 0 });
    this.world.timestep = FIXED_DT;
    game.world = this.world;
    this.events = new R.EventQueue(true);
    game.surfaces = new Map();
    game.hitters = new Map();
    game.charByCollider = new Map();
    game.round = this;
    this.kit = new Kit(game);
    this.course.kit = this.kit;
    this.course.build(this.kit, this);
    game.engine.setSeaLevel(this.course.seaY ?? -14);

    const spawns = this.course.spawns(this.contestants.length);
    this.contestants.forEach((c, i) => {
      const s = spawns[i];
      c.status = 'active';
      c.cp = -1;
      c.hidden = false;
      c.attach(this.world, s, s.yaw ?? Math.PI);
      c.input.x = c.input.z = 0;
      c.input.grab = false;
      game.engine.scene.add(c.model.root, c.model.blob);
      c.brain = c.isPlayer && !game.autoplay ? null : new BotBrain(c, this, c.persona);
    });
    this.alive = this.contestants.length;
  }

  dispose() {
    for (const c of this.contestants) {
      c.detach();
      this.game.engine.scene.remove(c.model.root, c.model.blob);
      c.brain = null;
      c.celebrate = false;
      c.sad = false;
    }
    this.kit.dispose();
    this.events.free();
    this.world.free();
    this.game.world = null;
  }

  start() {
    this.phase = 'countdown';
    this.countdown = 3.2;
  }

  get player() {
    return this.game.player;
  }

  fixedStep(dt) {
    this.time += dt;
    if (this.phase === 'countdown') {
      this.countdown -= dt;
      if (this.countdown <= 0) {
        this.phase = 'play';
        this.game.onGo?.();
      }
    } else if (this.phase === 'play') this.playTime += dt;

    this.kit.update(this.time, dt);
    this.course.update?.(this.time, dt, this);

    const canMove = this.phase === 'play' || this.phase === 'over';
    for (const c of this.contestants) {
      if (!c.body) continue;
      if (c.brain && canMove) c.brain.update(dt, this.time);
      if (!canMove) {
        c.input.x = c.input.z = 0;
        c.input.jump = c.input.dive = false;
      }
      c.fixedUpdate(dt);
    }

    this.world.step(this.events);
    this.events.drainCollisionEvents((h1, h2, started) => {
      if (!started) return;
      const game = this.game;
      let hit = game.hitters.get(h1);
      let ch = game.charByCollider.get(h2);
      if (!hit || !ch) {
        hit = game.hitters.get(h2);
        ch = game.charByCollider.get(h1);
      }
      if (hit && ch) this.knockFromHitter(ch, hit);
      else {
        const a = game.charByCollider.get(h1);
        const b = game.charByCollider.get(h2);
        if (a && b) this.charBump(a, b);
      }
    });
    this.kit.sync();
    this.rules(dt);
  }

  knockFromHitter(c, hit) {
    if (!c.body) return;
    const p = c.pos;
    const v = hit.body.velocityAtPoint(p);
    let sp = Math.hypot(v.x, v.y, v.z);
    if (sp < 1.2) return;
    let dx = v.x;
    let dz = v.z;
    let hl = Math.hypot(dx, dz);
    if (hl < 0.5) {
      const hp = hit.body.translation();
      dx = p.x - hp.x;
      dz = p.z - hp.z;
      hl = Math.hypot(dx, dz) || 1;
    }
    const power = hit.power * Math.max(0.6, Math.min(1.35, sp / 7));
    c.knock({ x: (dx / hl) * power, y: 3 + hit.up * power * 0.7, z: (dz / hl) * power }, sp > 3);
    if (c.isPlayer) this.game.shake(0.35);
  }

  charBump(a, b) {
    if (!a.body || !b.body) return;
    const va = a.body.linvel();
    const vb = b.body.linvel();
    const rel = Math.hypot(va.x - vb.x, va.z - vb.z);
    if (rel < 7) return;
    const [hitter, victim] = Math.hypot(va.x, va.z) > Math.hypot(vb.x, vb.z) ? [a, b] : [b, a];
    if (hitter.state !== 'dive' && rel < 10) return;
    const hv = hitter.body.linvel();
    const hs = Math.hypot(hv.x, hv.z) || 1;
    victim.knock({ x: (hv.x / hs) * 5, y: 3.5, z: (hv.z / hs) * 5 }, rel > 11);
  }

  respawnSpot(c) {
    const cps = this.course.checkpoints || [];
    if (c.cp >= 0 && cps[c.cp]) return inRegion(cps[c.cp].spawn);
    const s = this.course.respawnStart ? inRegion(this.course.respawnStart) : this.course.spawns(1)[0];
    return s;
  }

  rules(dt) {
    const course = this.course;
    for (const c of this.contestants) {
      if (!c.body || c.status === 'eliminated') continue;
      const p = c.pos;
      // falling into the slime
      if (p.y < course.killY) {
        if (!c.fallT) {
          c.fallT = 0.001;
          this.game.fx.splash({ x: p.x, y: (course.seaY ?? -14) + 0.5, z: p.z });
          this.game.audio.play('splash', p);
          if (this.mode === 'survival' && c.status === 'active') {
            this.eliminate(c);
            continue;
          }
        }
      }
      if (c.fallT) {
        c.fallT += dt;
        if (c.fallT > 0.8) {
          c.fallT = 0;
          const s = this.respawnSpot(c);
          c.respawn({ x: s.x, y: s.y, z: s.z }, Math.PI);
          c.brain?.onRespawn(s.z);
        }
        continue;
      }
      if (this.mode === 'race' && c.status === 'active' && this.phase === 'play') {
        const cps = course.checkpoints || [];
        for (let i = c.cp + 1; i < cps.length; i++) if (cps[i].test(p)) c.cp = i;
        const f = course.finish;
        const done = f.test ? f.test(p) : p.z < f.z && p.y > f.minY;
        if (done) this.qualify(c);
      }
    }

    if (this.phase !== 'play') {
      if (this.phase === 'over') {
        this.overT += dt;
        if (this.overT > 2.6 && !this.ended) {
          this.ended = true;
          this.game.onRoundEnd(this);
        }
      }
      return;
    }

    if (this.mode === 'race') {
      if (this.qualified.length >= this.target) this.end();
      else if (this.playTime >= (course.timeLimit || 150)) this.end();
    } else {
      const alive = this.contestants.filter((c) => c.status === 'active');
      this.alive = alive.length;
      if (alive.length <= this.target || this.playTime >= (course.duration || 90)) this.end();
    }
  }

  qualify(c) {
    if (c.status !== 'active') return;
    c.status = 'qualified';
    c.placement = this.qualified.length + 1;
    c.finishTime = this.playTime;
    this.qualified.push(c);
    if (c.grabbedBy) c.grabbedBy.releaseGrab();
    c.releaseGrab();
    if (c.isPlayer) this.game.onPlayerQualified(this, c);
    else if (this.game.isWatching(c)) this.game.audio.play('qualifyOther', c.pos);
  }

  eliminate(c) {
    if (c.status === 'eliminated') return;
    c.status = 'eliminated';
    this.eliminated.push(c);
    c.hide();
    this.alive--;
    if (c.isPlayer) this.game.onPlayerEliminated(this, c);
  }

  end() {
    if (this.phase === 'over') return;
    this.phase = 'over';
    this.overT = 0;
    if (this.mode === 'race') {
      const left = this.contestants.filter((c) => c.status === 'active');
      if (this.isFinal && this.qualified.length === 0 && left.length) {
        // Nobody reached the goal: the furthest contestant takes it.
        left.sort((a, b) => a.pos.z - b.pos.z);
        this.qualify(left[0]);
      }
      for (const c of this.contestants) if (c.status === 'active') {
        c.status = 'eliminated';
        this.eliminated.push(c);
        c.sad = true;
        if (c.isPlayer) this.game.onPlayerEliminated(this, c, true);
      }
    } else {
      const alive = this.contestants.filter((c) => c.status === 'active');
      if (this.isFinal && alive.length > 1) {
        // Time ran out in a final: highest standing wins
        alive.sort((a, b) => b.pos.y - a.pos.y);
        alive.slice(1).forEach((c) => {
          c.status = 'eliminated';
          this.eliminated.push(c);
          if (c.isPlayer) this.game.onPlayerEliminated(this, c, true);
        });
        alive.length = 1;
      }
      for (const c of alive) {
        c.status = 'qualified';
        this.qualified.push(c);
        c.celebrate = true;
        if (c.isPlayer) this.game.onPlayerQualified(this, c);
      }
    }
    this.game.onRoundOver(this);
  }

  onTileTouched(tile, c) {
    this.course.onTileTouched?.(tile, c, this);
  }

  // Progress for HUD: how many qualified / alive
  status() {
    if (this.mode === 'race') return { kind: 'race', qualified: this.qualified.length, target: this.target };
    return { kind: 'survival', alive: this.contestants.filter((c) => c.status === 'active').length, target: this.target, timeLeft: Math.max(0, (this.course.duration || 90) - this.playTime) };
  }
}
