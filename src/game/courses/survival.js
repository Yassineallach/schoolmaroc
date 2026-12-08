import * as THREE from 'three';
import { COURSE } from '../materials.js';
import { HexArena, hexBotThink, ringSpawns } from './hexarena.js';

// Survival: two layers of crumbling hexagons. Last ones standing qualify.
export const honeycomb = {
  id: 'honeycomb',
  name: 'Honeycomb Havoc',
  type: 'survival',
  desc: 'Every tile you touch crumbles. Keep moving and do not fall to the slime.',
  tip: 'Walk, do not run: slow feet save tiles.',
  create() {
    return {
      mode: 'survival',
      killY: -15,
      seaY: -19,
      duration: 150,
      flyover: [
        [0, 30, 40],
        [30, 18, 0],
        [0, 14, -30],
        [-24, 10, 0],
        [0, 12, 22],
      ],
      build(kit) {
        this.kit = kit;
        this.arena = new HexArena(kit, { layers: [0, -9], rings: 6, colors: ['#ffb84d', '#7c9cff'], shake: 0.55 });
        kit.bleachers({ p: [0, -2, -26], rotY: 0, width: 22 });
        kit.bleachers({ p: [0, -2, 26], rotY: Math.PI, width: 22 });
        for (let i = 0; i < 6; i++) {
          const a = (i / 6) * Math.PI * 2;
          kit.balloon({ p: [Math.cos(a) * 24, 8, Math.sin(a) * 24], color: ['#ff6fae', '#ffd23f', '#4cc9f0'][i % 3] });
        }
      },
      spawns(n) {
        return ringSpawns(n, 1.4, 9);
      },
      onTileTouched(tile) {
        this.arena.touch(tile);
      },
      update(t, dt) {
        this.arena.update(dt);
      },
      botThink(b, dt, t, think) {
        return hexBotThink(this.arena, b, dt, t, think);
      },
    };
  },
};

// Survival: a round platform with a low bar to jump and a high bar that punishes jumping.
export const spinzone = {
  id: 'spinzone',
  name: 'Spin Zone',
  type: 'survival',
  desc: 'Jump the low bar, stay grounded under the high bar. They keep speeding up!',
  tip: 'Never jump when the high bar is coming.',
  create() {
    const low = (t) => 1.0 * t + 0.0065 * t * t;
    const high = (t) => -0.7 * t - 0.0045 * t * t + 1.6;
    return {
      mode: 'survival',
      killY: -6,
      seaY: -10,
      duration: 100,
      flyover: [
        [0, 26, 34],
        [26, 14, 0],
        [0, 10, -24],
        [-20, 8, 0],
        [0, 10, 20],
      ],
      build(kit) {
        this.kit = kit;
        kit.cylPlat({ p: [0, -0.5, 0], radius: 15, h: 1, color: '#d8ecff', color2: '#ffffff', skirt: COURSE.blue, segments: 48 });
        kit.sweeper({ center: [0, 0, 0], length: 15, height: 0.55, speed: low, arms: 1, color: COURSE.red, jumpable: true, poleH: 3.6, power: 12 });
        kit.sweeper({ center: [0, 0, 0], length: 15, height: 2.5, speed: high, arms: 1, barR: 0.5, color: COURSE.purple, jumpable: false, noJump: true, pole: false, power: 13 });
        kit.pillar({ p: [0, 0, 0], r: 4, top: -1, bottom: -22, color: COURSE.blue });
        kit.bleachers({ p: [0, -2, -22], rotY: 0, width: 20 });
        kit.bleachers({ p: [0, -2, 22], rotY: Math.PI, width: 20 });
        for (let i = 0; i < 8; i++) {
          const a = (i / 8) * Math.PI * 2;
          kit.balloon({ p: [Math.cos(a) * 19, 7 + (i % 2), Math.sin(a) * 19], color: ['#ff6fae', '#ffd23f', '#4cc9f0', '#3ccf7a'][i % 4] });
        }
      },
      spawns(n) {
        return ringSpawns(n, 1.2, 11);
      },
      botThink(b, dt, t, think) {
        const c = b.c;
        const p = c.pos;
        if (think) {
          b.retargetT = (b.retargetT ?? 0) - 0.1;
          const r = Math.hypot(p.x, p.z);
          if (!b.target || b.retargetT <= 0 || r > 12.5) {
            const a = Math.random() * Math.PI * 2;
            const rr = 4 + Math.random() * (6 + b.p.caution * -1 + 3);
            b.target = [Math.cos(a) * rr, Math.sin(a) * rr];
            b.retargetT = 1.5 + Math.random() * 3;
          }
          // jump timing for the low bar
          const { threatT, jumpable } = b.hazardCheck(p, 0, 0, 0, t);
          if (threatT !== null && jumpable && c.grounded) {
            const window = 0.24 + (Math.random() - 0.5) * (1 - b.p.skill) * 0.4;
            if (threatT <= Math.max(0.1, window) && !b.highThreat(p.x, p.y, p.z, t) && Math.random() > b.p.mistake * 0.6) b.jump();
          }
        }
        const dx = b.target[0] - p.x;
        const dz = b.target[1] - p.z;
        const d = Math.hypot(dx, dz);
        if (d < 0.8) return { x: 0, z: 0 };
        return { x: (dx / d) * 0.55, z: (dz / d) * 0.55 };
      },
    };
  },
};

