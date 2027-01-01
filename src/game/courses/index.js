import { whirly } from './whirly.js';
import { teeter } from './teeter.js';
import { hammer } from './hammer.js';
import { honeycomb, spinzone, finalfall } from './survival.js';
import { summit } from './summit.js';

export const COURSES = [whirly, teeter, hammer, honeycomb, spinzone, summit, finalfall];
export const RACES = [whirly, teeter, hammer];
export const SURVIVALS = [honeycomb, spinzone];
export const FINALS = [summit, finalfall];

export function courseById(id) {
  return COURSES.find((c) => c.id === id);
}

const QUALIFY = {
  classic: {
    generous: [22, 14, 8, 4],
    normal: [20, 12, 6, 3],
    tight: [16, 9, 5, 2],
  },
  quick: {
    generous: [18, 8],
    normal: [16, 6],
    tight: [12, 4],
  },
};

const pick = (a) => a[Math.floor(Math.random() * a.length)];

// Builds the round list for a show: first round is always a race, last is a final.
export function planShow(kind = 'classic', strictness = 'normal') {
  const targets = (QUALIFY[kind] || QUALIFY.classic)[strictness] || QUALIFY[kind].normal;
  const used = new Set();
  const rounds = [];
  targets.forEach((target, i) => {
    let pool;
    if (i === 0) pool = RACES;
    else pool = [...RACES, ...SURVIVALS];
    let options = pool.filter((c) => !used.has(c.id));
    // avoid two survivals in a row and keep the variety
    if (i > 0 && rounds[i - 1].def.type === 'survival') options = options.filter((c) => c.type !== 'survival');
    if (!options.length) options = pool;
    const def = pick(options);
    used.add(def.id);
    rounds.push({ def, target });
  });
  rounds.push({ def: pick(FINALS), target: 1, isFinal: true });
  return rounds;
}
