import * as THREE from 'three';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';
import { mat, shade, makeTexture, COLORS } from './materials.js';
import { colorHex } from './cosmetics.js';

// Body profile: a soft jelly bean, slightly wider at the hips than the head.
const Y_BOT = -0.62;
const Y_TOP = 0.85;
const MID = (Y_TOP + Y_BOT) / 2;
const HALF = (Y_TOP - Y_BOT) / 2;

function profile(t) {
  const a = Math.PI * t;
  const y = MID - Math.cos(a) * HALF;
  const k = (y - Y_BOT) / (Y_TOP - Y_BOT);
  const R = 0.5 - 0.075 * k;
  return { y, r: R * Math.pow(Math.sin(a), 0.55) };
}

function tOfY(y) {
  return Math.acos(Math.max(-1, Math.min(1, -(y - MID) / HALF))) / Math.PI;
}

export function surfaceRadius(y) {
  return profile(tOfY(y)).r;
}

const G = {};
function geos() {
  if (G.body) return G;
  const pts = [];
  const N = 30;
  for (let i = 0; i < N; i++) {
    const p = profile(i / (N - 1));
    pts.push(new THREE.Vector2(Math.max(p.r, 0.0001), p.y));
  }
  G.body = new THREE.LatheGeometry(pts, 32);
  G.body.computeVertexNormals();
  G.eye = new THREE.SphereGeometry(0.15, 20, 14);
  G.arm = new THREE.CapsuleGeometry(0.1, 0.2, 4, 10);
  G.arm.translate(0, -0.17, 0);
  G.leg = new THREE.CapsuleGeometry(0.135, 0.14, 4, 10);
  G.leg.translate(0, -0.2, 0);
  G.blob = new THREE.CircleGeometry(0.55, 20);
  G.blob.rotateX(-Math.PI / 2);
  return G;
}

let blobMat = null;
function shadowMat() {
  if (blobMat) return blobMat;
  const c = document.createElement('canvas');
  c.width = c.height = 64;
  const g = c.getContext('2d');
  const grd = g.createRadialGradient(32, 32, 2, 32, 32, 31);
  grd.addColorStop(0, 'rgba(40,20,60,0.55)');
  grd.addColorStop(1, 'rgba(40,20,60,0)');
  g.fillStyle = grd;
  g.fillRect(0, 0, 64, 64);
  blobMat = new THREE.MeshBasicMaterial({ map: new THREE.CanvasTexture(c), transparent: true, depthWrite: false });
  return blobMat;
}

// ---------- textures ----------

const bodyTexCache = new Map();

function drawPattern(g, kind, col, x0, y0, w, h, base) {
  g.save();
  g.beginPath();
  g.rect(x0, y0, w, h);
  g.clip();
  g.fillStyle = col;
  g.strokeStyle = col;
  const W = 512;
  switch (kind) {
    case 'stripes':
      for (let y = y0 + 6; y < y0 + h; y += 28) g.fillRect(x0, y, w, 13);
      break;
    case 'dots':
      for (let y = y0 + 12, r = 0; y < y0 + h + 10; y += 26, r++)
        for (let x = (r % 2) * 22; x < W + 22; x += 44) {
          g.beginPath();
          g.ellipse(x, y, 8, 10, 0, 0, Math.PI * 2);
          g.fill();
        }
      break;
    case 'zigzag':
      g.lineWidth = 9;
      for (let y = y0 + 14; y < y0 + h + 10; y += 34) {
        g.beginPath();
        for (let x = 0; x <= W; x += 32) g.lineTo(x, y + ((x / 32) % 2 ? 12 : -2));
        g.stroke();
      }
      break;
    case 'checker': {
      const s = 32;
      for (let y = y0, r = 0; y < y0 + h; y += s * 0.75, r++)
        for (let x = (r % 2) * s; x < W; x += s * 2) g.fillRect(x, y, s, s * 0.75);
      break;
    }
    case 'stars':
      for (let y = y0 + 20, r = 0; y < y0 + h + 10; y += 40, r++)
        for (let x = (r % 2) * 32 + 16; x < W + 20; x += 64) star(g, x, y, 12, 5, 0.45);
      break;
    case 'hearts':
      for (let y = y0 + 18, r = 0; y < y0 + h + 10; y += 38, r++)
        for (let x = (r % 2) * 30 + 15; x < W + 20; x += 60) heart(g, x, y, 11);
      break;
    case 'split':
      g.fillRect(128, y0, 256, h);
      break;
    case 'belly':
      g.beginPath();
      g.ellipse(0, y0 + h * 0.62, 70, h * 0.55, 0, 0, Math.PI * 2);
      g.ellipse(W, y0 + h * 0.62, 70, h * 0.55, 0, 0, Math.PI * 2);
      g.fill();
      break;
    case 'sparkle':
      g.fillStyle = '#fff8c0';
      for (let i = 0; i < 70; i++) {
        const x = (i * 97.3) % W;
        const y = y0 + ((i * 53.7) % h);
        star(g, x, y, 3 + (i % 4) * 2, 4, 0.3);
      }
      break;
    default:
      break;
  }
  g.restore();
}

