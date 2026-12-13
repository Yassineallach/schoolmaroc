import * as THREE from 'three';

const MAX = 420;
const CONFETTI_COLS = ['#ff6fae', '#ffd23f', '#4cc9f0', '#8b5cf6', '#3ccf7a', '#ff8c42', '#ffffff'].map((c) => new THREE.Color(c));

// One instanced mesh for every particle in the game: one draw call total.
export class FX {
  constructor(scene) {
    const geo = new THREE.IcosahedronGeometry(0.5, 0);
    const mat = new THREE.MeshStandardMaterial({ roughness: 0.6, vertexColors: false });
    this.mesh = new THREE.InstancedMesh(geo, mat, MAX);
    this.mesh.instanceMatrix.setUsage(THREE.DynamicDrawUsage);
    this.mesh.frustumCulled = false;
    this.mesh.count = 0;
    const colors = new Float32Array(MAX * 3).fill(1);
    this.mesh.instanceColor = new THREE.InstancedBufferAttribute(colors, 3);
    scene.add(this.mesh);
    this.parts = [];
    this.m = new THREE.Matrix4();
    this.q = new THREE.Quaternion();
    this.e = new THREE.Euler();
    this.s = new THREE.Vector3();
    this.p = new THREE.Vector3();
  }

  spawn(x, y, z, vx, vy, vz, life, size, color, grav = -12, flat = false) {
    if (this.parts.length >= MAX) this.parts.shift();
    this.parts.push({ x, y, z, vx, vy, vz, life, max: life, size, color, grav, flat, rx: Math.random() * 6, ry: Math.random() * 6, spin: (Math.random() - 0.5) * 14 });
  }

  dust(pos, groundY) {
    const c = new THREE.Color('#fff4fb');
    for (let i = 0; i < 7; i++) {
      const a = (i / 7) * Math.PI * 2;
      this.spawn(pos.x, groundY + 0.15, pos.z, Math.cos(a) * 3, 0.8 + Math.random(), Math.sin(a) * 3, 0.45, 0.32, c, -2);
    }
  }

  poof(pos) {
    const c = new THREE.Color('#ffffff');
    for (let i = 0; i < 12; i++) {
      const a = Math.random() * Math.PI * 2;
      const u = Math.random() * 2 - 1;
      const r = Math.sqrt(1 - u * u);
      this.spawn(pos.x, pos.y, pos.z, Math.cos(a) * r * 4, u * 4 + 1, Math.sin(a) * r * 4, 0.55, 0.45, c, 0);
    }
  }

  splash(pos, color = '#ff9ad2') {
    const c = new THREE.Color(color);
    for (let i = 0; i < 16; i++) {
      const a = Math.random() * Math.PI * 2;
      const s = 2 + Math.random() * 4;
      this.spawn(pos.x, pos.y, pos.z, Math.cos(a) * s, 6 + Math.random() * 6, Math.sin(a) * s, 0.9, 0.35, c, -20);
    }
  }

  confetti(pos, n = 60, spread = 6) {
    for (let i = 0; i < n; i++) {
      const c = CONFETTI_COLS[i % CONFETTI_COLS.length];
      this.spawn(
        pos.x + (Math.random() - 0.5) * spread,
        pos.y + Math.random() * 2,
        pos.z + (Math.random() - 0.5) * spread,
        (Math.random() - 0.5) * 8,
        8 + Math.random() * 9,
        (Math.random() - 0.5) * 8,
        2.6 + Math.random(),
        0.22,
        c,
        -7,
        true
      );
    }
  }

  clear() {
    this.parts.length = 0;
    this.mesh.count = 0;
  }

  update(dt) {
    const parts = this.parts;
    let n = 0;
    for (let i = parts.length - 1; i >= 0; i--) {
      const p = parts[i];
      p.life -= dt;
      if (p.life <= 0) {
        parts.splice(i, 1);
        continue;
      }
      p.vy += p.grav * dt;
      if (p.flat) {
        p.vx *= 1 - dt * 1.5;
        p.vz *= 1 - dt * 1.5;
        if (p.vy < -2.5) p.vy = -2.5;
      }
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.z += p.vz * dt;
      p.rx += p.spin * dt;
      p.ry += p.spin * 0.7 * dt;
    }
    for (const p of parts) {
      const k = p.life / p.max;
      const sz = p.size * (p.flat ? 1 : 0.4 + 0.6 * k);
      this.e.set(p.rx, p.ry, 0);
      this.q.setFromEuler(this.e);
      if (p.flat) this.s.set(sz, sz * 0.12, sz * 0.7);
      else this.s.set(sz, sz, sz);
      this.p.set(p.x, p.y, p.z);
      this.m.compose(this.p, this.q, this.s);
      this.mesh.setMatrixAt(n, this.m);
      this.mesh.setColorAt(n, p.color);
      n++;
    }
    this.mesh.count = n;
    this.mesh.instanceMatrix.needsUpdate = true;
    if (this.mesh.instanceColor) this.mesh.instanceColor.needsUpdate = true;
  }
}
