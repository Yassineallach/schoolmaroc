import { COLORS } from './materials.js';

// unlock: { level: n } or { wins: n } ; missing = available from the start
export const COLOR_ITEMS = [
  { id: 'pink', name: 'Bubblegum' },
  { id: 'sky', name: 'Sky' },
  { id: 'yellow', name: 'Lemon' },
  { id: 'green', name: 'Apple' },
  { id: 'orange', name: 'Tangerine' },
  { id: 'purple', name: 'Grape' },
  { id: 'white', name: 'Marshmallow' },
  { id: 'red', name: 'Cherry', unlock: { level: 2 } },
  { id: 'teal', name: 'Lagoon', unlock: { level: 2 } },
  { id: 'lime', name: 'Lime', unlock: { level: 3 } },
  { id: 'blue', name: 'Cobalt', unlock: { level: 3 } },
  { id: 'peach', name: 'Peach', unlock: { level: 4 } },
  { id: 'lilac', name: 'Lilac', unlock: { level: 4 } },
  { id: 'mint', name: 'Mint', unlock: { level: 5 } },
  { id: 'hotpink', name: 'Neon Pink', unlock: { level: 6 } },
  { id: 'navy', name: 'Midnight', unlock: { level: 7 } },
  { id: 'black', name: 'Liquorice', unlock: { level: 8 } },
  { id: 'brown', name: 'Cocoa', unlock: { level: 9 } },
  { id: 'gold', name: 'Gold', unlock: { wins: 1 } },
];

export const PATTERNS = [
  { id: 'solid', name: 'Plain' },
  { id: 'stripes', name: 'Stripes' },
  { id: 'dots', name: 'Polka Dots' },
  { id: 'zigzag', name: 'Zigzag', unlock: { level: 2 } },
  { id: 'checker', name: 'Checkers', unlock: { level: 3 } },
  { id: 'stars', name: 'Stars', unlock: { level: 4 } },
  { id: 'hearts', name: 'Hearts', unlock: { level: 5 } },
  { id: 'split', name: 'Two-Tone', unlock: { level: 6 } },
  { id: 'belly', name: 'Belly Patch', unlock: { level: 3 } },
  { id: 'sparkle', name: 'Sparkles', unlock: { wins: 2 } },
];

export const HATS = [
  { id: 'none', name: 'No Hat' },
  { id: 'beanie', name: 'Pom Beanie' },
  { id: 'propeller', name: 'Propeller Cap' },
  { id: 'cone', name: 'Road Cone', unlock: { level: 2 } },
  { id: 'party', name: 'Party Hat', unlock: { level: 2 } },
  { id: 'cat', name: 'Cat Ears', unlock: { level: 3 } },
  { id: 'bunny', name: 'Bunny Ears', unlock: { level: 4 } },
  { id: 'tophat', name: 'Top Hat', unlock: { level: 5 } },
  { id: 'chef', name: 'Chef Hat', unlock: { level: 6 } },
  { id: 'sprout', name: 'Sprout', unlock: { level: 7 } },
  { id: 'antenna', name: 'Antennae', unlock: { level: 8 } },
  { id: 'viking', name: 'Horned Helm', unlock: { level: 10 } },
  { id: 'halo', name: 'Halo', unlock: { wins: 2 } },
  { id: 'crown', name: 'Champion Crown', unlock: { wins: 1 } },
];

export const ACCESSORIES = [
  { id: 'none', name: 'Nothing' },
  { id: 'scarf', name: 'Scarf' },
  { id: 'bowtie', name: 'Bow Tie' },
  { id: 'glasses', name: 'Round Glasses', unlock: { level: 2 } },
  { id: 'mustache', name: 'Mustache', unlock: { level: 3 } },
  { id: 'backpack', name: 'Backpack', unlock: { level: 4 } },
  { id: 'shades', name: 'Cool Shades', unlock: { level: 5 } },
  { id: 'headphones', name: 'Headphones', unlock: { level: 6 } },
  { id: 'cape', name: 'Hero Cape', unlock: { level: 8 } },
  { id: 'medal', name: 'Gold Medal', unlock: { wins: 3 } },
];