function star(g, x, y, r, n, inner) {
  g.beginPath();
  for (let i = 0; i < n * 2; i++) {
    const a = (i / (n * 2)) * Math.PI * 2 - Math.PI / 2;
    const rr = i % 2 ? r * inner : r;
    g.lineTo(x + Math.cos(a) * rr, y + Math.sin(a) * rr);
  }
  g.closePath();
  g.fill();
}

function heart(g, x, y, s) {
  g.beginPath();
  g.moveTo(x, y + s * 0.9);
  g.bezierCurveTo(x - s * 1.4, y - s * 0.1, x - s * 0.6, y - s * 1.1, x, y - s * 0.35);
  g.bezierCurveTo(x + s * 0.6, y - s * 1.1, x + s * 1.4, y - s * 0.1, x, y + s * 0.9);
  g.fill();
}

function bodyTexture(look) {
  const key = JSON.stringify([look.upper, look.lower, look.pattern, look.lowerPattern, look.patternColor]);
  if (bodyTexCache.has(key)) return bodyTexCache.get(key);
  const W = 512;
  const H = 256;
  const c = document.createElement('canvas');
  c.width = W;
  c.height = H;
  const g = c.getContext('2d');
  const up = colorHex(look.upper);
  const lo = colorHex(look.lower);
  const pc = colorHex(look.patternColor);
  const ySplit = (1 - tOfY(-0.18)) * H;
  g.fillStyle = up;
  g.fillRect(0, 0, W, ySplit);
  g.fillStyle = lo;
  g.fillRect(0, ySplit, W, H - ySplit);
  drawPattern(g, look.pattern, pc, 0, 0, W, ySplit, up);
  drawPattern(g, look.lowerPattern, shade(lo, -0.14), 0, ySplit, W, H - ySplit, lo);
  // waistband
  g.fillStyle = shade(lo, -0.2);
  g.fillRect(0, ySplit - 4, W, 8);

  // Face: little smile and blush, wrapped around u = 0 (the front).
  const yMouth = (1 - tOfY(0.27)) * H;
  const yBlush = (1 - tOfY(0.31)) * H;
  for (const x of [0, W]) {
    g.fillStyle = 'rgba(255,90,120,0.38)';
    g.beginPath();
    g.ellipse(x - 46, yBlush, 15, 8, 0, 0, Math.PI * 2);
    g.ellipse(x + 46, yBlush, 15, 8, 0, 0, Math.PI * 2);
    g.fill();
    g.strokeStyle = '#3a1f3d';
    g.lineWidth = 5;
    g.lineCap = 'round';
    g.beginPath();
    g.arc(x, yMouth - 8, 13, 0.25 * Math.PI, 0.75 * Math.PI);
    g.stroke();
  }
  const t = makeTexture(c);
  t.wrapT = THREE.ClampToEdgeWrapping;
  bodyTexCache.set(key, t);
  return t;
}

