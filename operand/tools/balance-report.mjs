// Turns the bot measurements in balance/*.json into catalog/balance.json: for every catalog id,
// whether it is balanced by the criteria in docs/06-balance.md, the number behind the verdict and
// the method. build-catalog.mjs reads catalog/balance.json for the checklist's Balanced column.
// Verdicts: "balanced", "out" (measured outside its band), "unmeasured" (the bot cannot feel it, or
// no measurement yet), "n/a" (not a balance question). Only "balanced" counts.
// Run: node tools/balance-report.mjs
import { readFileSync, writeFileSync, existsSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';
import * as items from '../catalog/items.mjs';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const load = f => existsSync(join(root, 'balance', f)) ? JSON.parse(readFileSync(join(root, 'balance', f), 'utf8')) : {};
const cat = JSON.parse(readFileSync(join(root, 'godot/data/catalog.json'), 'utf8'));
const out = {};
const put = (id, verdict, metric, method) => { out[id] = { verdict, metric, method }; };
const median = a => { const s = [...a].sort((x, y) => x - y); return s.length ? s[Math.floor(s.length / 2)] : 0; };
const r2 = x => Math.round(x * 1000) / 1000;

// ── Relics ─────────────────────────────────────────────────────────────────────────────────
// One Challenge: V = (lift − 1) + 0.09 × extra $. In band when V / cost is within ×3 of its
// rarity's median (medians over Relics with a measurable effect). Relics whose value builds over a
// run, or that change rules, are judged on whole runs instead: mean Ante with the Relic minus
// without, inside [−1, +1.5] and not zero.
const one = Object.assign({}, load('relics_challenge.json'));
for (const f of ['relics_rich.json', 'relics_tuned.json']) Object.assign(one, load(f));
// Each whole-run file carries its own baseline (_base, same seeds without the item); later files
// (re-checks with more runs) replace earlier ones.
const full = {};
for (const f of ['relics_fullrun_a.json', 'relics_fullrun_b.json', 'relics_fullrun16.json', 'relics_fullrun16b.json', 'relics_fullrun16c.json', 'relics_fullrun16d.json', 'relics_fullrun16e.json']) {
  const d = load(f);
  for (const [id, r] of Object.entries(d)) if (id !== '_base' && d._base) full[id] = { ...r, base: d._base.ante };
}
const V = r => (r.lift - 1) + 0.09 * r.dollars;
const byRarity = {};
for (const m of cat.modifiers) {
  const r = one[m.id];
  if (r && Math.abs(V(r)) >= 0.02 && !full[m.id]) (byRarity[m.rarity] ??= []).push(V(r) / m.cost);
}
const med = Object.fromEntries(Object.entries(byRarity).map(([k, v]) => [k, median(v)]));
const runDelta = (res, base, id, method) => {
  const d = r2(res.ante - base);
  if (d === 0) return put(id, 'unmeasured', { ante_delta: d }, method + ': no measurable effect for the bot');
  put(id, d >= -1 && d <= 1.5 ? 'balanced' : 'out', { ante_delta: d }, method);
};
for (const m of cat.modifiers) {
  if (full[m.id]) { runDelta(full[m.id], full[m.id].base, m.id, `whole runs (${full[m.id].runs})`); continue; }
  const r = one[m.id];
  if (!r) { put(m.id, 'unmeasured', null, 'not measured'); continue; }
  const e = V(r) / m.cost, md = med[m.rarity] ?? med.rare;
  if (Math.abs(V(r)) < 0.02) put(m.id, 'unmeasured', { value: r2(V(r)) }, 'one Challenge: no measurable effect');
  else put(m.id, e >= md / 3 && e <= md * 3 ? 'balanced' : 'out', { value: r2(V(r)), per_dollar: r2(e), band: [r2(md / 3), r2(md * 3)] }, 'one Challenge');
}

// ── Patterns, Forms, Upgrades ──────────────────────────────────────────────────────────────
// A hand reachable less often must not be worth less than a more reachable one (reach differences
// under 0.05 count as ties: sampling error). An Upgrade is balanced when its hand is and the
// per-level gains never fall as hands get rarer.
const hands = load('hands.json');
const handOk = {};
for (const list of [cat.patterns, cat.forms]) {
  for (const h of list) {
    const me = hands[h.id];
    if (!me) { put(h.id, 'unmeasured', null, 'not measured'); continue; }
    const bad = list.filter(o => hands[o.id] && hands[o.id].reach < me.reach - 0.05 && hands[o.id].base < me.base).map(o => o.id);
    handOk[h.id] = bad.length === 0 && me.reach > 0;
    put(h.id, handOk[h.id] ? 'balanced' : 'out', { reach: me.reach, base: me.base, inversions: bad }, 'reach over many grids');
  }
}
for (const c of cat.celestials) {
  const list = c.kind === 'Planet' ? cat.patterns : cat.forms;
  const h = list.find(x => x.name === c.levels);
  if (!h) { put(c.id, 'unmeasured', null, 'hand not found'); continue; }
  const gain = x => x.lvl_chips + 10 * x.lvl_mult;
  // no clearly more reachable hand (reach higher by over 0.05) gains more per level
  const mono = hands[h.id] && !list.some(o => hands[o.id] && hands[o.id].reach > hands[h.id].reach + 0.05 && gain(o) > gain(h));
  put(c.id, handOk[h.id] && mono ? 'balanced' : 'out', { hand: h.id, level_gain: gain(h) }, 'hand balance + level gains');
}

// ── Theorems and Lemmas: whole runs ────────────────────────────────────────────────────────
for (const [files, list, prefix] of [[['theorems.json', 'theorems16.json'], cat.theorems, 'theorem:'], [['lemmas.json'], cat.lemmas, 'lemma:']]) {
  const res = {};
  for (const f of files) {
    const d = load(f);
    for (const [id, r] of Object.entries(d)) if (id !== '_base' && d._base) res[id] = { ...r, base: d._base.ante };
  }
  for (const t of list) {
    const r = res[prefix + t.id];
    if (!r) { put(t.id, 'unmeasured', null, 'not measured'); continue; }
    runDelta(r, r.base, t.id, `whole runs (${r.runs})`);
  }
}

// ── Tools, Anomalies, special cells: one Challenge ─────────────────────────────────────────
// Balanced when the item measurably changes the Challenge (|V| ≥ 0.02) and stays under doubling
// it (V ≤ 1). Anomalies are trades, so a cost (V < 0) within −0.5 also counts.
for (const [file, list, floor] of [['tools.json', cat.tools, 0], ['anomalies.json', cat.anomalies, -0.5], ['cells.json', cat.tile_mods, 0]]) {
  const d = load(file);
  for (const t of list) {
    if (t.id.endsWith('_s')) { put(t.id, 'unmeasured', null, 'sticker: judged with Rigor, not measured alone'); continue; }
    const r = d[t.id];
    if (!r) { put(t.id, 'unmeasured', null, 'not measured'); continue; }
    const v = V(r);
    if (Math.abs(v) < 0.02) put(t.id, 'unmeasured', { value: r2(v) }, 'one Challenge: no measurable effect');
    else put(t.id, v >= floor && v <= 1 ? 'balanced' : 'out', { value: r2(v) }, 'one Challenge');
  }
}

// ── Rule Variants: whole runs within ±1.5 Antes of the standard Bag ────────────────────────
// Each file compares with its own standard-Bag runs on the same seeds; later files (16-run
// re-checks) replace earlier ones.
const bags = {};
for (const f of ['bags.json', 'bags16.json']) {
  const d = load(f);
  for (const [id, r] of Object.entries(d)) if (id !== 'draft' && d.draft) bags[id] = { ...r, base: d.draft.ante };
}
for (const b of cat.bags) {
  if (b.id === 'draft') { put('bag:draft', 'balanced', { ante_delta: 0 }, 'the standard Bag (reference)'); continue; }
  if (!bags[b.id]) { put('bag:' + b.id, 'unmeasured', null, 'not measured'); continue; }
  const d = r2(bags[b.id].ante - bags[b.id].base);
  put('bag:' + b.id, Math.abs(d) <= 1.5 ? 'balanced' : 'out', { ante_delta: d }, `whole runs vs the standard Bag (${bags[b.id].runs})`);   // Bag ids can match Relic ids
}

// ── Bosses ─────────────────────────────────────────────────────────────────────────────────
// effective = requirement factor / score kept + 0.02 × $ lost. Balanced when it does not help the
// player, does not exceed 3.5, has a measurable effect, and the catalog rating is its measured tier.
const tier = e => e < 1.2 ? 1 : e < 1.5 ? 2 : e < 2.2 ? 3 : e < 3 ? 4 : 5;
const bosses = load('bosses.json');
for (const b of cat.bosses) {
  const r = bosses[b.id];
  if (!r) { put(b.id, 'unmeasured', null, 'not measured'); continue; }
  const e = r.effective;
  if (e >= 0.99 && e < 1.02) { put(b.id, 'unmeasured', { effective: e }, 'no measurable effect for the bot (information, planning or Rewrites)'); continue; }
  put(b.id, e >= 0.99 && e <= 3.5 && tier(e) === b.difficulty ? 'balanced' : 'out', { effective: e, tier: tier(e), rating: b.difficulty }, 'Boss on vs off, same grid');
}

// ── Rigor: each level at least as hard as the last (0.3 Ante tolerance: 8 runs) ───────────
const rig = load('rigor.json');
for (const r of cat.rigor) {
  const n = +r.id.slice(1), me = rig[r.id], prev = rig['r' + (n - 1)];
  if (!me) { put(r.id, 'unmeasured', null, 'not measured'); continue; }
  const ok = !prev || me.ante <= prev.ante + 0.3;
  put(r.id, ok ? 'balanced' : 'out', { ante: me.ante, previous: prev?.ante ?? null }, 'whole runs, monotone');
}

// ── Systems ────────────────────────────────────────────────────────────────────────────────
const curve = load('curve.json');
for (const s of items.systems) put(s.id, 'n/a', null, 'not a balance question');
for (const id of ['s_economy', 's_shop', 's_rarity', 's_endless', 's_blinds']) put(id, 'unmeasured', null, 'not measured on its own');
if (curve.adopted) put('s_scaling', 'balanced', curve.adopted, 'smart bot, 16 runs per curve');
for (const a of cat.achievements) put(a.id, 'n/a', null, 'not a balance question (attainability is tested)');
// Packs: judged through the Lemma that opens one for free (same whole-run criterion).
const packLemma = { toolkit_p: 'toolkit_l', orbit_p: 'orbit_l', anomaly_p: 'anomaly_l', tile_p: 'tile_l', modifier_p: 'modifier_l' };
for (const p of cat.packs) {
  const l = out[packLemma[p.id]];
  if (!l || !l.metric) put(p.id, 'unmeasured', null, 'not measured');
  else put(p.id, l.verdict, l.metric, `whole runs with one free Pack (Lemma ${packLemma[p.id]})`);
}
// Trials are fixed-rule runs, meant to be hard: mean Ante at least 2 (not hopeless) and at most
// 1.5 above a standard run (not a shortcut).
const trials = {};
for (const f of ['trials.json', 'trials_tuned.json', 'trials_tuned2.json']) {
  const d = load(f);
  for (const [id, r] of Object.entries(d)) if (id !== '_base' && d._base) trials[id] = { ...r, base: d._base.ante };
}
for (const c of cat.challenges) {
  const r = trials[c.id];
  if (!r) { put(c.id, 'unmeasured', null, 'not measured'); continue; }
  put(c.id, r.ante >= 2 && r.ante <= r.base + 1.5 ? 'balanced' : 'out', { ante: r.ante, standard: r.base }, `whole runs (${r.runs})`);
}

writeFileSync(join(root, 'catalog/balance.json'), JSON.stringify(out, null, 1) + '\n');
const tally = {};
for (const v of Object.values(out)) tally[v.verdict] = (tally[v.verdict] ?? 0) + 1;
console.log(tally);
for (const [id, v] of Object.entries(out)) if (v.verdict === 'out') console.log('OUT', id, JSON.stringify(v.metric), v.method);
