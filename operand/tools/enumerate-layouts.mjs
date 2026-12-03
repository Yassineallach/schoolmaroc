// Usage: node tools/enumerate-layouts.mjs   (about 40 s)
// Enumerates every 180°-symmetric n×n Kakuro layout (n = 6, 7) where every line has 3–4 cells
// (no 2-cell runs, none longer than 4), every white cell is in a line, the white cells are
// connected, and there are 12–14 lines. Writes godot/data/layouts.json, the library each
// Ante's grid is drawn from (docs/02-design.md §4).
import fs from 'fs';
const result = {};
for (const n of [6, 7]) {
  const half = [];
  for (let y = 1; y <= n; y++) for (let x = 1; x <= n; x++) { const m = [n + 1 - x, n + 1 - y]; if (y < m[1] || (y == m[1] && x <= m[0])) half.push([x, y]); }
  const out = [];
  for (let mask = 0; mask < 1 << half.length; mask++) {
    const B = Array.from({ length: n + 2 }, () => new Array(n + 2).fill(false));
    for (let i = 0; i < half.length; i++) if (mask & (1 << i)) { const [x, y] = half[i]; B[y][x] = true; B[n + 1 - y][n + 1 - x] = true; }
    let lines = 0, bad = false;
    const inLine = new Set();
    for (const dir of [0, 1]) {
      for (let i = 1; i <= n && !bad; i++) {
        let r = [];
        for (let j = 1; j <= n + 1; j++) {
          const x = dir ? i : j, y = dir ? j : i;
          if (j <= n && !B[y][x]) r.push(x + ',' + y);
          else {
            if (r.length == 2 || r.length > 4) { bad = true; break; }
            if (r.length >= 3) { lines++; r.forEach(c => inLine.add(c)); }
            r = [];
          }
        }
      }
      if (bad) break;
    }
    if (bad || lines < 12 || lines > 14) continue;
    let white = 0, orphan = false;
    for (let y = 1; y <= n; y++) for (let x = 1; x <= n; x++) if (!B[y][x]) { white++; if (!inLine.has(x + ',' + y)) orphan = true; }
    if (orphan) continue;
    const start = [...inLine][0]; const seen = new Set([start]); const st = [start];
    while (st.length) {
      const [x, y] = st.pop().split(',').map(Number);
      for (const [dx, dy] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { const k = (x + dx) + ',' + (y + dy); if (inLine.has(k) && !seen.has(k)) { seen.add(k); st.push(k); } }
    }
    if (seen.size !== white) continue;
    const blocks = [];
    for (let y = 1; y <= n; y++) for (let x = 1; x <= n; x++) if (B[y][x]) blocks.push([x, y]);
    out.push({ lines, cells: white, blocks });
  }
  result[n] = out;
  console.log(`${n}×${n}: ${out.length} layouts`);
}
fs.writeFileSync(new URL('../godot/data/layouts.json', import.meta.url), JSON.stringify(result));
