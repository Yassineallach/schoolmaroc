// Fully synthesized audio: original tunes played by a small step sequencer, and procedural SFX.

const midi = (n) => 440 * Math.pow(2, (n - 69) / 12);

// Scale-degree melodies (0 = root, 7 = octave), '-' = rest, written for this game.
const TRACKS = {
  menu: {
    bpm: 108,
    root: 60,
    scale: [0, 2, 4, 5, 7, 9, 11],
    chords: [[0, 2, 4], [5, 7, 9], [3, 5, 7], [4, 6, 8]],
    lead: '0 - 2 4 - 4 2 - | 5 - 4 2 - 0 - - | 3 - 5 7 - 5 3 - | 4 - 2 1 - - - -',
    swing: 0.12,
    drums: 'k-h-s-h-k-h-s-hh',
    leadWave: 'triangle',
  },
  race: {
    bpm: 150,
    root: 65,
    scale: [0, 2, 4, 5, 7, 9, 11],
    chords: [[0, 2, 4], [5, 7, 9], [3, 5, 7], [4, 6, 8]],
    lead: '4 4 - 2 4 - 7 - | 6 - 4 - 5 4 2 - | 3 3 - 5 7 - 5 3 | 4 - 6 - 8 - 7 - | 4 4 - 2 4 - 7 - | 9 - 8 7 6 - 4 - | 5 - 3 - 4 2 1 - | 0 - - - 7 - - -',
    swing: 0,
    drums: 'k-hsk-hsk-hsk-ss',
    leadWave: 'square',
  },
  survival: {
    bpm: 138,
    root: 62,
    scale: [0, 2, 3, 5, 7, 8, 10],
    chords: [[0, 2, 4], [5, 7, 9], [6, 8, 10], [4, 6, 8]],
    lead: '0 - 4 - 3 2 0 - | 2 - 4 5 4 - 2 - | 5 - 4 - 3 - 2 3 | 4 - - 6 4 - - - ',
    swing: 0,
    drums: 'k-hsk-hhk-hsk-hs',
    leadWave: 'sawtooth',
  },
  final: {
    bpm: 160,
    root: 57,
    scale: [0, 2, 3, 5, 7, 8, 11],
    chords: [[0, 2, 4], [3, 5, 7], [5, 7, 9], [4, 6, 8]],
    lead: '7 - 7 6 7 - 4 - | 5 - 5 4 5 - 2 - | 3 4 5 - 7 - 8 - | 7 - 6 - 4 - - - | 7 - 7 6 7 - 9 - | 8 - 7 - 5 - 4 - | 3 - 4 - 5 6 7 - | 7 - - - 0 - - -',
    swing: 0,
    drums: 'k-hsk-hsk-hsk-ks',
    leadWave: 'square',
  },
  results: {
    bpm: 120,
    root: 67,
    scale: [0, 2, 4, 5, 7, 9, 11],
    chords: [[0, 2, 4], [3, 5, 7], [4, 6, 8], [0, 2, 4]],
    lead: '0 2 4 - 7 - 4 - | 5 - 7 - 9 - - - | 4 5 6 - 8 - 6 - | 7 - - - - - - -',
    swing: 0.1,
    drums: 'k---s---k-k-s---',
    leadWave: 'triangle',
  },
};

export class Audio {
  constructor() {
    this.ctx = null;
    this.musicVol = 0.6;
    this.sfxVol = 0.8;
    this.track = null;
    this.step = 0;
    this.nextTime = 0;
    this.timer = null;
    this.listener = { x: 0, y: 0, z: 0 };
    this.last = {};
    this.pendingTrack = null;
  }

