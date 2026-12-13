import { COURSE } from '../materials.js';

export const rand = (a, b) => a + Math.random() * (b - a);

// Starting grid: rows of contestants facing -Z.
export function spawnGrid(n, { z0 = 6, width = 19, rowGap = 2.6, y = 1.2, x0 = 0, perRow = 8 } = {}) {
  const out = [];
  for (let i = 0; i < n; i++) {
    const row = Math.floor(i / perRow);
    const col = i % perRow;
    const cols = Math.min(perRow, n - row * perRow);
    const span = cols > 1 ? width / (perRow - 1) : 0;
    const x = x0 + (col - (cols - 1) / 2) * span + (row % 2 ? 0.6 : -0.6);
    out.push({ x, y, z: z0 - row * rowGap, yaw: Math.PI });
  }
  // shuffle so the player does not always start in the same slot
  for (let i = out.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1));
    [out[i], out[j]] = [out[j], out[i]];
  }
  return out;
}

export function startArea(kit, { w = 24, d = 18, z = 0, y = 0, arch = true }) {
  kit.plat({ p: [0, y - 0.5, z], s: [w, 1, d], color: '#ffe3f1', color2: '#ffc9e3' });
  if (arch) kit.arch({ p: [0, y, z - d / 2 + 0.6], width: w - 3, color: COURSE.blue, label: 'GO!' });
  kit.bleachers({ p: [-w / 2 - 3, y - 1, z], rotY: Math.PI / 2, width: d - 2 });
  kit.bleachers({ p: [w / 2 + 3, y - 1, z], rotY: -Math.PI / 2, width: d - 2 });
  kit.balloon({ p: [-w / 2 + 1, y + 6, z + d / 2 - 1], color: '#ffd23f' });
  kit.balloon({ p: [w / 2 - 1, y + 6.5, z + d / 2 - 1], color: '#4cc9f0' });
  kit.pillar({ p: [-w / 2 + 3, 0, z], top: y - 1, bottom: -22 });
  kit.pillar({ p: [w / 2 - 3, 0, z], top: y - 1, bottom: -22 });
}

export function finishArea(kit, { z, y = 0, w = 26, len = 20, lineZ }) {
  kit.plat({ p: [0, y - 0.6, z - len / 2], s: [w, 1.2, len], color: '#fff5c9', color2: '#ffe48a', skirt: COURSE.orange });
  kit.arch({ p: [0, y, lineZ], width: w - 4, checker: true, label: 'FINISH', color: COURSE.red });
  kit.finishStrip({ p: [0, y, lineZ], width: w - 2 });
  kit.balloon({ p: [-w / 2 + 1.5, y + 7, lineZ - 3], color: '#ff6fae' });
  kit.balloon({ p: [w / 2 - 1.5, y + 7.5, lineZ - 3], color: '#3ccf7a' });
  kit.balloon({ p: [-w / 2 + 4, y + 8, z - len + 2], color: '#8b5cf6' });
  kit.balloon({ p: [w / 2 - 4, y + 6, z - len + 2], color: '#ffd23f' });
  kit.pillar({ p: [-w / 2 + 3, 0, z - len / 2], top: y - 1.2, bottom: -22, color: COURSE.orange });
  kit.pillar({ p: [w / 2 - 3, 0, z - len / 2], top: y - 1.2, bottom: -22, color: COURSE.orange });
  return { x: [-w / 2 + 3, w / 2 - 3], z: [lineZ - 4, z - len + 3] };
}

export function inRegion(region) {
  return {
    x: rand(region.x[0], region.x[1]),
    y: region.y,
    z: rand(region.z[0], region.z[1]),
    yaw: Math.PI,
  };
}