const eyeTexCache = new Map();
function eyeTexture(style, lidColor) {
  const key = style + lidColor;
  if (eyeTexCache.has(key)) return eyeTexCache.get(key);
  const W = 128;
  const H = 64;
  const c = document.createElement('canvas');
  c.width = W;
  c.height = H;
  const g = c.getContext('2d');
  g.fillStyle = '#ffffff';
  g.fillRect(0, 0, W, H);
  const cx = 32;
  const cy = 33;
  if (style === 'star') {
    g.fillStyle = '#2a1a4a';
    g.beginPath();
    g.ellipse(cx, cy, 13, 13, 0, 0, Math.PI * 2);
    g.fill();
    g.fillStyle = '#ffd23f';
    star(g, cx, cy, 10, 5, 0.45);
  } else {
    g.fillStyle = '#1d1430';
    g.beginPath();
    g.ellipse(cx, cy, 12, 13, 0, 0, Math.PI * 2);
    g.fill();
    g.fillStyle = '#ffffff';
    g.beginPath();
    g.ellipse(cx - 4, cy - 5, 4, 4, 0, 0, Math.PI * 2);
    g.fill();
    g.beginPath();
    g.ellipse(cx + 4, cy + 4, 2, 2, 0, 0, Math.PI * 2);
    g.fill();
  }
  g.fillStyle = lidColor;
  if (style === 'sleepy') {
    g.fillRect(0, 0, W, 26);
    g.fillStyle = '#1d1430';
    g.fillRect(0, 24, W, 3);
  } else if (style === 'fierce') {
    g.beginPath();
    g.moveTo(0, 0);
    g.lineTo(W, 0);
    g.lineTo(W, 10);
    g.lineTo(46, 10);
    g.lineTo(18, 28);
    g.lineTo(0, 22);
    g.closePath();
    g.fill();
  } else if (style === 'happy') {
    g.beginPath();
    g.moveTo(0, H);
    g.lineTo(0, 46);
    g.quadraticCurveTo(cx, 34, 64, 46);
    g.lineTo(W, 46);
    g.lineTo(W, H);
    g.closePath();
    g.fill();
  }
  const t = makeTexture(c);
  eyeTexCache.set(key, t);
  return t;
}

// ---------- hats & accessories ----------

function m(color, rough = 0.4, extra = {}) {
  return mat(color, { rough, ...extra });
}

function mesh(geo, material, x = 0, y = 0, z = 0) {
  const o = new THREE.Mesh(geo, material);
  o.position.set(x, y, z);
  o.castShadow = true;
  return o;
}

