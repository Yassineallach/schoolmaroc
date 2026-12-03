// Usage: node tools/measure-small-grids.mjs [grids per shape]
// Generates small Kakuro shapes the way core/grid.gd does (no-repeat fill, weighted random operators
// for each clue) and asks, for every line: which digit hands (Patterns) and operator hands (Forms)
// can be made in some complete, valid solution of the whole grid, crossings included.
const N = Number(process.argv[2] || 1000);
const PRIMES = new Set([2, 3, 5, 7]);
const PATTERNS = ['parity', 'sequence', 'progression', 'prime_set', 'geometric'];
const NAMES = { scatter: 'Scatter', parity: 'Evens/Odds', sequence: 'Run', progression: 'Step', prime_set: 'Primes', geometric: 'Ratio',
  simple: 'Simple', mixed: 'Mixed', sum: 'All Plus', product: 'All Times', difference: 'All Minus', quotient: 'All Divide' };
const FORMS = ['mixed', 'sum', 'product', 'difference', 'quotient'];
const PURE = ['sum', 'product', 'difference', 'quotient'];
const OPS = ['+', '-', '*', '/'];
const W = { '+': 40, '-': 25, '*': 25, '/': 10 };

// Seeded RNG so runs are reproducible
let s = 12345;
const rand = () => ((s = (s * 1103515245 + 12345) % 2147483648) / 2147483648);
const randi = (a, b) => a + Math.floor(rand() * (b - a + 1));
const wop = () => { let r = rand() * 100; for (const o of OPS) { if ((r -= W[o]) < 0) return o; } return '+'; };

function cstep(d) { const st = d[1] - d[0]; if (Math.abs(st) < 2) return false; for (let i = 2; i < d.length; i++) if (d[i] - d[i - 1] !== st) return false; return true; }
function cratio(d) { if (d[1] % d[0]) return false; const r = d[1] / d[0]; if (r < 2) return false; for (let i = 2; i < d.length; i++) if (d[i] !== d[i - 1] * r) return false; return true; }
function patterns(d) {
  const out = [];
  if (d.length < 3) return out;
  if (d.every(x => x % 2 === 0) || d.every(x => x % 2 === 1)) out.push('parity');
  if (Math.max(...d) - Math.min(...d) === d.length - 1) out.push('sequence');
  if (cstep(d)) out.push('progression');
  if (d.every(x => PRIMES.has(x))) out.push('prime_set');
  if (cratio(d) || cratio([...d].reverse())) out.push('geometric');
  return out;
}
function form(o) {
  if (o.length === 1) return 'simple';
  if (new Set(o).size > 1) return 'mixed';
  return { '+': 'sum', '-': 'difference', '*': 'product', '/': 'quotient' }[o[0]];
}
function ev(n, o) {
  const terms = []; let cur = n[0]; const signs = [1];
  for (let i = 0; i < o.length; i++) {
    const x = n[i + 1];
    if (o[i] === '*') cur *= x; else if (o[i] === '/') { if (cur % x) return null; cur /= x; }
    else { terms.push(cur); signs.push(o[i] === '+' ? 1 : -1); cur = x; }
  }
  terms.push(cur); let v = 0; for (let i = 0; i < terms.length; i++) v += signs[i] * terms[i]; return v;
}
const SEQS = {};
for (let k = 2; k <= 5; k++) { let q = [[]]; for (let i = 0; i < k - 1; i++) q = q.flatMap(x => OPS.map(o => [...x, o])); SEQS[k] = q; }

// All distinct-digit tuples of length k → { target → [{d, forms}] }
const BY_TARGET = {};
for (let k = 2; k <= 5; k++) {
  const m = new Map();
  const walk = d => {
    if (d.length === k) {
      const hits = new Map();
      for (const q of SEQS[k]) { const v = ev(d, q); if (v !== null && v > 0) { if (!hits.has(v)) hits.set(v, new Set()); hits.get(v).add(form(q)); } }
      for (const [v, f] of hits) { if (!m.has(v)) m.set(v, []); m.get(v).push({ d: [...d], forms: f }); }
      return;
    }
    for (let x = 1; x <= 9; x++) if (!d.includes(x)) walk([...d, x]);
  };
  walk([]);
  BY_TARGET[k] = m;
}

// Shapes: lines as arrays of cell keys "r,c" in reading order
function frame(h, w) {
  const L = [];
  L.push([...Array(w).keys()].map(c => `0,${c}`));
  L.push([...Array(w).keys()].map(c => `${h - 1},${c}`));
  L.push([...Array(h).keys()].map(r => `${r},0`));
  L.push([...Array(h).keys()].map(r => `${r},${w - 1}`));
  return L;
}
function block(h, w) {
  const L = [];
  for (let r = 0; r < h; r++) L.push([...Array(w).keys()].map(c => `${r},${c}`));
  for (let c = 0; c < w; c++) L.push([...Array(h).keys()].map(r => `${r},${c}`));
  return L;
}
const SHAPES = { '3x3 frame (8 cells, 4 lines of 3)': frame(3, 3), '3x4 frame (10 cells, 2 of 4 + 2 of 3)': frame(3, 4),
  '4x4 frame (12 cells, 4 lines of 4)': frame(4, 4), '3x3 block (9 cells, 6 lines of 3)': block(3, 3) };

function cellsOf(lines) { return [...new Set(lines.flat())]; }