  // Must be called from a user gesture (browsers block audio until then).
  unlock() {
    if (this.ctx) {
      if (this.ctx.state === 'suspended') this.ctx.resume();
      return;
    }
    const AC = window.AudioContext || window.webkitAudioContext;
    if (!AC) return;
    this.ctx = new AC();
    this.master = this.ctx.createGain();
    this.master.connect(this.ctx.destination);
    const comp = this.ctx.createDynamicsCompressor();
    comp.threshold.value = -14;
    comp.ratio.value = 4;
    comp.connect(this.master);
    this.musicGain = this.ctx.createGain();
    this.musicGain.gain.value = this.musicVol * 0.5;
    this.musicGain.connect(comp);
    this.sfxGain = this.ctx.createGain();
    this.sfxGain.gain.value = this.sfxVol;
    this.sfxGain.connect(comp);
    // shared noise buffer
    const len = this.ctx.sampleRate;
    this.noise = this.ctx.createBuffer(1, len, this.ctx.sampleRate);
    const d = this.noise.getChannelData(0);
    for (let i = 0; i < len; i++) d[i] = Math.random() * 2 - 1;
    if (this.pendingTrack) this.playMusic(this.pendingTrack);
    document.addEventListener('visibilitychange', () => {
      if (!this.ctx) return;
      if (document.hidden) this.ctx.suspend();
      else this.ctx.resume();
    });
  }

  setVolumes(music, sfx) {
    this.musicVol = music;
    this.sfxVol = sfx;
    if (!this.ctx) return;
    this.musicGain.gain.setTargetAtTime(music * 0.5, this.ctx.currentTime, 0.05);
    this.sfxGain.gain.setTargetAtTime(sfx, this.ctx.currentTime, 0.05);
  }

  setListener(p) {
    this.listener.x = p.x;
    this.listener.y = p.y;
    this.listener.z = p.z;
  }

  // ---------- music ----------

  playMusic(name) {
    if (!this.ctx) {
      this.pendingTrack = name;
      return;
    }
    if (this.track && this.track.name === name) return;
    this.stopMusic();
    const def = TRACKS[name];
    if (!def) return;
    const bars = def.lead.split('|').map((b) => b.trim().split(/\s+/));
    this.track = { name, def, lead: bars.flat(), bars: bars.length };
    this.step = 0;
    this.nextTime = this.ctx.currentTime + 0.08;
    this.timer = setInterval(() => this.schedule(), 25);
  }

  stopMusic() {
    if (this.timer) clearInterval(this.timer);
    this.timer = null;
    this.track = null;
  }

  schedule() {
    if (!this.track || !this.ctx) return;
    const { def, lead } = this.track;
    const stepDur = 60 / def.bpm / 2; // eighth notes
    while (this.nextTime < this.ctx.currentTime + 0.15) {
      const s = this.step;
      let t = this.nextTime;
      if (def.swing && s % 2 === 1) t += stepDur * def.swing;
      const bar = Math.floor(s / 8);
      const chord = def.chords[bar % def.chords.length];
      const deg = (d) => {
        const o = Math.floor(d / 7);
        const i = ((d % 7) + 7) % 7;
        return def.root + def.scale[i] + o * 12;
      };
      // lead
      const n = lead[s % lead.length];
      if (n !== '-' && n !== undefined) this.note(midi(deg(parseInt(n, 10)) + 12), t, stepDur * 1.6, def.leadWave, 0.11, 'lead');
      // bass on beats
      if (s % 2 === 0) this.note(midi(deg(chord[0]) - 24 + (s % 4 === 2 ? 7 : 0)), t, stepDur * 0.9, 'triangle', 0.26, 'bass');
      // chord stabs on off-beats
      if (s % 4 === 2) for (const c of chord) this.note(midi(deg(c)), t, stepDur * 0.7, 'square', 0.028, 'pad');
      // drums (16 sixteenth pattern mapped onto 8th steps x2)
      const dpat = def.drums;
      const d1 = dpat[(s * 2) % dpat.length];
      const d2 = dpat[(s * 2 + 1) % dpat.length];
      this.drum(d1, t);
      this.drum(d2, t + stepDur / 2);
      this.nextTime += stepDur;
      this.step++;
    }
  }