function buildHat(id, look) {
  const g = new THREE.Group();
  const accent = colorHex(look.patternColor === look.upper ? 'white' : look.patternColor);
  const top = 0.82;
  switch (id) {
    case 'beanie': {
      const cap = mesh(new THREE.SphereGeometry(0.4, 20, 10, 0, Math.PI * 2, 0, Math.PI / 2), m(colorHex(look.lower), 0.8), 0, top - 0.16, 0);
      cap.scale.set(1, 0.85, 1);
      g.add(cap);
      g.add(mesh(new THREE.TorusGeometry(0.39, 0.07, 8, 24).rotateX(Math.PI / 2), m(accent, 0.8), 0, top - 0.14, 0));
      g.add(mesh(new THREE.SphereGeometry(0.12, 10, 8), m(accent, 0.9), 0, top + 0.22, 0));
      break;
    }
    case 'propeller': {
      const cap = mesh(new THREE.SphereGeometry(0.4, 20, 10, 0, Math.PI * 2, 0, Math.PI / 2), m(COLORS.yellow), 0, top - 0.17, 0);
      cap.scale.set(1, 0.7, 1);
      g.add(cap);
      const brim = mesh(new THREE.CylinderGeometry(0.28, 0.28, 0.03, 16, 1, false, -0.9, 1.8), m(COLORS.red), 0, top - 0.12, 0.25);
      g.add(brim);
      g.add(mesh(new THREE.CylinderGeometry(0.025, 0.025, 0.14, 6), m('#888'), 0, top + 0.17, 0));
      const prop = new THREE.Group();
      prop.position.set(0, top + 0.24, 0);
      const bladeGeo = new THREE.BoxGeometry(0.42, 0.02, 0.09);
      prop.add(mesh(bladeGeo, m(COLORS.red), 0.21, 0, 0));
      prop.add(mesh(bladeGeo, m(COLORS.blue), -0.21, 0, 0));
      g.add(prop);
      g.userData.spinner = prop;
      break;
    }
    case 'cone': {
      const c = mesh(new THREE.ConeGeometry(0.3, 0.6, 18), m(COLORS.orange, 0.5), 0, top + 0.17, 0);
      g.add(c);
      g.add(mesh(new THREE.CylinderGeometry(0.17, 0.215, 0.1, 18), m('#ffffff'), 0, top + 0.17, 0));
      g.add(mesh(new THREE.BoxGeometry(0.62, 0.05, 0.62), m(COLORS.orange, 0.5), 0, top - 0.12, 0));
      break;
    }
    case 'party': {
      const tex = document.createElement('canvas');
      tex.width = tex.height = 64;
      const x = tex.getContext('2d');
      x.fillStyle = colorHex(look.upper === 'purple' ? 'teal' : 'purple');
      x.fillRect(0, 0, 64, 64);
      x.fillStyle = COLORS.yellow;
      for (let i = 0; i < 64; i += 16) x.fillRect(0, i, 64, 7);
      g.add(mesh(new THREE.ConeGeometry(0.22, 0.55, 18), mat('#ffffff', { map: makeTexture(tex), rough: 0.5 }), 0, top + 0.15, 0));
      g.add(mesh(new THREE.SphereGeometry(0.08, 10, 8), m(COLORS.hotpink, 0.9), 0, top + 0.45, 0));
      break;
    }
    case 'cat':
    case 'bunny': {
      const isCat = id === 'cat';
      for (const s of [-1, 1]) {
        const e = mesh(
          isCat ? new THREE.ConeGeometry(0.14, 0.3, 4) : new THREE.CapsuleGeometry(0.08, 0.42, 4, 8),
          m(colorHex(look.upper)),
          s * 0.19,
          top + (isCat ? 0.06 : 0.22),
          0
        );
        e.rotation.z = -s * 0.25;
        if (isCat) e.rotation.y = Math.PI / 4;
        g.add(e);
        const inner = mesh(
          isCat ? new THREE.ConeGeometry(0.08, 0.18, 4) : new THREE.CapsuleGeometry(0.045, 0.3, 4, 8),
          m(COLORS.pink),
          s * 0.19,
          top + (isCat ? 0.04 : 0.22),
          isCat ? 0.05 : 0.04
        );
        inner.rotation.copy(e.rotation);
        g.add(inner);
      }
      break;
    }
    case 'tophat': {
      g.add(mesh(new THREE.CylinderGeometry(0.46, 0.46, 0.04, 24), m(COLORS.black, 0.5), 0, top - 0.08, 0));
      g.add(mesh(new THREE.CylinderGeometry(0.27, 0.3, 0.5, 24), m(COLORS.black, 0.5), 0, top + 0.17, 0));
      g.add(mesh(new THREE.CylinderGeometry(0.305, 0.305, 0.09, 24), m(COLORS.red, 0.5), 0, top + 0.0, 0));
      break;
    }
    case 'chef': {
      g.add(mesh(new THREE.CylinderGeometry(0.33, 0.33, 0.2, 20), m('#ffffff', 0.85), 0, top - 0.05, 0));
      for (let i = 0; i < 5; i++) {
        const a = (i / 5) * Math.PI * 2;
        g.add(mesh(new THREE.SphereGeometry(0.2, 12, 10), m('#ffffff', 0.85), Math.cos(a) * 0.17, top + 0.18, Math.sin(a) * 0.17));
      }
      g.add(mesh(new THREE.SphereGeometry(0.22, 12, 10), m('#ffffff', 0.85), 0, top + 0.28, 0));
      break;
    }
    case 'sprout': {
      g.add(mesh(new THREE.CylinderGeometry(0.025, 0.03, 0.25, 6), m(COLORS.green), 0, top + 0.08, 0));
      for (const s of [-1, 1]) {
        const leaf = mesh(new THREE.SphereGeometry(0.13, 12, 8), m(COLORS.lime), s * 0.12, top + 0.22, 0);
        leaf.scale.set(1.2, 0.35, 0.7);
        leaf.rotation.z = s * 0.4;
        g.add(leaf);
      }
      break;
    }
    case 'antenna': {
      for (const s of [-1, 1]) {
        const stalk = mesh(new THREE.CylinderGeometry(0.02, 0.02, 0.34, 6), m('#444'), s * 0.14, top + 0.1, 0);
        stalk.rotation.z = -s * 0.3;
        g.add(stalk);
        g.add(mesh(new THREE.SphereGeometry(0.075, 10, 8), m(COLORS.lime, 0.2, { emissive: '#5a8f00', emissiveIntensity: 0.6 }), s * 0.2, top + 0.26, 0));
      }
      break;
    }
    case 'viking': {
      const helm = mesh(new THREE.SphereGeometry(0.42, 20, 10, 0, Math.PI * 2, 0, Math.PI / 2), m('#b8bcc8', 0.3, { metal: 0.6 }), 0, top - 0.18, 0);
      helm.scale.set(1, 0.8, 1);
      g.add(helm);
      g.add(mesh(new THREE.TorusGeometry(0.41, 0.045, 8, 24).rotateX(Math.PI / 2), m(COLORS.brown, 0.6), 0, top - 0.16, 0));
      for (const s of [-1, 1]) {
        const horn = mesh(new THREE.ConeGeometry(0.08, 0.36, 10), m('#fff4dc', 0.5), s * 0.42, top + 0.04, 0);
        horn.rotation.z = -s * 1.0;
        g.add(horn);
      }
      break;
    }
    case 'halo': {
      const h = mesh(new THREE.TorusGeometry(0.28, 0.045, 10, 28).rotateX(Math.PI / 2), m(COLORS.gold, 0.2, { emissive: '#ffb300', emissiveIntensity: 0.7 }), 0, top + 0.3, 0);
      g.add(h);
      g.userData.bob = h;
      break;
    }
    case 'crown': {
      const goldM = m(COLORS.gold, 0.2, { metal: 0.7 });
      g.add(mesh(new THREE.CylinderGeometry(0.3, 0.3, 0.18, 20, 1, true), goldM, 0, top + 0.02, 0));
      for (let i = 0; i < 6; i++) {
        const a = (i / 6) * Math.PI * 2;
        g.add(mesh(new THREE.ConeGeometry(0.07, 0.17, 8), goldM, Math.cos(a) * 0.29, top + 0.19, Math.sin(a) * 0.29));
        g.add(mesh(new THREE.SphereGeometry(0.04, 8, 6), m(i % 2 ? COLORS.red : COLORS.sky, 0.2), Math.cos(a) * 0.3, top + 0.02, Math.sin(a) * 0.3));
      }
      break;
    }
    default:
      break;
  }
  return g;
}