// Random no-repeat fill, then a clue per line the way grid.gd picks targets
function generate(lines) {
  const cells = cellsOf(lines);
  const at = c => lines.filter(l => l.includes(c));
  for (let tries = 0; tries < 50; tries++) {
    const sol = {};
    const fill = k => {
      if (k === cells.length) return true;
      const used = new Set(); for (const l of at(cells[k])) for (const o of l) if (sol[o]) used.add(sol[o]);
      const opts = [1, 2, 3, 4, 5, 6, 7, 8, 9].filter(d => !used.has(d));
      for (let i = opts.length - 1; i > 0; i--) { const j = randi(0, i); [opts[i], opts[j]] = [opts[j], opts[i]]; }
      for (const d of opts) { sol[cells[k]] = d; if (fill(k + 1)) return true; }
      delete sol[cells[k]]; return false;
    };
    if (!fill(0)) continue;
    const targets = [];
    let ok = true;
    for (const l of lines) {
      const d = l.map(c => sol[c]);
      let t = null;
      for (let a = 0; a < 40 && t === null; a++) { const q = d.slice(1).map(wop); const v = ev(d, q); if (v !== null && v > 0 && v <= 999) t = v; }
      if (t === null) t = d.reduce((a, b) => a + b);
      targets.push(t);
    }
    if (ok) return targets;
  }
}

// For each line: the set of Patterns and Forms reachable in some full valid solution of the grid.
function analyse(lines, targets, onlyHands = false) {
  const cells = cellsOf(lines);
  let cand = lines.map((l, i) => BY_TARGET[l.length].get(targets[i]) || []);
  if (onlyHands) cand = cand.map(c => c.filter(t => patterns(t.d).length));
  const linesAt = {}; for (const c of cells) linesAt[c] = lines.map((l, i) => l.includes(c) ? i : -1).filter(i => i >= 0);
  // Does a full solution exist with these lines fixed to these tuples?
  const completable = (fixed) => {
    const order = lines.map((_, i) => i).filter(i => !(i in fixed)).sort((a, b) => cand[a].length - cand[b].length);
    const asg = {};
    for (const i in fixed) lines[i].forEach((c, j) => { asg[c] = fixed[i].d[j]; });
    const okLine = (i, tup) => {
      for (let j = 0; j < tup.length; j++) { const c = lines[i][j]; if (asg[c] !== undefined && asg[c] !== tup[j]) return false; }
      // no repeats in any crossing line once these digits are placed
      for (let j = 0; j < tup.length; j++) {
        const c = lines[i][j];
        for (const o of linesAt[c]) if (o !== i) for (const oc of lines[o]) if (oc !== c && asg[oc] === tup[j]) return false;
      }
      return true;
    };
    const go = k => {
      if (k === order.length) return true;
      const i = order[k];
      for (const t of cand[i]) {
        if (!okLine(i, t.d)) continue;
        const set = [];
        lines[i].forEach((c, j) => { if (asg[c] === undefined) { asg[c] = t.d[j]; set.push(c); } });
        if (go(k + 1)) return true;
        for (const c of set) delete asg[c];
      }
      return false;
    };
    return go(0);
  };
  if (onlyHands) return completable({});
  return lines.map((l, i) => {
    const pats = new Set(), forms = new Set();
    for (const t of cand[i]) {
      const ps = patterns(t.d);
      const newP = ps.filter(p => !pats.has(p));
      const newF = [...t.forms].filter(f => !forms.has(f));
      if (!newP.length && !newF.length) continue;
      if (!completable({ [i]: t })) continue;
      for (const p of ps) pats.add(p);
      for (const f of t.forms) forms.add(f);
    }
    return { pats, forms, len: l.length };
  });
}

const pct = (a, b) => `${Math.round(100 * a / b)}%`.padStart(4);
for (const [name, lines] of Object.entries(SHAPES)) {
  const perLine = {}; for (const id of [...PATTERNS, ...FORMS]) perLine[id] = 0;
  let nLines = 0, scatterOnly = 0, noPure = 0, gridsOk = 0, sumDistinct = 0, allHands = 0;
  const hist = {};
  for (let g = 0; g < N; g++) {
    const targets = generate(lines);
    const res = analyse(lines, targets);
    if (analyse(lines, targets, true)) allHands++;
    const across = new Set();
    let anyPure = false, anyScatterOnly = false;
    for (const r of res) {
      nLines++;
      for (const p of r.pats) { perLine[p]++; across.add(p); }
      for (const f of r.forms) perLine[f]++;
      if (!r.pats.size) { scatterOnly++; anyScatterOnly = true; }
      if (PURE.some(f => r.forms.has(f))) anyPure = true;
    }
    if (!anyPure) noPure++;
    sumDistinct += across.size;
    hist[across.size] = (hist[across.size] || 0) + 1;
    if (!anyScatterOnly && across.size >= 3 && anyPure) gridsOk++;
  }
  console.log(`\n## ${name}: ${N} grids`);
  console.log('Share of lines where the hand can be made (crossings included):');
  console.log('  ' + PATTERNS.map(p => `${NAMES[p]} ${pct(perLine[p], nLines)}`).join(' | '));
  console.log('  ' + FORMS.map(f => `${NAMES[f]} ${pct(perLine[f], nLines)}`).join(' | '));
  console.log(`Lines stuck on Scatter: ${pct(scatterOnly, nLines)}   Grids with no pure-operator line: ${pct(noPure, N)}`);
  console.log(`Different digit hands available per grid: avg ${(sumDistinct / N).toFixed(1)}  ` +
    Object.keys(hist).sort().map(k => `${k}:${pct(hist[k], N)}`).join(' '));
  console.log(`Grids where every line can score a digit hand in the same solution: ${pct(allHands, N)}`);
  console.log(`Grids passing the filter (no Scatter-only line, 3+ digit hands, a pure-operator line): ${pct(gridsOk, N)}`);
}
