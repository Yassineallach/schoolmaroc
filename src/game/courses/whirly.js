import * as THREE from 'three';
import { COURSE, mat, stripeTex } from '../materials.js';
import { spawnGrid, startArea, finishArea } from './common.js';

// Race: sweepers → gap → conveyor with bounce pads or side ramps → pendulum bridge → spinning discs or stepping stones.
export const whirly = {
  id: 'whirly',
  name: 'Whirly Way',
  type: 'race',
  desc: 'Hop the spinning bars, ride the bouncers and dodge the swinging wrecking balls.',
  tip: 'Jump just before a bar reaches you.',
  create() {
    return {
      mode: 'race',
      killY: -8,
      seaY: -12,
      finish: { z: -184, minY: 2.5 },
      timeLimit: 150,
      flyover: [
        [0, 14, -200],
        [14, 16, -150],
        [-12, 16, -100],
        [10, 12, -50],
        [0, 8, 16],
      ],
      spawns(n) {
        return spawnGrid(n, { z0: 6, width: 19 });
      },
      checkpoints: [
        { test: (p) => p.z < -56 && p.y > -3, spawn: { x: [-7, 7], y: 1.2, z: [-57, -60] } },
        { test: (p) => p.z < -86 && p.y > 2.5, spawn: { x: [-10, 10], y: 5.2, z: [-88, -96] } },
        { test: (p) => p.z < -141 && p.y > 2.5, spawn: { x: [-8, 8], y: 5.2, z: [-141.5, -144.5] } },
      ],
      build(kit) {
        this.kit = kit;
        startArea(kit, { w: 24, d: 18, z: 0 });
        // Section 1: sweeper floor
        kit.plat({ p: [0, -0.5, -30.5], s: [22, 1, 43], color: '#d8ecff', color2: '#bcdcff', skirt: COURSE.blue });
        kit.sweeper({ center: [0, 0, -19], length: 10.5, speed: 1.5, arms: 1, color: COURSE.red });
        kit.sweeper({ center: [0, 0, -41], length: 10.5, speed: -1.75, arms: 2, color: COURSE.orange, phase: 0.6 });
        kit.pillar({ p: [-8, 0, -30], top: -1, bottom: -22, color: COURSE.blue });
        kit.pillar({ p: [8, 0, -30], top: -1, bottom: -22, color: COURSE.blue });
        kit.bunting({ from: [-11, 5, -9], to: [-11, 5, -52] });
        kit.bunting({ from: [11, 5, -9], to: [11, 5, -52] });

        // Section 2: gap, conveyor with bounce pads, side lanes with ramps
        kit.conveyor({ p: [0, -0.5, -67.75], s: [18, 1, 24.5], dir: [0, 1], speed: 3.5, color: COURSE.purple });
        for (const sx of [-1, 1]) {
          kit.plat({ p: [sx * 11.25, -0.5, -63.75], s: [4.5, 1, 16.5], color: '#fff0c4', color2: '#ffe08a', skirt: COURSE.orange });
          const th = Math.atan2(4, 12);
          kit.plat({ p: [sx * 11.25, 2 - 0.5 * Math.cos(th), -78 - 0.5 * Math.sin(th)], s: [4.5, 1, Math.hypot(12, 4)], rot: [th, 0, 0], color: '#fff0c4', color2: '#ffe08a', skirt: COURSE.orange, tex: 'stripe' });
        }
        kit.plat({ p: [0, -0.5, -82], s: [18, 1, 4], color: '#e9e1ff', color2: '#d4c6ff', skirt: COURSE.purple });
        for (const x of [-5.5, 0, 5.5]) kit.bouncePad({ p: [x, 0, -82], s: [4, 3.4], power: 16.5, push: [0, -3] });
        kit.plat({ p: [0, 1.5, -94], s: [27, 5, 20], color: '#d8ffef', color2: '#b5f5dc', skirt: COURSE.mint });
        kit.pillar({ p: [0, 0, -68], r: 1.5, top: -1, bottom: -22, color: COURSE.purple });

        // Section 3: pendulum bridge
        kit.plat({ p: [0, 3.4, -122], s: [8, 1.2, 36], color: '#ffe3f1', color2: '#ffc9e3', tex: 'stripe' });
        const zs = [-110, -117, -124, -131];
        zs.forEach((z, i) => kit.pendulum({ pivot: [0, 16, z], length: 11, ballR: 1.6, amp: 1.0, speed: 1.7 + i * 0.08, phase: i * 1.3, color: i % 2 ? COURSE.purple : COURSE.blue }));
        kit.pillar({ p: [0, 0, -122], r: 1.6, top: 2.8, bottom: -22 });

        // Section 4: landing, discs and stones
        kit.plat({ p: [0, 3.4, -143], s: [22, 1.2, 6], color: '#d8ecff', color2: '#bcdcff', skirt: COURSE.blue });
        const discZ = [-151.5, -162.5, -173.5];
        discZ.forEach((z, i) => {
          const g = new THREE.Group();
          const top = new THREE.Mesh(new THREE.CylinderGeometry(4.5, 4.5, 0.5, 36), mat('#ffffff', { map: stripeTex(i % 2 ? COURSE.yellow : COURSE.mint, '#ffffff', 8, true), rough: 0.45 }));
          top.position.y = 0.35;
          top.receiveShadow = true;
          g.add(top);
          const under = new THREE.Mesh(new THREE.CylinderGeometry(4.2, 3.2, 0.9, 36), mat(i % 2 ? COURSE.orange : COURSE.blue));
          under.position.y = -0.3;
          g.add(under);
          const spd = i % 2 ? -1.0 : 0.85;
          const base = new THREE.Vector3(3, 3.4, z);
          kit.mover({
            object: g,
            colliders: [{ shape: 'cyl', r: 4.5, h: 1.2 }],
            motion: (t) => ({ p: base, q: new THREE.Quaternion().setFromAxisAngle(new THREE.Vector3(0, 1, 0), t * spd) }),
          });
          kit.pillar({ p: [3, 0, z], r: 0.9, top: 2.6, bottom: -22, color: COURSE.purple });
        });
        for (let i = 0; i < 8; i++) {
          const z = -149 - i * 4;
          kit.plat({ p: [-7, 2.4, z], s: [2.4, 3.2, 2.6], color: '#fff0c4', color2: '#ffe08a', skirt: COURSE.orange, r: 0.3 });
          kit.pillar({ p: [-7, 0, z], r: 0.5, top: 0.8, bottom: -22, color: COURSE.orange });
        }
        this.finishArea = finishArea(kit, { z: -180, y: 4, w: 26, len: 20, lineZ: -184 });
        this.finishArea.y = 5.2;
      },
      nav: [
        { p: [0, 0, -9], w: 8, lanes: [-8, -5, -3, 3, 5, 8] },
        { p: [0, 0, -30], w: 8, lanes: [-8, -5, -3, 3, 5, 8] },
        { p: [0, 0, -50], w: 7, lanes: [-6, -3, 3, 6] },
        { p: [0, 0, -51.2], w: 7, lanes: [-6, -3, 3, 6], jump: true, jumpDist: 0.9 },
        { p: [0, 0, -58], w: 7 },
        {
          choose: [
            [{ p: [-5.5, 0, -79.5], w: 0.6 }, { p: [-5.5, 0, -82], w: 0.4, reach: 0.2 }],
            [{ p: [0, 0, -79.5], w: 0.6 }, { p: [0, 0, -82], w: 0.4, reach: 0.2 }],
            [{ p: [5.5, 0, -79.5], w: 0.6 }, { p: [5.5, 0, -82], w: 0.4, reach: 0.2 }],
            [{ p: [-11.25, 0, -60], w: 0.6 }, { p: [-11.25, 0, -71], w: 0.8 }, { p: [-11.25, 4, -86], w: 0.8 }],
            [{ p: [11.25, 0, -60], w: 0.6 }, { p: [11.25, 0, -71], w: 0.8 }, { p: [11.25, 4, -86], w: 0.8 }],
          ],
          weights: [3, 3, 3, 1.2, 1.2],
        },
        { p: [0, 4, -95], w: 2.5 },
        { p: [0, 4, -104], w: 1.8 },
        { p: [0, 4, -139], w: 1.8 },
        { p: [0, 4, -144], w: 4 },
        {
          choose: [
            [
              { p: [3, 4, -146], w: 0.8, jump: true, jumpDist: 0.6 },
              { p: [3, 4, -152], w: 1.2 },
              { p: [3, 4, -155.6], w: 0.8, jump: true, jumpDist: 0.8 },
              { p: [3, 4, -163], w: 1.2 },
              { p: [3, 4, -166.6], w: 0.8, jump: true, jumpDist: 0.8 },
              { p: [3, 4, -174], w: 1.2 },
              { p: [3, 4, -177.6], w: 0.8, jump: true, jumpDist: 0.8 },
            ],
            [
              { p: [-7, 4, -145.6], w: 0.2, speed: 0.5, jump: true, jumpDist: 0.4 },
              ...Array.from({ length: 8 }, (_, i) => [
                { p: [-7, 4, -149 - i * 4 + 0.4], w: 0.15, speed: 0.5 },
                { p: [-7, 4, -149 - i * 4 - 0.7], w: 0.15, speed: 0.5, jump: true, jumpDist: 0.4 },
              ]).flat(),
            ],
          ],
          weights: [3, 1.4],
        },
        { p: [0, 4, -186], w: 5, final: true },
        { p: [0, 4, -192], w: 7 },
      ],
    };
  },
};
