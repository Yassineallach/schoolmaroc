import * as THREE from 'three';
import { RoundedBoxGeometry } from 'three/addons/geometries/RoundedBoxGeometry.js';
import { COURSE, mat, stripeTex } from '../materials.js';
import { spawnGrid, startArea, finishArea } from './common.js';

const pistonExt = (t, ph) => {
  // quick punch out, slow retract
  const c = ((t * 0.55 + ph) % 1 + 1) % 1;
  if (c < 0.12) return c / 0.12;
  if (c < 0.35) return 1;
  if (c < 0.75) return 1 - (c - 0.35) / 0.4;
  return 0;
};

// Race: three hammer bridges → twin rolling logs → piston corridor → bounce tiers to the summit.
export const hammer = {
  id: 'hammer',
  name: 'Hammer Heights',
  type: 'race',
  desc: 'Pick a bridge, keep your footing on the rolling logs and dodge the punchers.',
  tip: 'Run against the spin when you are on a log.',
  create() {
    return {
      mode: 'race',
      killY: -8,
      seaY: -12,
      finish: { z: -146, minY: 6 },
      timeLimit: 150,
      flyover: [
        [0, 18, -165],
        [14, 16, -120],
        [-12, 12, -75],
        [10, 12, -30],
        [0, 8, 16],
      ],
      spawns(n) {
        return spawnGrid(n, { z0: 6, width: 19 });
      },
      checkpoints: [
        { test: (p) => p.z < -52 && p.y > -2, spawn: { x: [-8, 8], y: 1.2, z: [-52, -55] } },
        { test: (p) => p.z < -86 && p.y > -2, spawn: { x: [-6, 6], y: 1.2, z: [-86, -89] } },
        { test: (p) => p.z < -123 && p.y > -2, spawn: { x: [-6, 6], y: 1.2, z: [-123, -125.5] } },
        { test: (p) => p.z < -130 && p.y > 3, spawn: { x: [-7, -1], y: 5.2, z: [-130, -132] } },
      ],
      build(kit) {
        this.kit = kit;
        startArea(kit, { w: 24, d: 18, z: 0 });
        // bridges with hammers
        const bridges = [
          { x: -8, hz: [-20, -38], col: COURSE.purple },
          { x: 0, hz: [-26, -44], col: COURSE.blue },
          { x: 8, hz: [-18, -34], col: COURSE.mint },
        ];
        bridges.forEach((b, i) => {
          kit.plat({ p: [b.x, -0.5, -30], s: [3.2, 1, 42], color: '#ffffff', color2: '#eef0ff', skirt: b.col, tex: 'stripe', texScale: 3 });
          b.hz.forEach((z, j) => kit.hammer({ pivot: [b.x, 6.2, z], arm: 5.2, speed: (j % 2 ? -1 : 1) * (1.7 + i * 0.15), phase: i * 1.1 + j * 2, axis: 'z', color: j % 2 ? COURSE.orange : COURSE.red }));
          kit.pillar({ p: [b.x, 0, -30], r: 0.9, top: -1, bottom: -22, color: b.col });
        });
        kit.plat({ p: [0, -0.5, -54], s: [22, 1, 6], color: '#ffe3f1', color2: '#ffc9e3' });

        // rolling logs
        [-3.5, 3.5].forEach((x, i) => {
          const g = new THREE.Group();
          const log = new THREE.Mesh(new THREE.CylinderGeometry(1.6, 1.6, 28, 28, 1), mat('#ffffff', { map: stripeTex(i ? COURSE.yellow : COURSE.mint, '#ffffff', 8), rough: 0.45 }));
          log.material.map.repeat?.set(1, 1);
          log.rotation.x = Math.PI / 2;
          log.receiveShadow = true;
          g.add(log);
          for (const z of [-13, 13]) {
            const cap = new THREE.Mesh(new THREE.TorusGeometry(1.6, 0.18, 8, 28), mat(COURSE.red));
            cap.position.z = z;
            g.add(cap);
          }
          const spd = i ? -0.95 : 0.95;
          const base = new THREE.Vector3(x, -1.6, -71);
          kit.mover({
            object: g,
            colliders: [{ shape: 'cyl', r: 1.6, h: 28, rot: [Math.PI / 2, 0, 0] }],
            motion: (t) => ({ p: base, q: new THREE.Quaternion().setFromAxisAngle(new THREE.Vector3(0, 0, 1), t * spd) }),
          });
        });
        kit.plat({ p: [0, -0.5, -87.5], s: [22, 1, 5], color: '#d8ecff', color2: '#bcdcff', skirt: COURSE.blue });

        // piston corridor
        kit.plat({ p: [0, -0.5, -106], s: [16, 1, 32], color: '#fff0c4', color2: '#ffe08a', skirt: COURSE.orange, tex: 'stripe' });
        const pistons = [
          { z: -95, s: -1, ph: 0 },
          { z: -100, s: 1, ph: 0.35 },
          { z: -105, s: -1, ph: 0.6 },
          { z: -110, s: 1, ph: 0.15 },
          { z: -115, s: -1, ph: 0.8 },
          { z: -115, s: 1, ph: 0.3 },
        ];
        for (const pz of pistons) {
          const g = new THREE.Group();
          const head = new THREE.Mesh(new RoundedBoxGeometry(6, 2.2, 3, 2, 0.4), mat('#ffffff', { map: stripeTex(COURSE.red, '#ffffff', 4, true), rough: 0.4 }));
          head.castShadow = true;
          g.add(head);
          const face = new THREE.Mesh(new THREE.CylinderGeometry(0.9, 0.9, 0.3, 16), mat(COURSE.yellow));
          face.rotation.z = Math.PI / 2;
          face.position.x = -pz.s * 3.05;
          g.add(face);
          const retracted = pz.s * 11.5;
          const extended = pz.s * 4.2;
          const motion = (t) => {
            const e = pistonExt(t, pz.ph);
            return { p: new THREE.Vector3(retracted + (extended - retracted) * e, 1.1, pz.z), q: new THREE.Quaternion() };
          };
          kit.mover({ object: g, colliders: [{ shape: 'box', s: [6, 2.2, 3] }], motion, hit: { power: 13, up: 0.45 }, hazard: { boxes: [{ c: [0, 0, 0], h: [3, 1.1, 1.5] }], radius: 10 } });
        }
        for (const s of [-1, 1]) {
          const housing = kit.wall({ p: [s * 9.2, 1.4, -106], s: [2.4, 2.8, 32], color: COURSE.purple, r: 0.4 });
        }

        // bounce tiers
        kit.plat({ p: [0, -0.5, -125], s: [16, 1, 6], color: '#e9e1ff', color2: '#d4c6ff', skirt: COURSE.purple });
        for (const x of [-4, 4]) kit.bouncePad({ p: [x, 0, -127], s: [3.6, 3], power: 16.5, push: [0, -2.5] });
        kit.plat({ p: [0, 1.5, -134], s: [16, 5, 10], color: '#d8ffef', color2: '#b5f5dc', skirt: COURSE.mint });
        kit.sweeper({ center: [0, 4, -133.5], length: 7.5, speed: 1.4, arms: 1, color: COURSE.purple, height: 0.6 });
        for (const x of [-4, 4]) kit.bouncePad({ p: [x, 4, -137.5], s: [3.6, 2.6], power: 16.5, push: [0, -2.5] });
        this.finishArea = finishArea(kit, { z: -139, y: 8, w: 22, len: 20, lineZ: -146 });
        this.finishArea.y = 9.2;
        kit.pillar({ p: [0, 0, -149], r: 2, top: 7, bottom: -22, color: COURSE.orange });
      },
      nav: [
        { p: [0, 0, -6], w: 6, lanes: [-8, 0, 8] },
        {
          choose: [
            [{ p: [-8, 0, -9.5], w: 0.25 }, { p: [-8, 0, -50.5], w: 0.25 }],
            [{ p: [0, 0, -9.5], w: 0.25 }, { p: [0, 0, -50.5], w: 0.25 }],
            [{ p: [8, 0, -9.5], w: 0.25 }, { p: [8, 0, -50.5], w: 0.25 }],
          ],
        },
        { p: [0, 0, -54], w: 4, lanes: [-3.5, 3.5] },
        {
          choose: [
            [{ p: [-3.5, 0, -57.5], w: 0.1 }, { p: [-3.5, 0, -84.5], w: 0.1 }],
            [{ p: [3.5, 0, -57.5], w: 0.1 }, { p: [3.5, 0, -84.5], w: 0.1 }],
          ],
        },
        { p: [0, 0, -88], w: 4 },
        { p: [0, 0, -92], w: 3, lanes: [-2.5, 0, 2.5] },
        { p: [0, 0, -103], w: 3, lanes: [-2.5, 0, 2.5] },
        { p: [0, 0, -119], w: 3, lanes: [-2.5, 0, 2.5] },
        {
          choose: [
            [{ p: [-4, 0, -124.5], w: 0.5 }, { p: [-4, 0.3, -127], w: 0.4, reach: 0.2 }],
            [{ p: [4, 0, -124.5], w: 0.5 }, { p: [4, 0.3, -127], w: 0.4, reach: 0.2 }],
          ],
        },
        { p: [0, 4, -131], w: 3, lanes: [-4, 4] },
        {
          choose: [
            [{ p: [-4, 4, -136], w: 0.4 }, { p: [-4, 4.3, -137.5], w: 0.3, reach: 0.2 }],
            [{ p: [4, 4, -136], w: 0.4 }, { p: [4, 4.3, -137.5], w: 0.3, reach: 0.2 }],
          ],
        },
        { p: [0, 8, -142], w: 5 },
        { p: [0, 8, -148], w: 5, final: true },
        { p: [0, 8, -153], w: 6 },
      ],
    };
  },
};
