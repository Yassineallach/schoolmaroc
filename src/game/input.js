// Touch joystick + action buttons + camera drag, plus keyboard/mouse for desktop play.
export class Input {
  constructor(root, cam) {
    this.root = root;
    this.cam = cam;
    this.move = { x: 0, y: 0 };
    this.jump = false;
    this.dive = false;
    this.grab = false;
    this.keys = new Set();
    this.enabled = false;
    this.joy = { id: null, ox: 0, oy: 0 };
    this.camPtr = { id: null, x: 0, y: 0 };
    this.mouseDrag = null;

    this.zone = root.querySelector('#joyZone');
    this.base = root.querySelector('#joyBase');
    this.knob = root.querySelector('#joyKnob');
    this.camZone = root.querySelector('#camZone');
    this.radius = 56;

    const btn = (id, down, up) => {
      const el = root.querySelector(id);
      el.addEventListener('pointerdown', (e) => {
        e.preventDefault();
        e.stopPropagation();
        el.classList.add('down');
        el.setPointerCapture?.(e.pointerId);
        down();
      });
      const release = (e) => {
        el.classList.remove('down');
        up?.();
      };
      el.addEventListener('pointerup', release);
      el.addEventListener('pointercancel', release);
      el.addEventListener('lostpointercapture', release);
    };
    btn('#btnJump', () => (this.jump = true));
    btn('#btnDive', () => (this.dive = true));
    btn(
      '#btnGrab',
      () => (this.grabTouch = true),
      () => (this.grabTouch = false)
    );

    this.zone.addEventListener('pointerdown', (e) => this.joyStart(e));
    this.zone.addEventListener('pointermove', (e) => this.joyMove(e));
    this.zone.addEventListener('pointerup', (e) => this.joyEnd(e));
    this.zone.addEventListener('pointercancel', (e) => this.joyEnd(e));

    this.camZone.addEventListener('pointerdown', (e) => {
      if (this.camPtr.id !== null) return;
      this.camPtr = { id: e.pointerId, x: e.clientX, y: e.clientY };
      this.camZone.setPointerCapture?.(e.pointerId);
    });
    this.camZone.addEventListener('pointermove', (e) => {
      if (e.pointerId !== this.camPtr.id) return;
      const dx = e.clientX - this.camPtr.x;
      const dy = e.clientY - this.camPtr.y;
      this.camPtr.x = e.clientX;
      this.camPtr.y = e.clientY;
      this.cam.rotate(dx * 1.3, dy * 1.3);
    });
    const camEnd = (e) => {
      if (e.pointerId === this.camPtr.id) this.camPtr.id = null;
    };
    this.camZone.addEventListener('pointerup', camEnd);
    this.camZone.addEventListener('pointercancel', camEnd);

    window.addEventListener('keydown', (e) => {
      if (e.repeat) return;
      const k = e.key.toLowerCase();
      this.keys.add(k);
      if (!this.enabled) return;
      if (k === ' ') {
        this.jump = true;
        e.preventDefault();
      }
      if (k === 'shift' || k === 'c' || k === 'control') this.dive = true;
    });
    window.addEventListener('keyup', (e) => this.keys.delete(e.key.toLowerCase()));
    window.addEventListener('blur', () => this.keys.clear());
  }

  joyStart(e) {
    if (this.joy.id !== null) return;
    e.preventDefault();
    const r = this.zone.getBoundingClientRect();
    this.joy = { id: e.pointerId, ox: e.clientX, oy: e.clientY };
    this.zone.setPointerCapture?.(e.pointerId);
    this.base.style.left = `${e.clientX - r.left}px`;
    this.base.style.top = `${e.clientY - r.top}px`;
    this.base.classList.add('active');
    this.knob.style.transform = 'translate(-50%,-50%)';
  }

  joyMove(e) {
    if (e.pointerId !== this.joy.id) return;
    let dx = e.clientX - this.joy.ox;
    let dy = e.clientY - this.joy.oy;
    const d = Math.hypot(dx, dy);
    if (d > this.radius) {
      // drag the base along so the stick never feels stuck at the rim
      const over = d - this.radius;
      this.joy.ox += (dx / d) * over;
      this.joy.oy += (dy / d) * over;
      const r = this.zone.getBoundingClientRect();
      this.base.style.left = `${this.joy.ox - r.left}px`;
      this.base.style.top = `${this.joy.oy - r.top}px`;
      dx = e.clientX - this.joy.ox;
      dy = e.clientY - this.joy.oy;
    }
    this.knob.style.transform = `translate(calc(-50% + ${dx}px), calc(-50% + ${dy}px))`;
    const k = Math.min(1, Math.hypot(dx, dy) / this.radius);
    const dl = Math.hypot(dx, dy) || 1;
    // small dead zone, then full speed quickly: easier on phones
    const mag = k < 0.12 ? 0 : Math.min(1, (k - 0.12) / 0.6);
    this.move.x = (dx / dl) * mag;
    this.move.y = (-dy / dl) * mag;
  }

  joyEnd(e) {
    if (e.pointerId !== this.joy.id) return;
    this.joy.id = null;
    this.move.x = this.move.y = 0;
    this.base.classList.remove('active');
    this.knob.style.transform = 'translate(-50%,-50%)';
  }

  // Returns the world-space move vector for this frame.
  sample() {
    let x = this.move.x;
    let y = this.move.y;
    const K = this.keys;
    if (K.has('w') || K.has('arrowup') || K.has('z')) y += 1;
    if (K.has('s') || K.has('arrowdown')) y -= 1;
    if (K.has('a') || K.has('arrowleft') || K.has('q')) x -= 1;
    if (K.has('d') || K.has('arrowright')) x += 1;
    const l = Math.hypot(x, y);
    if (l > 1) {
      x /= l;
      y /= l;
    }
    if (K.has('j')) this.cam.rotate(-6, 0);
    if (K.has('l')) this.cam.rotate(6, 0);
    const f = this.cam.forward();
    const r = this.cam.right();
    this.grab = !!this.grabTouch || K.has('e') || K.has('f');
    return { x: f.x * y + r.x * x, z: f.z * y + r.z * x, mag: Math.min(1, l) };
  }

  reset() {
    this.move.x = this.move.y = 0;
    this.jump = this.dive = false;
    this.grabTouch = false;
    this.joy.id = null;
    this.camPtr.id = null;
    this.base.classList.remove('active');
  }
}
