import * as THREE from 'three';

const _t = new THREE.Vector3();
const _d = new THREE.Vector3();

// Third-person orbit camera with optional automatic re-centring behind the course direction.
export class FollowCam {
  constructor(camera) {
    this.camera = camera;
    this.yaw = 0;
    this.pitch = 0.32;
    this.dist = 9.5;
    this.target = new THREE.Vector3();
    this.smoothTarget = new THREE.Vector3();
    this.lastManual = 0;
    this.sensitivity = 1;
    this.autoAlign = true;
    this.shakeAmt = 0;
    this.mode = 'follow';
    this.fly = null;
  }

  rotate(dx, dy) {
    this.yaw -= dx * 0.005 * this.sensitivity;
    this.pitch = Math.max(-0.15, Math.min(1.2, this.pitch + dy * 0.004 * this.sensitivity));
    this.lastManual = performance.now();
  }

  snap(pos, yaw = 0) {
    this.yaw = yaw;
    this.pitch = 0.32;
    this.smoothTarget.set(pos.x, pos.y, pos.z);
    this.update(0, pos, true);
  }

  forward() {
    return { x: -Math.sin(this.yaw), z: -Math.cos(this.yaw) };
  }

  right() {
    return { x: Math.cos(this.yaw), z: -Math.sin(this.yaw) };
  }

  // Flyover: a list of points the camera glides through while looking ahead along the course.
  startFlyover(points, duration) {
    this.mode = 'fly';
    this.fly = { curve: new THREE.CatmullRomCurve3(points.map((p) => new THREE.Vector3(...p))), t: 0, duration };
  }

  update(dt, targetPos, instant = false, moving = false) {
    const cam = this.camera;
    if (this.mode === 'fly' && this.fly) {
      this.fly.t = Math.min(1, this.fly.t + dt / this.fly.duration);
      const k = this.fly.t;
      const e = k < 0.5 ? 2 * k * k : 1 - Math.pow(-2 * k + 2, 2) / 2;
      const p = this.fly.curve.getPoint(e);
      const look = this.fly.curve.getPoint(Math.min(1, e + 0.06));
      cam.position.copy(p);
      look.y -= 4;
      look.z -= 8;
      cam.lookAt(look);
      return;
    }
    if (this.mode === 'orbit') {
      this.yaw += dt * 0.35;
    }
    if (this.autoAlign && moving && this.mode === 'follow' && performance.now() - this.lastManual > 2500) {
      let d = 0 - this.yaw;
      d = Math.atan2(Math.sin(d), Math.cos(d));
      this.yaw += d * Math.min(1, dt * 0.6);
    }
    _t.set(targetPos.x, targetPos.y, targetPos.z);
    if (instant) this.smoothTarget.copy(_t);
    else {
      const k = 1 - Math.exp(-dt * 10);
      this.smoothTarget.x += (_t.x - this.smoothTarget.x) * k;
      this.smoothTarget.z += (_t.z - this.smoothTarget.z) * k;
      this.smoothTarget.y += (_t.y - this.smoothTarget.y) * (1 - Math.exp(-dt * 5));
    }
    const cp = Math.cos(this.pitch);
    _d.set(Math.sin(this.yaw) * cp, Math.sin(this.pitch), Math.cos(this.yaw) * cp).multiplyScalar(this.dist);
    cam.position.copy(this.smoothTarget).add(_d);
    cam.position.y += 1.2;
    if (this.shakeAmt > 0) {
      this.shakeAmt = Math.max(0, this.shakeAmt - dt * 1.8);
      const s = this.shakeAmt * 0.35;
      cam.position.x += (Math.random() - 0.5) * s;
      cam.position.y += (Math.random() - 0.5) * s;
    }
    _t.copy(this.smoothTarget);
    _t.y += 1.4;
    cam.lookAt(_t);
  }
}
