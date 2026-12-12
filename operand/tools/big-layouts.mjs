// Usage: node tools/big-layouts.mjs [n] [count] [min lines]   (default 9 200 22)
// Finds 180°-symmetric n×n Kakuro layouts with the same rules as the small library
// (tools/enumerate-layouts.mjs): every line has 3–4 cells, every white cell is in a line, the
// white cells are connected. Too many layouts to enumerate at this size, so it searches: random
// symmetric blocks, then local repair until the rules hold. These are the large grids an Ante is
// revealed from area by area (docs/02-design.md §4). Adds them to godot/data/layouts.json.
import fs from 'fs';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';

const n = +(process.argv[2] ?? 9), want = +(process.argv[3] ?? 200), minLines = +(process.argv[4] ?? 22);
const root = join(dirname(fileURLToPath(import.meta.url)), '..');
let seed = 12345 + n;
const rnd = () => {   // mulberry32: 32-bit safe, so the stream never collapses into a short cycle
  seed = (seed + 0x6D2B79F5) | 0;
  let t = Math.imul(seed ^ (seed >>> 15), 1 | seed);
  t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
  return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
};

function runs(B) {
  const out = [];
  for (const dir of [0, 1]) for (let i = 1; i <= n; i++) {
    let r = [];
    for (let j = 1; j <= n + 1; j++) {
      const x = dir ? i : j, y = dir ? j : i;
      if (j <= n && !B[y][x]) r.push([x, y]);
      else { if (r.length) out.push(r); r = []; }
    }
  }
  return out;
}
const set = (B, x, y, v) => { B[y][x] = v; B[n + 1 - y][n + 1 - x] = v; };

function check(B) {
  const rs = runs(B);
  const bad = rs.filter(r => r.length == 2 || r.length > 4);
  const inLine = new Set();
  for (const r of rs) if (r.length >= 3) r.forEach(([x, y]) => inLine.add(x + ',' + y));
  let white = 0;
  const orphans = [];
  for (let y = 1; y <= n; y++) for (let x = 1; x <= n; x++) if (!B[y][x]) { white++; if (!inLine.has(x + ',' + y)) orphans.push([x, y]); }
  let connected = false;
  if (inLine.size) {
    const start = [...inLine][0], seen = new Set([start]), st = [start];
    while (st.length) {
      const [x, y] = st.pop().split(',').map(Number);
      for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { const k = (x + dx) + ',' + (y + dy); if (inLine.has(k) && !seen.has(k)) { seen.add(k); st.push(k); } }
    }
    connected = seen.size == inLine.size;
  }
  return { bad, orphans, connected, lines: rs.filter(r => r.length >= 3).length, white };
}

const found = new Map();
let tries = 0;
while (found.size < want && tries < 200000) {
  tries++;
  const B = Array.from({ length: n + 2 }, () => new Array(n + 2).fill(false));
  for (let y = 1; y <= n; y++) for (let x = 1; x <= n; x++) if (rnd() < 0.2) set(B, x, y, true);
  for (let step = 0; step < 2000; step++) {
    const c = check(B);
    if (!c.bad.length && !c.orphans.length && c.connected) break;
    // repair: break long runs, fix 2-cell runs (block or open a neighbour), fill orphans
    if (c.bad.length) {
      const r = c.bad[Math.floor(rnd() * c.bad.length)];
      if (r.length > 4) { const [x, y] = r[1 + Math.floor(rnd() * (r.length - 2))]; set(B, x, y, true); }
      else {
        const [x, y] = r[Math.floor(rnd() * 2)];
        if (rnd() < 0.5) set(B, x, y, true);
        else {
          const dx = r[1][0] - r[0][0], dy = r[1][1] - r[0][1];
          const [ex, ey] = rnd() < 0.5 ? [r[0][0] - dx, r[0][1] - dy] : [r[1][0] + dx, r[1][1] + dy];
          if (ex >= 1 && ey >= 1 && ex <= n && ey <= n) set(B, ex, ey, false); else set(B, x, y, true);
        }
      }
    } else if (c.orphans.length) {
      // an orphan: block it, or open a neighbour so its row or column becomes a line
      const [x, y] = c.orphans[Math.floor(rnd() * c.orphans.length)];
      const nb = [[x + 1, y], [x - 1, y], [x, y + 1], [x, y - 1]].filter(([a, b]) => a >= 1 && b >= 1 && a <= n && b <= n && B[b][a]);
      if (nb.length && rnd() < 0.6) { const [a, b] = nb[Math.floor(rnd() * nb.length)]; set(B, a, b, false); }
      else set(B, x, y, true);
    } else {
      // not connected: open a random block
      const bl = [];
      for (let y = 1; y <= n; y++) for (let x = 1; x <= n; x++) if (B[y][x]) bl.push([x, y]);
      const [x, y] = bl[Math.floor(rnd() * bl.length)]; set(B, x, y, false);
    }
  }
  const c = check(B);
  if (c.bad.length || c.orphans.length || !c.connected || c.white < n * n * 0.55 || c.lines < minLines) continue;
  const blocks = [];
  for (let y = 1; y <= n; y++) for (let x = 1; x <= n; x++) if (B[y][x]) blocks.push([x, y]);
  const key = blocks.map(b => b.join(',')).join(';');
  if (!found.has(key)) found.set(key, { lines: c.lines, cells: c.white, blocks });
}
const lib = JSON.parse(fs.readFileSync(join(root, 'godot/data/layouts.json'), 'utf8'));
lib[String(n)] = [...found.values()];
fs.writeFileSync(join(root, 'godot/data/layouts.json'), JSON.stringify(lib));
const ls = [...found.values()].map(v => v.lines).sort((a, b) => a - b);
console.log(`${n}×${n}: ${found.size} layouts in ${tries} tries; lines ${ls[0]}–${ls[ls.length - 1]} (median ${ls[ls.length >> 1]})`);