export const EYES = [
  { id: 'round', name: 'Bright' },
  { id: 'happy', name: 'Happy' },
  { id: 'sleepy', name: 'Sleepy', unlock: { level: 3 } },
  { id: 'fierce', name: 'Fierce', unlock: { level: 5 } },
  { id: 'star', name: 'Starry', unlock: { wins: 1 } },
];

export const DEFAULT_LOOK = {
  upper: 'pink',
  lower: 'sky',
  pattern: 'solid',
  lowerPattern: 'solid',
  patternColor: 'white',
  hat: 'none',
  accessory: 'none',
  eyes: 'round',
};

export function colorHex(id) {
  return COLORS[id] || COLORS.pink;
}

export function isUnlocked(item, progress) {
  if (!item.unlock) return true;
  if (item.unlock.level && progress.level < item.unlock.level) return false;
  if (item.unlock.wins && progress.wins < item.unlock.wins) return false;
  return true;
}

export function unlockText(item) {
  if (!item.unlock) return '';
  if (item.unlock.level) return `Level ${item.unlock.level}`;
  if (item.unlock.wins) return `${item.unlock.wins} win${item.unlock.wins > 1 ? 's' : ''}`;
  return '';
}

const pick = (a) => a[Math.floor(Math.random() * a.length)];

export function randomLook() {
  const cols = COLOR_ITEMS.filter((c) => c.id !== 'gold').map((c) => c.id);
  const look = {
    upper: pick(cols),
    lower: pick(cols),
    pattern: Math.random() < 0.45 ? 'solid' : pick(PATTERNS.filter((p) => p.id !== 'sparkle')).id,
    lowerPattern: Math.random() < 0.6 ? 'solid' : pick(['stripes', 'dots', 'checker', 'zigzag']),
    patternColor: pick(cols),
    hat: Math.random() < 0.35 ? 'none' : pick(HATS.filter((h) => h.id !== 'crown' && h.id !== 'halo')).id,
    accessory: Math.random() < 0.5 ? 'none' : pick(ACCESSORIES.filter((a) => a.id !== 'medal')).id,
    eyes: pick(['round', 'round', 'happy', 'sleepy', 'fierce']),
  };
  if (look.patternColor === look.upper) look.patternColor = look.upper === 'white' ? 'black' : 'white';
  return look;
}

const NAME_A = ['Jelly', 'Bloop', 'Wobble', 'Sir', 'Captain', 'Lil', 'Big', 'Mega', 'Sneaky', 'Bouncy', 'Squishy', 'Turbo', 'Fuzzy', 'Sunny', 'Lucky', 'Pudding', 'Noodle', 'Pickle', 'Mochi', 'Gummy', 'Zippy', 'Dizzy', 'Tofu', 'Sprinkle', 'Bubbles', 'Doodle', 'Muffin', 'Nacho', 'Pepper', 'Cosmic'];
const NAME_B = ['Bean', 'Bop', 'Flop', 'Toes', 'Wiggles', 'Puff', 'Dash', 'Bun', 'Tumble', 'Socks', 'Pants', 'Nugget', 'Waffle', 'Sprout', 'Biscuit', 'Jumper', 'Blob', 'Zoom', 'Pop', 'Ruckus', 'Splat', 'McFly', 'Jr', 'Boing', 'Taco', 'Wobbler', 'Rocket'];

export function randomNames(n) {
  const out = new Set();
  while (out.size < n) {
    const a = pick(NAME_A);
    const b = pick(NAME_B);
    const style = Math.random();
    let s;
    if (style < 0.5) s = a + b;
    else if (style < 0.75) s = `${a} ${b}`;
    else s = a + b + Math.floor(Math.random() * 99);
    out.add(s);
  }
  return [...out];
}
