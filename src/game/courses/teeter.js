import * as THREE from 'three';
import { RoundedBoxGeometry } from 'three/addons/geometries/RoundedBoxGeometry.js';
import { R, groups, G_OBST, G_CHAR, OBST_GROUPS } from '../physics.js';
import { COURSE, mat, stripeTex, padTex } from '../materials.js';
import { spawnGrid, startArea, finishArea } from './common.js';

const ROWS = [-71, -79, -87];
const AMP = 5.5;
const OMEGA = 0.75;
const rowX = (k, side, t) => side * AMP * Math.sin(OMEGA * t + k * 1.9);
const WALL_Z = [-106, -114, -122, -130];
const wallC = (i, t) => 4.6 * Math.sin(0.85 * t + i * 1.7);

// Race: weighted seesaws → sliding platform rows → sliding walls with a moving gap → crumbling tiles.
export const teeter = {
  id: 'teeter',
  name: 'Teeter Trouble',
  type: 'race',
  desc: 'Balance on the seesaws, time your hops and squeeze through the sliding walls.',
  tip: 'Wait for a platform to line up before you jump.',
  create() {
    const course = {
      mode: 'race',
      killY: -8,
      seaY: -12,
      finish: { z: -172, minY: -1.5 },
      timeLimit: 160,
      flyover: [
        [0, 12, -190],
        [-14, 14, -140],
        [12, 14, -95],
        [-10, 12, -45],
        [0, 8, 16],
      ],
      spawns(n) {
        return spawnGrid(n, { z0: 6, width: 19 });
      },
      checkpoints: [
        { test: (p) => p.z < -57 && p.y > -2, spawn: { x: [-6, 6], y: 1.2, z: [-58, -63] } },
        { test: (p) => p.z < -93 && p.y > -2, spawn: { x: [-6, 6], y: 1.2, z: [-94, -98] } },
        { test: (p) => p.z < -139 && p.y > -2, spawn: { x: [-7, 7], y: 1.2, z: [-135, -138] } },
      ],
      tiles: [],
      build(kit) {
        this.kit = kit;
        const world = kit.world;
        startArea(kit, { w: 24, d: 18, z: 0 });

        // --- seesaws (real hinged rigid bodies with a self-levelling motor)
        const seeGroups = groups(G_OBST, G_CHAR);
        for (const x of [-5, 5]) {
          for (const z of [-17, -33, -49]) {
            const body = world.createRigidBody(R.RigidBodyDesc.dynamic().setTranslation(x, -0.3, z).setAngularDamping(1.5).setLinearDamping(0.3).setCanSleep(false));
            const col = world.createCollider(R.ColliderDesc.cuboid(2.5, 0.3, 6.5).setDensity(0.35).setFriction(0.7).setCollisionGroups(seeGroups), body);
            const anchor = world.createRigidBody(R.RigidBodyDesc.fixed().setTranslation(x, -0.3, z));
            const joint = world.createImpulseJoint(R.JointData.revolute({ x: 0, y: 0, z: 0 }, { x: 0, y: 0, z: 0 }, { x: 1, y: 0, z: 0 }), anchor, body, true);
            joint.setLimits(-0.22, 0.22);
            joint.configureMotorModel(R.MotorModel.ForceBased);
            joint.configureMotorPosition(0, 1700, 380);
            const g = new THREE.Group();
            const top = new THREE.Mesh(new RoundedBoxGeometry(5, 0.6, 13, 2, 0.2), mat('#ffffff', { map: stripeTex(COURSE.yellow, '#fff3b8', 6, true), rough: 0.45 }));
            top.receiveShadow = true;
            top.castShadow = true;
            g.add(top);
            kit.group.add(g);
            kit.dynamics.push({ body, object: g });
            // fulcrum
            const ful = new THREE.Mesh(new THREE.CylinderGeometry(0.7, 0.7, 4.6, 3), mat(COURSE.orange));
            ful.rotation.z = Math.PI / 2;
            ful.rotation.x = Math.PI;
            ful.position.set(x, -1.1, z);
            kit.group.add(ful);
            kit.pillar({ p: [x, 0, z], r: 0.8, top: -1.4, bottom: -22, color: COURSE.orange });
          }
          for (const z of [-25, -41]) kit.plat({ p: [x, -0.6, z], s: [5, 1.2, 2.4], color: '#e9e1ff', color2: '#d4c6ff', skirt: COURSE.purple });
        }
        kit.plat({ p: [0, -0.5, -61], s: [16, 1, 10], color: '#d8ffef', color2: '#b5f5dc', skirt: COURSE.mint });

        // --- sliding platform rows
        ROWS.forEach((z, k) => {
          for (const side of [-1, 1]) {
            const g = new THREE.Group();
            const m = new THREE.Mesh(new RoundedBoxGeometry(5, 1, 5, 2, 0.3), mat('#ffffff', { map: padTex(side > 0 ? COURSE.blue : COURSE.purple, '#ffffff'), rough: 0.45 }));
            m.receiveShadow = true;
            g.add(m);
            const under = new THREE.Mesh(new THREE.ConeGeometry(1.8, 2, 4), mat(side > 0 ? COURSE.blue : COURSE.purple));
            under.rotation.x = Math.PI;
            under.rotation.y = Math.PI / 4;
            under.position.y = -1.4;
            g.add(under);
            const base = new THREE.Vector3(0, -0.5, z);
            kit.mover({
              object: g,
              colliders: [{ shape: 'box', s: [5, 1, 5] }],
              motion: (t) => ({ p: new THREE.Vector3(rowX(k, side, t), base.y, base.z), q: new THREE.Quaternion() }),
            });
          }
        });
        kit.plat({ p: [0, -0.5, -96], s: [16, 1, 8], color: '#ffe3f1', color2: '#ffc9e3' });

        // --- sliding walls
        kit.plat({ p: [0, -0.5, -120], s: [20, 1, 40], color: '#d8ecff', color2: '#bcdcff', skirt: COURSE.blue, tex: 'stripe' });
        WALL_Z.forEach((z, i) => {
          const g = new THREE.Group();
          const wm = mat('#ffffff', { map: stripeTex(i % 2 ? COURSE.red : COURSE.purple, '#ffffff', 6, true), rough: 0.4 });
          for (const s of [-1, 1]) {
            const w = new THREE.Mesh(new RoundedBoxGeometry(14, 3, 1.2, 2, 0.3), wm);
            w.position.set(s * (1.6 + 7), 1.5, 0);
            w.castShadow = true;
            g.add(w);
          }
          kit.mover({
            object: g,
            colliders: [
              { shape: 'box', s: [14, 3, 1.2], p: [-8.6, 1.5, 0] },
              { shape: 'box', s: [14, 3, 1.2], p: [8.6, 1.5, 0] },
            ],
            motion: (t) => ({ p: new THREE.Vector3(wallC(i, t), 0, z), q: new THREE.Quaternion() }),
          });
        });
        for (const s of [-1, 1]) kit.wall({ p: [s * 10.4, 1.5, -120], s: [0.8, 3, 40], color: COURSE.purple, r: 0.35 });

        // --- crumbling tiles
        const tileGeo = new RoundedBoxGeometry(3.6, 1, 3.6, 2, 0.25);
        for (let r = 0; r < 6; r++)
          for (let cI = 0; cI < 5; cI++) {
            const x = -8 + cI * 4;
            const z = -142 - r * 4;
            const material = new THREE.MeshStandardMaterial({ color: (r + cI) % 2 ? '#ffd23f' : '#ffb347', roughness: 0.45 });
            const mesh = new THREE.Mesh(tileGeo, material);
            mesh.receiveShadow = true;
            mesh.position.set(x, -0.5, z);
            kit.group.add(mesh);
            const body = world.createRigidBody(R.RigidBodyDesc.kinematicPositionBased().setTranslation(x, -0.5, z));
            const tile = { x, z, y: -0.5, mesh, body, state: 'idle', t: 0, base: material.color.clone() };
            const col = world.createCollider(R.ColliderDesc.cuboid(1.8, 0.5, 1.8).setCollisionGroups(OBST_GROUPS), body);
            kit.game.surfaces.set(col.handle, { tile });
            this.tiles.push(tile);
          }
        this.finishArea = finishArea(kit, { z: -168, y: 0, w: 24, len: 20, lineZ: -172 });
        this.finishArea.y = 1.2;
      },
      onTileTouched(tile) {
        if (tile.state === 'idle') {
          tile.state = 'shake';
          tile.t = 0;
        }
      },
      update(t, dt) {
        for (const tile of this.tiles) {
          tile.t += dt;
          let y = tile.y;
          let x = tile.x;
          if (tile.state === 'shake') {
            x += Math.sin(tile.t * 60) * 0.06;
            tile.mesh.material.color.copy(tile.base).lerp(new THREE.Color('#ff4d6d'), Math.min(1, tile.t / 0.6));
            if (tile.t > 0.65) {
              tile.state = 'fall';
              tile.t = 0;
            }
          } else if (tile.state === 'fall') {
            y = tile.y - 6 * tile.t * tile.t;
            if (tile.t > 1.6) {
              tile.state = 'gone';
              tile.t = 0;
            }
          } else if (tile.state === 'gone') {
            y = tile.y - 20;
            if (tile.t > 3.2) {
              tile.state = 'rise';
              tile.t = 0;
              tile.mesh.material.color.copy(tile.base);
            }
          } else if (tile.state === 'rise') {
            const k = Math.min(1, tile.t / 0.6);
            y = tile.y - (1 - k) * 6;
            if (k >= 1) tile.state = 'idle';
          }
          tile.body.setNextKinematicTranslation({ x, y, z: tile.z });
          tile.mesh.position.set(x, y, tile.z);
          tile.mesh.visible = tile.state !== 'gone';
        }
      },
    };

    // Navigation through the moving rows: wait at the edge until a platform lines up, then hop.
    const nearestSide = (k, x, t) => (Math.abs(rowX(k, -1, t) - x) < Math.abs(rowX(k, 1, t) - x) ? -1 : 1);
    const rowNodes = [];
    const edges = [-66, -73.6, -81.6, -89.6];
    ROWS.forEach((z, k) => {
      rowNodes.push({
        pf: (t, b) => [b.c.pos.x, 0, edges[k] + 0.9],
        w: 0,
        wait: (b, t) => {
          const x = b.c.pos.x;
          const side = nearestSide(k, x, t + 0.5);
          return Math.abs(rowX(k, side, t + 0.5) - x) > 1.3 - b.p.skill * 0.3;
        },
        waitDist: 2.5,
        jump: true,
        jumpDist: 1.4,
        speed: 0.8,
      });
      rowNodes.push({
        pf: (t, b) => [rowX(k, nearestSide(k, b.c.pos.x, t), t), 0, z - 0.3],
        w: 0,
        reach: 0.4,
        speed: 0.6,
      });
    });
    rowNodes.push({
      pf: (t, b) => [b.c.pos.x, 0, edges[3] + 0.9],
      w: 0,
      wait: (b) => Math.abs(b.c.pos.x) > 6.5,
      waitDist: 2.5,
      jump: true,
      jumpDist: 1.4,
      speed: 0.8,
    });

    const wallNodes = [];
    WALL_Z.forEach((z, i) => {
      wallNodes.push({ pf: (t) => [wallC(i, t + 0.35), 0, z + 2.2], w: 0, reach: 0.3 });
      wallNodes.push({ pf: (t) => [wallC(i, t + 0.15), 0, z - 0.9], w: 0, reach: 0.5 });
    });

    course.nav = [
      { p: [0, 0, -6], w: 7 },
      {
        choose: [
          [{ p: [-5, 0, -10], w: 1.2 }, { p: [-5, 0, -25], w: 1.2 }, { p: [-5, 0, -41], w: 1.2 }, { p: [-5, 0, -57], w: 1.2 }],
          [{ p: [5, 0, -10], w: 1.2 }, { p: [5, 0, -25], w: 1.2 }, { p: [5, 0, -41], w: 1.2 }, { p: [5, 0, -57], w: 1.2 }],
        ],
      },
      { p: [0, 0, -62], w: 4 },
      ...rowNodes,
      { p: [0, 0, -96], w: 4 },
      { p: [0, 0, -101], w: 3 },
      ...wallNodes,
      { p: [0, 0, -137], w: 5 },
      { p: [0, 0, -141], w: 6, lanes: [-8, -4, 0, 4, 8] },
      { p: [0, 0, -152], w: 6, lanes: [-8, -4, 0, 4, 8] },
      { p: [0, 0, -164], w: 6, lanes: [-8, -4, 0, 4, 8] },
      { p: [0, 0, -174], w: 5, final: true },
      { p: [0, 0, -180], w: 7 },
    ];
    return course;
  },
};