function buildAccessory(id, look) {
  const g = new THREE.Group();
  const accent = colorHex(look.patternColor);
  switch (id) {
    case 'scarf': {
      const r = surfaceRadius(0.12);
      g.add(mesh(new THREE.TorusGeometry(r, 0.09, 8, 26).rotateX(Math.PI / 2), m(COLORS.red, 0.85), 0, 0.12, 0));
      const tail = mesh(new THREE.BoxGeometry(0.16, 0.42, 0.07), m(COLORS.red, 0.85), 0.18, -0.08, r + 0.02);
      tail.rotation.z = 0.15;
      g.add(tail);
      break;
    }
    case 'bowtie': {
      const r = surfaceRadius(0.1);
      for (const s of [-1, 1]) {
        const w = mesh(new THREE.ConeGeometry(0.11, 0.18, 4), m(accent), s * 0.09, 0.1, r + 0.02);
        w.rotation.z = (s * Math.PI) / 2;
        g.add(w);
      }
      g.add(mesh(new THREE.SphereGeometry(0.05, 8, 6), m(accent), 0, 0.1, r + 0.04));
      break;
    }
    case 'glasses':
    case 'shades': {
      const isShades = id === 'shades';
      const frameM = m(isShades ? '#111' : '#3a2a20', 0.3);
      for (const s of [-1, 1]) {
        g.add(mesh(new THREE.TorusGeometry(0.15, 0.025, 8, 20), frameM, s * 0.16, 0.47, 0.5));
        if (isShades) {
          const lens = mesh(new THREE.CircleGeometry(0.15, 20), m('#14141e', 0.1, { metal: 0.4 }), s * 0.16, 0.47, 0.505);
          g.add(lens);
        }
      }
      g.add(mesh(new THREE.BoxGeometry(0.06, 0.025, 0.025), frameM, 0, 0.49, 0.5));
      break;
    }
    case 'mustache': {
      for (const s of [-1, 1]) {
        const h = mesh(new THREE.CapsuleGeometry(0.045, 0.14, 4, 8), m('#3a2418', 0.8), s * 0.09, 0.3, surfaceRadius(0.3) + 0.01);
        h.rotation.z = (s * Math.PI) / 2 + s * 0.35;
        g.add(h);
      }
      break;
    }
    case 'backpack': {
      const r = surfaceRadius(0.05);
      const bp = mesh(new THREE.BoxGeometry(0.5, 0.55, 0.22), m(COLORS.orange, 0.6), 0, 0.02, -r - 0.05);
      g.add(bp);
      g.add(mesh(new THREE.BoxGeometry(0.4, 0.2, 0.08), m(COLORS.yellow, 0.6), 0, -0.1, -r - 0.18));
      break;
    }
    case 'headphones': {
      g.add(mesh(new THREE.TorusGeometry(0.42, 0.04, 8, 24, Math.PI), m('#222', 0.3), 0, 0.55, 0));
      for (const s of [-1, 1]) {
        const cup = mesh(new THREE.CylinderGeometry(0.13, 0.13, 0.1, 16), m(COLORS.hotpink, 0.35), s * 0.43, 0.52, 0);
        cup.rotation.z = Math.PI / 2;
        g.add(cup);
      }
      break;
    }
    case 'cape': {
      const geo = new THREE.PlaneGeometry(0.85, 1.0, 4, 6);
      const pos = geo.attributes.position;
      for (let i = 0; i < pos.count; i++) {
        const x = pos.getX(i);
        const y = pos.getY(i);
        pos.setZ(i, -Math.cos((x / 0.85) * Math.PI) * 0.12 - (0.5 - y) * 0.08);
      }
      geo.computeVertexNormals();
      const cape = mesh(geo, mat(COLORS.red, { rough: 0.7, side: THREE.DoubleSide }), 0, -0.22, -0.48);
      const pivot = new THREE.Group();
      pivot.position.set(0, 0.25, 0);
      cape.position.y = -0.47;
      pivot.add(cape);
      g.add(pivot);
      g.userData.cape = pivot;
      break;
    }
    case 'medal': {
      const r = surfaceRadius(0.0);
      g.add(mesh(new THREE.TorusGeometry(surfaceRadius(0.15), 0.025, 6, 24).rotateX(Math.PI / 2 - 0.25), m(COLORS.blue), 0, 0.16, 0.02));
      const disc = mesh(new THREE.CylinderGeometry(0.11, 0.11, 0.03, 18), m(COLORS.gold, 0.2, { metal: 0.7 }), 0, -0.04, r + 0.02);
      disc.rotation.x = Math.PI / 2;
      g.add(disc);
      break;
    }
    default:
      break;
  }
  return g;
}