  note(freq, t, dur, wave, vol, kind) {
    const c = this.ctx;
    const o = c.createOscillator();
    const g = c.createGain();
    o.type = wave;
    o.frequency.setValueAtTime(freq, t);
    let out = g;
    if (wave === 'square' || wave === 'sawtooth') {
      const f = c.createBiquadFilter();
      f.type = 'lowpass';
      f.frequency.setValueAtTime(kind === 'pad' ? 1800 : 2600, t);
      f.frequency.exponentialRampToValueAtTime(kind === 'pad' ? 700 : 1100, t + dur);
      g.connect(f);
      out = f;
    }
    if (kind === 'lead') {
      const lfo = c.createOscillator();
      const lg = c.createGain();
      lfo.frequency.value = 5.5;
      lg.gain.value = freq * 0.006;
      lfo.connect(lg);
      lg.connect(o.frequency);
      lfo.start(t);
      lfo.stop(t + dur + 0.05);
    }
    g.gain.setValueAtTime(0.0001, t);
    g.gain.exponentialRampToValueAtTime(vol, t + 0.01);
    g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
    o.connect(g);
    out.connect(this.musicGain);
    o.start(t);
    o.stop(t + dur + 0.02);
  }

  drum(ch, t) {
    if (!ch || ch === '-') return;
    const c = this.ctx;
    if (ch === 'k') {
      const o = c.createOscillator();
      const g = c.createGain();
      o.frequency.setValueAtTime(150, t);
      o.frequency.exponentialRampToValueAtTime(45, t + 0.12);
      g.gain.setValueAtTime(0.5, t);
      g.gain.exponentialRampToValueAtTime(0.001, t + 0.18);
      o.connect(g);
      g.connect(this.musicGain);
      o.start(t);
      o.stop(t + 0.2);
    } else {
      const src = c.createBufferSource();
      src.buffer = this.noise;
      const f = c.createBiquadFilter();
      const g = c.createGain();
      if (ch === 'h') {
        f.type = 'highpass';
        f.frequency.value = 7000;
        g.gain.setValueAtTime(0.09, t);
        g.gain.exponentialRampToValueAtTime(0.001, t + 0.04);
      } else {
        f.type = 'bandpass';
        f.frequency.value = 1800;
        f.Q.value = 0.8;
        g.gain.setValueAtTime(0.28, t);
        g.gain.exponentialRampToValueAtTime(0.001, t + 0.14);
      }
      src.connect(f);
      f.connect(g);
      g.connect(this.musicGain);
      src.start(t, Math.random() * 0.5);
      src.stop(t + 0.16);
    }
  }

  // ---------- sfx ----------

  play(name, pos = null, vol = 1) {
    if (!this.ctx || this.ctx.state !== 'running') return;
    let k = vol;
    if (pos) {
      const d = Math.hypot(pos.x - this.listener.x, pos.y - this.listener.y, pos.z - this.listener.z);
      k *= Math.max(0, 1 - d / 38);
      if (k < 0.05) return;
    }
    const now = this.ctx.currentTime;
    if (this.last[name] && now - this.last[name] < 0.045) return;
    this.last[name] = now;
    const fn = SFX[name];
    if (fn) fn(this, now, k);
  }

  tone(t, { wave = 'sine', f0, f1, dur, vol = 0.3, attack = 0.005, filter = null }) {
    const c = this.ctx;
    const o = c.createOscillator();
    const g = c.createGain();
    o.type = wave;
    o.frequency.setValueAtTime(f0, t);
    if (f1) o.frequency.exponentialRampToValueAtTime(f1, t + dur);
    g.gain.setValueAtTime(0.0001, t);
    g.gain.exponentialRampToValueAtTime(vol, t + attack);
    g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
    o.connect(g);
    if (filter) {
      const f = c.createBiquadFilter();
      f.type = 'lowpass';
      f.frequency.value = filter;
      g.connect(f);
      f.connect(this.sfxGain);
    } else g.connect(this.sfxGain);
    o.start(t);
    o.stop(t + dur + 0.02);
  }

  noiseHit(t, { dur, vol = 0.3, type = 'lowpass', f0 = 1200, f1 = null, q = 1 }) {
    const c = this.ctx;
    const src = c.createBufferSource();
    src.buffer = this.noise;
    const f = c.createBiquadFilter();
    f.type = type;
    f.frequency.setValueAtTime(f0, t);
    if (f1) f.frequency.exponentialRampToValueAtTime(f1, t + dur);
    f.Q.value = q;
    const g = c.createGain();
    g.gain.setValueAtTime(vol, t);
    g.gain.exponentialRampToValueAtTime(0.001, t + dur);
    src.connect(f);
    f.connect(g);
    g.connect(this.sfxGain);
    src.start(t, Math.random() * 0.5);
    src.stop(t + dur + 0.02);
  }
}

