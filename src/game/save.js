import { DEFAULT_LOOK } from './cosmetics.js';

const KEY = 'wobble-rush-save-v1';

const DEFAULTS = {
  look: { ...DEFAULT_LOOK },
  name: 'You',
  progress: { xp: 0, level: 1, wins: 0, shows: 0, roundsQualified: 0, bestRound: 0 },
  settings: {
    music: 0.6,
    sfx: 0.8,
    quality: 'auto',
    difficulty: 'normal',
    sensitivity: 1,
    autoCam: true,
    showFps: false,
    controlSize: 1,
    leftHanded: false,
    showLength: 'classic',
  },
};

export function xpForLevel(level) {
  return 250 + (level - 1) * 150;
}

export class Save {
  constructor() {
    this.data = structuredClone(DEFAULTS);
    try {
      const raw = localStorage.getItem(KEY);
      if (raw) {
        const d = JSON.parse(raw);
        this.data.look = { ...DEFAULTS.look, ...(d.look || {}) };
        this.data.progress = { ...DEFAULTS.progress, ...(d.progress || {}) };
        this.data.settings = { ...DEFAULTS.settings, ...(d.settings || {}) };
        this.data.name = d.name || DEFAULTS.name;
      }
    } catch (e) {
      console.warn('save load failed', e);
    }
  }

  write() {
    try {
      localStorage.setItem(KEY, JSON.stringify(this.data));
    } catch (e) {
      console.warn('save write failed', e);
    }
  }

  get look() {
    return this.data.look;
  }
  get progress() {
    return this.data.progress;
  }
  get settings() {
    return this.data.settings;
  }

  // Adds XP and returns the list of levels gained.
  addXp(amount) {
    const p = this.data.progress;
    p.xp += amount;
    const gained = [];
    while (p.xp >= xpForLevel(p.level)) {
      p.xp -= xpForLevel(p.level);
      p.level++;
      gained.push(p.level);
    }
    this.write();
    return gained;
  }

  reset() {
    const settings = this.data.settings;
    this.data = structuredClone(DEFAULTS);
    this.data.settings = settings;
    this.write();
  }
}