// ---------- model ----------

export class BeanModel {
  constructor(look) {
    const g = geos();
    this.root = new THREE.Group();
    this.tilt = new THREE.Group();
    this.squash = new THREE.Group();
    this.inner = new THREE.Group();
    this.root.add(this.tilt);
    this.tilt.add(this.squash);
    this.squash.position.y = -0.85;
    this.squash.add(this.inner);
    this.inner.position.y = 0.85;

    this.bodyMat = new THREE.MeshStandardMaterial({ roughness: 0.3, metalness: 0 });
    this.body = new THREE.Mesh(g.body, this.bodyMat);
    this.body.castShadow = true;
    this.inner.add(this.body);

    this.eyeMat = new THREE.MeshStandardMaterial({ roughness: 0.15 });
    this.eyes = [];
    for (const s of [-1, 1]) {
      const e = new THREE.Mesh(g.eye, this.eyeMat);
      e.position.set(s * 0.158, 0.47, 0.345);
      e.rotation.y = s * 0.28;
      e.scale.set(s, 1.15, 0.8);
      this.inner.add(e);
      this.eyes.push(e);
    }

    this.limbMat = new THREE.MeshStandardMaterial({ roughness: 0.35 });
    this.legMat = new THREE.MeshStandardMaterial({ roughness: 0.35 });
    this.arms = [];
    this.legs = [];
    for (const s of [-1, 1]) {
      const arm = new THREE.Group();
      arm.position.set(s * 0.43, 0.05, 0);
      const am = new THREE.Mesh(g.arm, this.limbMat);
      am.castShadow = true;
      arm.add(am);
      this.inner.add(arm);
      this.arms.push(arm);
      const leg = new THREE.Group();
      leg.position.set(s * 0.2, -0.48, 0.02);
      const lm = new THREE.Mesh(g.leg, this.legMat);
      lm.castShadow = true;
      leg.add(lm);
      this.inner.add(leg);
      this.legs.push(leg);
    }
    this.hat = null;
    this.acc = null;

    this.blob = new THREE.Mesh(g.blob, shadowMat());
    this.blob.renderOrder = 1;

    this.sq = 1;
    this.sqV = 0;
    this.phase = Math.random() * 10;
    this.run = 0;
    this.blinkT = 1 + Math.random() * 3;
    this.time = Math.random() * 10;
    this.diveAmt = 0;
    this.setLook(look);
  }