// Final survival: three crumbling layers and a sweeping bar on top. Last one standing wins.
export const finalfall = {
  id: 'finalfall',
  name: 'Final Fall',
  type: 'final',
  mode: 'survival',
  desc: 'Three floors, one winner. The floors start crumbling on their own.',
  tip: 'Drop down on purpose before your floor runs out.',
  create() {
    return {
      mode: 'survival',
      killY: -22,
      seaY: -26,
      duration: 240,
      flyover: [
        [0, 30, 34],
        [26, 12, 0],
        [0, 4, -24],
        [-20, 6, 0],
        [0, 10, 18],
      ],
      build(kit) {
        this.kit = kit;
        this.arena = new HexArena(kit, { layers: [0, -7, -14], rings: 4, colors: ['#ff7ab8', '#ffd23f', '#5fd4ff'], shake: 0.6 });
        kit.sweeper({ center: [0, 0.4, 0], length: 11, height: 0.55, speed: (t) => 0.9 * t + 0.004 * t * t, arms: 1, color: COURSE.orange, poleH: 2.2, power: 11 });
        this.autoT = 0;
        for (let i = 0; i < 6; i++) {
          const a = (i / 6) * Math.PI * 2;
          kit.balloon({ p: [Math.cos(a) * 18, 6, Math.sin(a) * 18], color: ['#ff6fae', '#ffd23f', '#4cc9f0'][i % 3] });
        }
      },
      spawns(n) {
        return ringSpawns(n, 1.4, 7.5);
      },
      onTileTouched(tile) {
        this.arena.touch(tile);
      },
      update(t, dt, round) {
        this.arena.update(dt);
        if (round.phase === 'play' && round.playTime > 25) {
          this.autoT -= dt;
          if (this.autoT <= 0) {
            this.autoT = Math.max(0.25, 1.2 - (round.playTime - 25) * 0.01);
            const tile = this.arena.randomIdleOnTop();
            if (tile) this.arena.touch(tile);
          }
        }
      },
      botThink(b, dt, t, think) {
        const r = hexBotThink(this.arena, b, dt, t, think);
        if (think) {
          const p = b.c.pos;
          const { threatT, jumpable } = b.hazardCheck(p, r.x, r.z, 5, t);
          if (threatT !== null && jumpable && threatT < 0.3 && b.c.grounded && Math.random() > b.p.mistake) b.jump();
        }
        return r;
      },
    };
  },
};
