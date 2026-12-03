// Usage: node tools/reach-patterns.mjs <targets.json>  (targets.json: [[lineLength, target], ...] dumped from generated grids)
// Kakuro rule: a digit appears once per line. For every line length 2-5 and every tuple of distinct digits,
// which targets can some operator sequence hit? Then, for each Pattern and each Form, the share of real
// lines (length, target) it can be made on.
import fs from 'fs';
const lines = JSON.parse(fs.readFileSync(process.argv[2]));
const PRIMES = new Set([2, 3, 5, 7]);
const PATTERNS = ['scatter', 'parity', 'sequence', 'progression', 'prime_set', 'geometric'];
function cstep(d) { const s = d[1] - d[0]; if (Math.abs(s) < 2) return false; for (let i = 2; i < d.length; i++) if (d[i] - d[i - 1] !== s) return false; return true; }
function cratio(d) { if (d[1] % d[0]) return false; const r = d[1] / d[0]; if (r < 2) return false; for (let i = 2; i < d.length; i++) if (d[i] !== d[i - 1] * r) return false; return true; }
function match(id, d) {
  if (id === 'scatter') return true;
  if (d.length < 3) return false;
  switch (id) {
    case 'parity': return d.every(x => x % 2 === 0) || d.every(x => x % 2 === 1);
    case 'sequence': return Math.max(...d) - Math.min(...d) === d.length - 1;
    case 'progression': return cstep(d);
    case 'prime_set': return d.every(x => PRIMES.has(x));
    case 'geometric': return cratio(d) || cratio([...d].reverse());
  }
}
function form(o) {
  if (o.length === 1) return 'simple';
  const t = new Set(o);
  if (t.size > 1) return 'mixed';
  return { '+': 'sum', '-': 'difference', '*': 'product', '/': 'quotient' }[o[0]];
}
const FORMS = ['simple', 'mixed', 'sum', 'product', 'difference', 'quotient'];
function ev(n, o) { // precedence, exact division
  const terms = []; let cur = n[0]; const signs = [1];
  for (let i = 0; i < o.length; i++) {
    const x = n[i + 1];
    if (o[i] === '*') cur *= x; else if (o[i] === '/') { if (cur % x) return null; cur /= x; }
    else { terms.push(cur); signs.push(o[i] === '+' ? 1 : -1); cur = x; }
  }
  terms.push(cur); let v = 0; for (let i = 0; i < terms.length; i++) v += signs[i] * terms[i]; return v;
}
const OPS = ['+', '-', '*', '/'];
const reach = {};
for (let k = 2; k <= 5; k++) {
  reach[k] = {}; for (const id of [...PATTERNS, ...FORMS]) reach[k][id] = new Set();
  let seqs = [[]]; for (let i = 0; i < k - 1; i++) seqs = seqs.flatMap(s => OPS.map(o => [...s, o]));
  const walk = (d) => {
    if (d.length === k) {
      const ms = PATTERNS.filter(id => match(id, d));
      for (const s of seqs) {
        const v = ev(d, s);
        if (v === null || v <= 0) continue;
        for (const id of ms) reach[k][id].add(v);
        reach[k][form(s)].add(v);
      }
      return;
    }
    for (let x = 1; x <= 9; x++) if (!d.includes(x)) walk([...d, x]);
  };
  walk([]);
}
for (let k = 2; k <= 5; k++) {
  const ls = lines.filter(l => l[0] === k);
  if (!ls.length) continue;
  const r = {};
  for (const id of [...PATTERNS, ...FORMS]) { const n = ls.filter(l => reach[k][id].has(l[1])).length; if (n) r[id] = Math.round(100 * n / ls.length); }
  console.log(`${k} cells (${ls.length} lines):`, JSON.stringify(r));
}
