// Checks catalog reference names and key numbers against the reference game's item prototypes.
// Usage: node tools/verify-reference.mjs /path/outside/repo/   (directory holding the reference .lua files,
//        or the path of its game.lua). Files may carry an upload prefix, e.g. "1234abcd-game.lua".
// Reads the proprietary file in place and writes only OPERAND ids, verdicts and the few
// numeric facts we reuse (cost, boss min ante, blind multiplier) to catalog/verified.json.
import { readFileSync, writeFileSync, statSync, readdirSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';
import { modifiers } from '../catalog/modifiers.mjs';
import { patterns, forms } from '../catalog/hands.mjs';
import * as items from '../catalog/items.mjs';

const arg = process.argv[2];
if (!arg) { console.error('usage: node tools/verify-reference.mjs <reference directory or game.lua>'); process.exit(1); }
const dir = statSync(arg).isDirectory() ? arg : dirname(arg);
// Find a reference file by base name, tolerating an upload prefix. Returns its text or null.
const ref = name => {
  const f = readdirSync(dir).find(n => n === name || n.endsWith('-' + name));
  return f ? readFileSync(join(dir, f), 'utf8') : null;
};
const src = statSync(arg).isDirectory() ? null : arg;
const root = join(dirname(fileURLToPath(import.meta.url)), '..');

// Parse one-line prototype entries:  key = { name = "...", set = "...", ... },
const proto = [];
for (const line of (src ? readFileSync(src, 'utf8') : ref('game.lua')).split('\n')) {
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


// ── Challenges ← challenges.lua: name exists, every starting item appears in our text by its
//    OPERAND name, and every numeric starting modifier (hands, discards, slots, $) appears too.
const chal = ref('challenges.lua');
if (chal) {
  const blocks = chal.replace(/--\[\[[\s\S]*?\]\]--/g, '').split(/\n\s*\{\s*\n\s*name\s*=/).slice(1)
    .map(b => ({ name: b.match(/^\s*(?:"([^"]+)"|'([^']+)')/)?.slice(1).find(Boolean), body: b }));
  const keyName = k => proto.find(p => p.key === k)?.name;
  const opName = k => {
    const n = keyName(k); if (!n) return null;
    const pool = k.startsWith('j_') ? modifiers : k.startsWith('v_') ? items.theorems : items.tools;
    return pool.find(x => (alias[x.ref] ?? x.ref) === n)?.name.replace(/ \(.*\)$/, '');
  };
  for (const c of items.challenges.filter(c => c.ref)) {
    const b = blocks.find(b => b.name === c.ref);
    if (!b) { bad(c.id, `no challenge named "${c.ref}"`); continue; }
    const start = b.body.split(/restrictions\s*=/)[0];
    const missing = [];
    for (const [, k] of start.matchAll(/\{id\s*=\s*'([jvc]_\w+)'/g)) {
      const n = opName(k);
      if (!n) missing.push(`${k} has no OPERAND equivalent`);
      else if (!c.effect.includes(n)) missing.push(`starting item ${n} not mentioned`);
    }
    // Hand size has no grid equivalent; like Juggle and Ouija it maps to Rewrites one for one,
    // from the reference's 8 to Standard Rules' 4 (so Rewrites = hand size − 4). It is only
    // checked when the challenge does not also set discards (those map to Rewrites directly).
    const hasDiscards = /\{id\s*=\s*'discards'/.test(start);
    for (const [, k, v] of start.matchAll(/\{id\s*=\s*'(hands|discards|joker_slots|hand_size|dollars)',\s*value\s*=\s*(\d+)\}/g)) {
      if (k === 'hand_size') {
        if (hasDiscards) continue;
        const rw = Number(v) - 4;
        if (!new RegExp(`\\b${rw} Rewrites`).test(c.effect)) missing.push(`hand_size = ${v} (${rw} Rewrites) not reflected`);
        continue;
      }
      if (!new RegExp(`\\b${v}\\b`).test(c.effect)) missing.push(`${k} = ${v} not reflected`);
    }
    missing.length ? bad(c.id, missing.join('; ')) : ok(c.id);
  }
  // Every reference challenge must be mapped.
  for (const b of blocks) if (!items.challenges.some(c => c.ref === b.name)) problems.push(`challenge "${b.name}" is not mapped`);
}

// ── Stickers ← card.lua setters
const card = ref('card.lua');
if (card) for (const [id, fn] of [['constant_s', 'set_eternal'], ['transient_s', 'set_perishable'], ['leased_s', 'set_rental']])
  card.includes(`function Card:${fn}(`) ? ok(id) : bad(id, `Card:${fn} not found`);

// ── Systems: each check names the file and the fact it confirms.
const misc = ref('misc_functions.lua'), state = ref('state_events.lua'), common = ref('common_events.lua'), game = ref('game.lua');
const sysChecks = {
  s_loop: () => /G\.STATES\.SHOP/.test(state ?? '') && /BLIND_SELECT/.test(state ?? ''),
  s_score: () => { // before → per-card individual → held cards → joker_main → after, in source order
    let at = state?.indexOf('G.FUNCS.evaluate_play') ?? -1;
    for (const t of ['before = true', 'modify_hand(', 'individual = true', 'cardarea = G.hand, full_hand', 'joker_main = true', "'final_scoring_step'", 'after = true']) {
      if (at < 0) return false;
      at = state.indexOf(t, at);
    }
    return at > 0;
  },
  s_handeval: () => /get_poker_hand_info\s*=\s*function/.test(state ?? '') && /function get_flush/.test(misc ?? ''),
  s_blinds: () => /bl_small\s*=.*mult\s*=\s*1,/.test(game) && /bl_big\s*=.*mult\s*=\s*1\.5/.test(game),
  s_scaling: () => /300,\s*800,\s*2000,\s*5000,\s*11000,\s*20000,\s*35000,\s*50000/.test(misc ?? ''),
  s_economy: () => /interest_cap\s*=\s*25/.test(game) && /interest_amount\s*=\s*1,/.test(game) && /hands_left\*\(G\.GAME\.modifiers\.money_per_hand or 1\)/.test(state ?? ''),
  s_shop: () => /base_reroll_cost\s*=\s*5/.test(game) && /reroll_cost_increase \+ 1/.test(common ?? ''),
  s_rng: () => /function pseudoseed\(/.test(misc ?? ''),
  s_rarity: () => /rarity > 0\.95 and 3\) or \(rarity > 0\.7 and 2\)/.test(common ?? ''),
  s_sell: () => /sell_cost = math\.max\(1, math\.floor\(self\.cost\/2\)\)/.test(card ?? ''),
  s_unlock: () => /function check_for_unlock\(/.test(common ?? '') && /unlock_condition/.test(game),
  s_stats: () => /function check_and_set_high_score\(/.test(misc ?? ''),
  s_save: () => /function save_run\(/.test(misc ?? ''),
  s_endless: () => /if ante <= 8 then return amounts\[ante\] end/.test(misc ?? ''),
  s_suits: () => /Spades.*Hearts.*Clubs.*Diamonds/s.test(ref('globals.lua') ?? ''),
  s_faces: () => /function Card:is_face\(/.test(card ?? ''),
  s_hidden_cards: () => /function Blind:stay_flipped\(/.test(ref('blind.lua') ?? ''),
  s_art: () => !!ref('sound_manager.lua'),
  s_platform: () => /luasteam/.test(ref('main.lua') ?? ''),
};
for (const [id, check] of Object.entries(sysChecks)) {
  if (!items.systems.some(s => s.id === id)) { bad(id, 'unknown system id'); continue; }
  if (!misc && !state) continue; // functions/ files not supplied
  check() ? ok(id) : bad(id, 'reference fact not found');
}

const out = { source: 'reference item prototypes, challenges, scoring/economy functions', checked: new Date().toISOString().slice(0, 10), verified, problems };
writeFileSync(join(root, 'catalog/verified.json'), JSON.stringify(out, null, 1) + '\n');
console.log(`verified ${Object.keys(verified).length} items; ${problems.length} problems`);
problems.forEach(p => console.log('  ✗ ' + p));