  setLook(look) {
    this.look = { ...look };
    this.bodyMat.map = bodyTexture(look);
    this.bodyMat.needsUpdate = true;
    this.eyeMat.map = eyeTexture(look.eyes || 'round', colorHex(look.upper));
    this.eyeMat.needsUpdate = true;
    this.limbMat.color.set(colorHex(look.upper));
    this.legMat.color.set(shade(colorHex(look.lower), -0.08));
    if (this.hat) this.inner.remove(this.hat);
    if (this.acc) this.inner.remove(this.acc);
    this.hat = buildHat(look.hat, look);
    this.acc = buildAccessory(look.accessory, look);
    this.inner.add(this.hat, this.acc);
  }

  setShadows(on) {
    this.root.traverse((o) => {
      if (o.isMesh) o.castShadow = on;
    });
  }

  kick(amount) {
    this.sqV += amount;
  }

  // st: { speed, grounded, state, vy, grabbing, celebrate, sad, dt }
  update(dt, st) {
    this.time += dt;
    const t = this.time;
    const runTarget = st.grounded ? Math.min(1, st.speed / 7) : 0;
    this.run += (runTarget - this.run) * Math.min(1, dt * 10);
    const run = this.run;
    this.phase += dt * (7 + 8 * run);

    // squash & stretch spring
    const acc = (1 - this.sq) * 220 - this.sqV * 13;
    this.sqV += acc * dt;
    this.sq += this.sqV * dt;
    const s = Math.max(0.6, Math.min(1.45, this.sq));
    this.squash.scale.set(1 / Math.sqrt(s), s, 1 / Math.sqrt(s));

    const [aL, aR] = this.arms;
    const [lL, lR] = this.legs;
    const sinP = Math.sin(this.phase);
    let lean = 0;
    let bob = 0;
    const state = st.state;

    const diveTarget = state === 'dive' ? 1 : 0;
    this.diveAmt += (diveTarget - this.diveAmt) * Math.min(1, dt * (diveTarget ? 14 : 6));

    if (state === 'tumble') {
      const f = Math.sin(t * 22);
      aL.rotation.set(f * 0.8, 0, -2.2 + f * 0.4);
      aR.rotation.set(-f * 0.8, 0, 2.2 - f * 0.4);
      lL.rotation.set(0.6 + f * 0.6, 0, -0.3);
      lR.rotation.set(-0.6 - f * 0.6, 0, 0.3);
    } else if (this.diveAmt > 0.3) {
      aL.rotation.set(-2.9, 0, -0.25);
      aR.rotation.set(-2.9, 0, 0.25);
      lL.rotation.set(0.3, 0, -0.15);
      lR.rotation.set(0.3, 0, 0.15);
    } else if (st.celebrate) {
      const w = Math.sin(t * 12);
      aL.rotation.set(0, 0, -2.6 + w * 0.35);
      aR.rotation.set(0, 0, 2.6 - w * 0.35);
      lL.rotation.set(Math.sin(t * 9) * 0.4, 0, 0);
      lR.rotation.set(-Math.sin(t * 9) * 0.4, 0, 0);
      bob = Math.abs(Math.sin(t * 6)) * 0.35;
    } else if (st.sad) {
      aL.rotation.set(0.2, 0, -0.1);
      aR.rotation.set(0.2, 0, 0.1);
      lL.rotation.set(0, 0, 0);
      lR.rotation.set(0, 0, 0);
      lean = 0.25;
    } else if (!st.grounded) {
      const f = Math.sin(t * 18);
      aL.rotation.set(-0.3 + f * 0.25, 0, -1.9 - f * 0.3);
      aR.rotation.set(-0.3 - f * 0.25, 0, 1.9 + f * 0.3);
      lL.rotation.set(-0.7 + f * 0.3, 0, 0);
      lR.rotation.set(0.4 - f * 0.3, 0, 0);
      lean = 0.1;
    } else {
      const swing = 0.95 * run;
      lL.rotation.set(sinP * swing, 0, 0);
      lR.rotation.set(-sinP * swing, 0, 0);
      const idle = (1 - run) * Math.sin(t * 2.2) * 0.06;
      if (st.grabbing) {
        aL.rotation.set(-1.45, 0, -0.12);
        aR.rotation.set(-1.45, 0, 0.12);
      } else {
        aL.rotation.set(-sinP * 0.85 * run, 0, -0.22 - 0.2 * run - idle);
        aR.rotation.set(sinP * 0.85 * run, 0, 0.22 + 0.2 * run + idle);
      }
      bob = Math.abs(Math.sin(this.phase)) * 0.07 * run + (1 - run) * Math.sin(t * 2.2) * 0.012;
      lean = 0.17 * run;
    }

    this.tilt.rotation.x = lean * (1 - this.diveAmt) + this.diveAmt * 1.45;
    this.tilt.position.y = -this.diveAmt * 0.42;
    this.tilt.rotation.z = state === 'tumble' ? 0 : Math.sin(this.phase * 0.5) * 0.05 * run;
    this.inner.position.y = 0.85 + bob;

    // blink
    this.blinkT -= dt;
    let eyeY = 1.15;
    if (state === 'tumble') eyeY = 0.25;
    else if (this.blinkT < 0) {
      eyeY = 0.15;
      if (this.blinkT < -0.11) this.blinkT = 1.5 + Math.random() * 3.5;
    }
    for (const e of this.eyes) e.scale.y += (eyeY - e.scale.y) * Math.min(1, dt * 30);

    if (this.hat && this.hat.userData.spinner) this.hat.userData.spinner.rotation.y += dt * (6 + st.speed * 3 + (st.grounded ? 0 : 20));
    if (this.hat && this.hat.userData.bob) this.hat.userData.bob.position.y = 0.82 + 0.3 + Math.sin(t * 3) * 0.04;
    if (this.acc && this.acc.userData.cape) this.acc.userData.cape.rotation.x = 0.15 + run * 0.55 + (st.grounded ? 0 : 0.5) + Math.sin(t * 9) * 0.05 * run;
  }

  dispose() {
    this.bodyMat.dispose();
    this.eyeMat.dispose();
    this.limbMat.dispose();
    this.legMat.dispose();
  }
}
