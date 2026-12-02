// Checks catalog reference names and key numbers against the reference game's item prototypes.
// Usage: node tools/verify-reference.mjs /path/outside/repo/game.lua
// Reads the proprietary file in place and writes only OPERAND ids, verdicts and the few
// numeric facts we reuse (cost, boss min ante, blind multiplier) to catalog/verified.json.
import { readFileSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';
import { modifiers } from '../catalog/modifiers.mjs';
import { patterns, forms } from '../catalog/hands.mjs';
import * as items from '../catalog/items.mjs';

const src = process.argv[2];
if (!src) { console.error('usage: node tools/verify-reference.mjs <path to reference game.lua>'); process.exit(1); }
const root = join(dirname(fileURLToPath(import.meta.url)), '..');

// Parse one-line prototype entries:  key = { name = "...", set = "...", ... },
const proto = [];
for (const line of readFileSync(src, 'utf8').split('\n')) {
  const m = line.match(/^\s*(\w+)\s*=\s*\{(.*)\},?\s*(--.*)?$/);
  if (!m) continue;
  const body = m[2];
  const field = f => { const r = body.match(new RegExp(`\\b${f}\\s*=\\s*("[^"]*"|'[^']*'|[\\w.\\-]+)`)); return r && r[1].replace(/^["']|["']$/g, ''); };
  proto.push({ key: m[1], name: field('name'), set: field('set'), rarity: field('rarity'), cost: field('cost'), body });
}
const bySet = s => proto.filter(p => p.set === s);
const byKeyPrefix = pre => proto.filter(p => p.key.startsWith(pre));

const verified = {}, problems = [];
const ok = (id, facts = {}) => { verified[id] = facts; };
const bad = (id, msg) => problems.push(`${id}: ${msg}`);
// Internal names that differ from the in-game display name.
const alias = { Canio: 'Caino' };
const find = (list, ref) => list.find(p => p.name === (alias[ref] ?? ref));

// Modifiers ← Jokers (name, rarity, cost)
const R = { 1: 'common', 2: 'uncommon', 3: 'rare', 4: 'legendary' };
for (const m of modifiers.filter(m => m.ref)) {
  const p = find(bySet('Joker'), m.ref);
  if (!p) { bad(m.id, `no Joker named "${m.ref}"`); continue; }
  if (R[p.rarity] !== m.rarity) { bad(m.id, `rarity ${m.rarity}, reference ${R[p.rarity]}`); continue; }
  ok(m.id, { refCost: Number(p.cost) });
}

// Simple name matches
const simple = [
  [items.tools, 'Tarot'], [items.anomalies, 'Spectral'], [items.decks, 'Back'],
];
for (const [list, set] of simple)
  for (const it of list.filter(i => i.ref)) {
    const p = find(bySet(set), it.ref);
    p ? ok(it.id, { refCost: p.cost ? Number(p.cost) : undefined }) : bad(it.id, `no ${set} named "${it.ref}"`);
  }

// Theorems ← Vouchers, including the tier-2 dependency
for (const t of items.theorems.filter(t => t.ref)) {
  const p = find(bySet('Voucher'), t.ref);
  if (!p) { bad(t.id, `no Voucher named "${t.ref}"`); continue; }
  const req = p.body.match(/requires\s*=\s*\{'([^']+)'\}/);
  const mineHasReq = t.requires && t.requires !== '—';
  if (!!req !== mineHasReq) { bad(t.id, `dependency mismatch (reference ${req ? 'tier 2' : 'tier 1'})`); continue; }
  ok(t.id, { refCost: Number(p.cost) });
}

// Bosses ← Blinds (name, showdown flag, multiplier, min ante)
for (const b of items.bosses.filter(b => b.ref)) {
  const p = find(byKeyPrefix('bl_'), b.ref);
  if (!p) { bad(b.id, `no Blind named "${b.ref}"`); continue; }
  const mult = Number(p.body.match(/mult\s*=\s*([\d.]+)/)?.[1]);
  const min = Number(p.body.match(/min\s*=\s*(\d+)/)?.[1]);
  ok(b.id, { refMult: mult, refMinAnte: min, showdown: /showdown\s*=\s*true/.test(p.body) });
}

// Lemmas ← Tags, Rigor ← Stakes (internal names are "White Chip" etc.)
for (const l of items.lemmas.filter(l => l.ref)) {
  const p = find(byKeyPrefix('tag_'), l.ref);
  p ? ok(l.id, { refMinAnte: Number(p.body.match(/min_ante\s*=\s*(\d+)/)?.[1]) || 1 }) : bad(l.id, `no Tag named "${l.ref}"`);
}
for (const r of items.rigor) {
  const colour = r.ref.split(' ')[0];
  byKeyPrefix('stake_').some(p => p.name === `${colour} Chip`) ? ok(r.id) : bad(r.id, `no stake "${colour}"`);
}

// Tile modifiers ← Enhancements, Editions, Seals (stickers are not prototypes; left unverified)
const tileRef = { 'Bonus card': 'Bonus', 'Mult card': 'Mult', 'Wild card': 'Wild Card', 'Glass card': 'Glass Card',
  'Steel card': 'Steel Card', 'Stone card': 'Stone Card', 'Gold card': 'Gold Card', 'Lucky card': 'Lucky Card' };
for (const t of items.tileMods) {
  if (tileRef[t.ref]) { find(bySet('Enhanced'), tileRef[t.ref]) ? ok(t.id) : bad(t.id, 'enhancement missing'); continue; }
  if (bySet('Edition').some(p => p.name === t.ref)) { ok(t.id); continue; }
  const seal = t.ref.match(/^(\w+) Seal$/);
  if (seal && proto.some(p => p.key === seal[1])) { ok(t.id); continue; }
}

// Packs ← Boosters
for (const pk of items.packs) bySet('Booster').some(p => p.name === pk.ref) ? ok(pk.id) : bad(pk.id, 'booster missing');

// Hands and celestials ← Planet hand_type
const planets = bySet('Planet').map(p => ({ planet: p.name, hand: p.body.match(/hand_type\s*=\s*'([^']+)'/)?.[1] }));
for (const h of [...patterns, ...forms]) {
  if (String(h.ref).startsWith('none')) continue;
  const [hand, planet] = h.ref.split('/').map(s => s.trim().replace(/\s*\(.*\)$/, ''));
  const hit = planets.find(p => p.hand === hand && (!planet || p.planet === planet));
  if (hit) { ok(h.id); ok((patterns.includes(h) ? 'planet_' : 'moon_') + h.id); }
  else bad(h.id, `no planet "${planet}" for hand "${hand}"`);
}

const out = { source: 'reference game.lua item prototypes', checked: new Date().toISOString().slice(0, 10), verified, problems };
writeFileSync(join(root, 'catalog/verified.json'), JSON.stringify(out, null, 1) + '\n');
console.log(`verified ${Object.keys(verified).length} items; ${problems.length} problems`);
problems.forEach(p => console.log('  ✗ ' + p));
