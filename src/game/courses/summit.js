import * as THREE from 'three';
import { RoundedBoxGeometry } from 'three/addons/geometries/RoundedBoxGeometry.js';
import { COURSE, mat, padTex } from '../materials.js';
import { spawnGrid, startArea } from './common.js';

const ROWS = [-66, -73];
const rowX = (k, side, t) => side * 4.5 * Math.sin(0.8 * t + k * 2.1);

// Final race: ramp with pendulums → conveyor with hammers → sliding hops → stairs → golden goal pad.
export const summit = {
  id: 'summit',
  name: 'Summit Scramble',
  type: 'final',
  mode: 'race',
  desc: 'First Wobbler to stand on the golden pad at the top wins the show!',
  tip: 'Only one can win. Grab rivals near the top!',
  create() {
    const goal = { x: 0, z: -106, y: 9.6 };
    const course = {
      mode: 'race',
      killY: -8,
      seaY: -12,
      timeLimit: 180,
      finish: { test: (p) => Math.hypot(p.x - goal.x, p.z - goal.z) < 2.3 && p.y > goal.y + 0.4 },
      flyover: [
        [0, 22, -125],
        [12, 18, -90],
        [-12, 14, -55],
        [10, 10, -20],
        [0, 8, 16],
      ],
      spawns(n) {
        return spawnGrid(n, { z0: 4, width: 12, perRow: 6, rowGap: 3 });
      },
      checkpoints: [
        { test: (p) => p.z < -40 && p.y > 4, spawn: { x: [-5, 5], y: 7.2, z: [-40, -43] } },
        { test: (p) => p.z < -62 && p.y > 4, spawn: { x: [-5, 5], y: 7.2, z: [-61.2, -62.2] } },
        { test: (p) => p.z < -78 && p.y > 4, spawn: { x: [-5, 5], y: 7.2, z: [-78.5, -81] } },
        { test: (p) => p.z < -92 && p.y > 8, spawn: { x: [-6, 6], y: 10.8, z: [-92.5, -94] } },
      ],
      build(kit) {
        this.kit = kit;
        startArea(kit, { w: 18, d: 18, z: 0 });
        const th = Math.atan2(6, 30);
        const L = Math.hypot(30, 6);
        kit.plat({ p: [0, 3 - 0.5 * Math.cos(th), -24 - 0.5 * Math.sin(th)], s: [16, 1, L], rot: [th, 0, 0], color: '#ffe3f1', color2: '#ffc9e3', tex: 'stripe' });
        kit.pendulum({ pivot: [0, 1.8 + 12, -18], length: 11, ballR: 1.7, amp: 0.95, speed: 1.6, color: COURSE.purple });
        kit.pendulum({ pivot: [0, 4.2 + 12, -30], length: 11, ballR: 1.7, amp: 0.95, speed: 1.75, phase: 2, color: COURSE.blue });
        kit.plat({ p: [0, 5.5, -42], s: [16, 1, 6], color: '#d8ecff', color2: '#bcdcff', skirt: COURSE.blue });
        kit.conveyor({ p: [0, 5.5, -53], s: [14, 1, 16], dir: [0, 1], speed: 3.2, color: COURSE.blue });
        kit.hammer({ pivot: [-3.5, 12.2, -49], arm: 5.2, speed: 1.8, axis: 'z', color: COURSE.red });
        kit.hammer({ pivot: [3.5, 12.2, -56], arm: 5.2, speed: -1.9, phase: 1.4, axis: 'z', color: COURSE.orange });
        kit.plat({ p: [0, 5.5, -62.25], s: [14, 1, 2.5], color: '#fff0c4', color2: '#ffe08a', skirt: COURSE.orange });
        ROWS.forEach((z, k) => {
          for (const side of [-1, 1]) {
            const g = new THREE.Group();
            const m = new THREE.Mesh(new RoundedBoxGeometry(5, 1, 5, 2, 0.3), mat('#ffffff', { map: padTex(side > 0 ? COURSE.mint : COURSE.purple, '#ffffff') }));
            m.receiveShadow = true;
            g.add(m);
            kit.mover({
              object: g,
              colliders: [{ shape: 'box', s: [5, 1, 5] }],
              motion: (t) => ({ p: new THREE.Vector3(rowX(k, side, t), 5.5, z), q: new THREE.Quaternion() }),
            });
          }
        });
        kit.plat({ p: [0, 5.5, -80.25], s: [16, 1, 5.5], color: '#d8ffef', color2: '#b5f5dc', skirt: COURSE.mint });
        kit.plat({ p: [0, 6.6, -84.5], s: [16, 1.2, 3], color: '#e9e1ff', color2: '#d4c6ff', skirt: COURSE.purple });
        kit.plat({ p: [0, 7.8, -87.5], s: [16, 1.2, 3], color: '#e9e1ff', color2: '#d4c6ff', skirt: COURSE.purple });
        kit.plat({ p: [0, 8.1, -99.5], s: [18, 3, 21], color: '#fff5c9', color2: '#ffe48a', skirt: COURSE.orange });
        kit.sweeper({ center: [0, 9.6, -98.5], length: 7, speed: 1.6, arms: 2, color: COURSE.red, poleH: 2 });
        // goal pad
        const pad = new THREE.Mesh(new THREE.CylinderGeometry(2.3, 2.5, 0.5, 32), mat('#ffc83d', { metal: 0.6, rough: 0.25, emissive: '#7a5200', emissiveIntensity: 0.3 }));
        pad.position.set(goal.x, goal.y + 0.25, goal.z);
        kit.group.add(pad);
        kit.cylPlat({ p: [goal.x, goal.y + 0.2, goal.z], radius: 2.4, h: 0.4, color: '#ffc83d', color2: '#ffe48a', skirt: '#ffb300' });
        const star = new THREE.Mesh(new THREE.OctahedronGeometry(0.9, 0), mat('#ffd23f', { metal: 0.7, rough: 0.2, emissive: '#ff9d00', emissiveIntensity: 0.5 }));
        star.position.set(goal.x, goal.y + 3, goal.z);
        kit.group.add(star);
        kit.updaters.push((t) => {
          star.rotation.y = t * 1.5;
          star.position.y = goal.y + 3 + Math.sin(t * 2) * 0.3;
        });
        kit.arch({ p: [0, 9.6, -108.5], width: 8, checker: true, color: COURSE.red, label: 'WIN!' });
        kit.pillar({ p: [0, 0, -101], r: 3, top: 7, bottom: -22, color: COURSE.orange });
        kit.balloon({ p: [-7, 16, -108], color: '#ff6fae' });
        kit.balloon({ p: [7, 16.5, -108], color: '#4cc9f0' });
        this.finishArea = { x: [-1.5, 1.5], z: [-107, -105], y: 11 };
      },
    };
    const nearestSide = (k, x, t) => (Math.abs(rowX(k, -1, t) - x) < Math.abs(rowX(k, 1, t) - x) ? -1 : 1);
    const rowNodes = [];
    const edges = [-62.5, -68.5];
    ROWS.forEach((z, k) => {
      rowNodes.push({
        pf: (t, b) => [Math.max(-5, Math.min(5, b.c.pos.x)), 6, edges[k] + 0.9],
        w: 0,
        wait: (b, t) => {
          const x = b.c.pos.x;
          const side = nearestSide(k, x, t + 0.5);
          return Math.abs(rowX(k, side, t + 0.5) - x) > 1.3;
        },
        waitDist: 2.5,
        jump: true,
        jumpDist: 1.4,
        speed: 0.8,
      });
      rowNodes.push({ pf: (t, b) => [rowX(k, nearestSide(k, b.c.pos.x, t), t), 6, z - 0.3], w: 0, reach: 0.4, speed: 0.6 });
    });
    rowNodes.push({ pf: (t, b) => [b.c.pos.x, 6, -74.6], w: 0, wait: (b) => Math.abs(b.c.pos.x) > 6.5, waitDist: 2.5, jump: true, jumpDist: 1.4, speed: 0.8 });
    course.nav = [
      { p: [0, 0, -9], w: 5 },
      { p: [0, 2, -20], w: 5, lanes: [-5, -2, 2, 5] },
      { p: [0, 5, -36], w: 5, lanes: [-5, -2, 2, 5] },
      { p: [0, 6, -44], w: 5 },
      { p: [0, 6, -60], w: 5, lanes: [-5, 0, 5] },
      ...rowNodes,
      { p: [0, 6, -81.8], w: 5, jump: true, jumpDist: 0.9 },
      { p: [0, 7.2, -84.8], w: 5, jump: true, jumpDist: 0.9 },
      { p: [0, 8.4, -87.8], w: 5, jump: true, jumpDist: 0.9 },
      { p: [0, 9.6, -92.5], w: 4 },
      { p: [0, 9.6, -101], w: 2, lanes: [-5, 5] },
      { p: [0, 10, -106], w: 0.3, final: true },
      { p: [0, 10, -106.5], w: 0.2 },
    ];
    return course;
  },
};