const SFX = {
  jump: (a, t, k) => a.tone(t, { wave: 'sine', f0: 260, f1: 720, dur: 0.16, vol: 0.22 * k }),
  land: (a, t, k) => {
    a.tone(t, { wave: 'sine', f0: 140, f1: 55, dur: 0.12, vol: 0.3 * k });
    a.noiseHit(t, { dur: 0.08, vol: 0.12 * k, f0: 600 });
  },
  bounce: (a, t, k) => {
    a.tone(t, { wave: 'sine', f0: 180, f1: 980, dur: 0.32, vol: 0.28 * k });
    a.tone(t + 0.04, { wave: 'triangle', f0: 360, f1: 1400, dur: 0.25, vol: 0.12 * k });
  },
  dive: (a, t, k) => a.noiseHit(t, { dur: 0.25, vol: 0.2 * k, type: 'bandpass', f0: 600, f1: 2400, q: 1.5 }),
  hit: (a, t, k) => {
    a.tone(t, { wave: 'square', f0: 220, f1: 70, dur: 0.18, vol: 0.18 * k, filter: 1400 });
    a.noiseHit(t, { dur: 0.12, vol: 0.22 * k, f0: 2000, f1: 300 });
  },
  grab: (a, t, k) => a.tone(t, { wave: 'triangle', f0: 520, f1: 380, dur: 0.08, vol: 0.18 * k }),
  splash: (a, t, k) => {
    a.noiseHit(t, { dur: 0.5, vol: 0.32 * k, f0: 2600, f1: 300 });
    a.tone(t, { wave: 'sine', f0: 600, f1: 120, dur: 0.3, vol: 0.12 * k });
  },
  beep: (a, t) => a.tone(t, { wave: 'square', f0: 660, dur: 0.18, vol: 0.14, filter: 2500 }),
  go: (a, t) => {
    a.tone(t, { wave: 'square', f0: 990, dur: 0.45, vol: 0.16, filter: 3000 });
    a.tone(t, { wave: 'triangle', f0: 1320, dur: 0.45, vol: 0.12 });
  },
  qualify: (a, t) => [0, 4, 7, 12, 16].forEach((n, i) => a.tone(t + i * 0.07, { wave: 'triangle', f0: midi(72 + n), dur: 0.35, vol: 0.22 })),
  qualifyOther: (a, t, k) => a.tone(t, { wave: 'sine', f0: 1320, dur: 0.15, vol: 0.06 * k }),
  eliminated: (a, t) => [0, -1, -2, -4].forEach((n, i) => a.tone(t + i * 0.28, { wave: 'sawtooth', f0: midi(60 + n), f1: midi(60 + n) * (i === 3 ? 0.8 : 0.98), dur: i === 3 ? 0.9 : 0.26, vol: 0.14, filter: 1200 })),
  victory: (a, t) => {
    const seq = [0, 4, 7, 12, 7, 12, 16, 19, 24];
    seq.forEach((n, i) => a.tone(t + i * 0.11, { wave: 'square', f0: midi(67 + n), dur: i === seq.length - 1 ? 1.1 : 0.2, vol: 0.13, filter: 3500 }));
    [0, 4, 7].forEach((n) => a.tone(t + 1.0, { wave: 'triangle', f0: midi(55 + n), dur: 1.4, vol: 0.12 }));
  },
  click: (a, t) => a.tone(t, { wave: 'triangle', f0: 880, f1: 1200, dur: 0.06, vol: 0.12 }),
  whoosh: (a, t) => a.noiseHit(t, { dur: 0.35, vol: 0.14, type: 'bandpass', f0: 400, f1: 3000, q: 0.7 }),
  pop: (a, t) => a.tone(t, { wave: 'sine', f0: 400, f1: 1200, dur: 0.09, vol: 0.18 }),
  unlock: (a, t) => [0, 7, 12, 19].forEach((n, i) => a.tone(t + i * 0.09, { wave: 'triangle', f0: midi(76 + n), dur: 0.4, vol: 0.15 })),
  tileCrack: (a, t, k) => a.tone(t, { wave: 'square', f0: 900, f1: 500, dur: 0.06, vol: 0.05 * k, filter: 2000 }),
};
