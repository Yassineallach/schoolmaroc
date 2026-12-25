import * as THREE from 'three';

export const COLORS = {
  pink: '#ff6fae',
  hotpink: '#ff3d8b',
  red: '#ff4d5e',
  orange: '#ff8c42',
  peach: '#ffb38a',
  yellow: '#ffd23f',
  lime: '#a6e22e',
  green: '#3ccf7a',
  mint: '#8ef0c8',
  teal: '#22c3b5',
  sky: '#4cc9f0',
  blue: '#4f6bff',
  navy: '#3a3f8f',
  purple: '#8b5cf6',
  lilac: '#c9a2ff',
  white: '#f7f7ff',
  grey: '#9aa3b8',
  black: '#2b2d42',
  brown: '#a8673f',
  gold: '#ffc83d',
};

// Course palette: candy brights that stay readable next to each other.
export const COURSE = {
  floorA: '#ffd9ec',
  floorB: '#ffc1dd',
  edge: '#ff6fae',
  blue: '#5aa9ff',
  blueDark: '#3d7bf0',
  yellow: '#ffd23f',
  orange: '#ff8c42',
  purple: '#9b6bff',
  mint: '#6fe3c1',
  red: '#ff4d6d',
  white: '#fbfbff',
  hazard: '#ff4d6d',
  pole: '#ffe9f3',
};

const matCache = new Map();

export function mat(color, opts = {}) {
  const key = color + JSON.stringify(opts);
  let m = matCache.get(key);
  if (!m) {
    m = new THREE.MeshStandardMaterial({
      color,
      roughness: opts.rough ?? 0.42,
      metalness: opts.metal ?? 0,
      emissive: opts.emissive ?? '#000000',
      emissiveIntensity: opts.emissiveIntensity ?? 1,
      transparent: !!opts.transparent,
      opacity: opts.opacity ?? 1,
      map: opts.map ?? null,
      side: opts.side ?? THREE.FrontSide,
      flatShading: !!opts.flat,
    });
    matCache.set(key, m);
  }
  return m;
}

const texCache = new Map();

function canvas(w, h) {
  const c = document.createElement('canvas');
  c.width = w;
  c.height = h;
  return c;
}

export function makeTexture(c, repeat = [1, 1]) {
  const t = new THREE.CanvasTexture(c);
  t.colorSpace = THREE.SRGBColorSpace;
  t.wrapS = t.wrapT = THREE.RepeatWrapping;
  t.repeat.set(repeat[0], repeat[1]);
  t.anisotropy = 4;
  return t;
}

// Striped floor texture for course surfaces.
export function stripeTex(a, b, stripes = 4, diagonal = false) {
  const key = `s${a}${b}${stripes}${diagonal}`;
  if (texCache.has(key)) return texCache.get(key);
  const c = canvas(128, 128);
  const g = c.getContext('2d');
  g.fillStyle = a;
  g.fillRect(0, 0, 128, 128);
  g.fillStyle = b;
  const s = 128 / stripes;
  if (diagonal) {
    for (let i = -stripes * 2; i < stripes * 2; i += 2) {
      g.beginPath();
      g.moveTo(i * s, 0);
      g.lineTo(i * s + s, 0);
      g.lineTo(i * s + s + 128, 128);
      g.lineTo(i * s + 128, 128);
      g.fill();
    }
  } else {
    for (let i = 0; i < stripes; i += 2) g.fillRect(0, i * s, 128, s);
  }
  const t = makeTexture(c);
  texCache.set(key, t);
  return t;
}

export function checkerTex(a, b, n = 4) {
  const key = `c${a}${b}${n}`;
  if (texCache.has(key)) return texCache.get(key);
  const c = canvas(128, 128);
  const g = c.getContext('2d');
  const s = 128 / n;
  for (let y = 0; y < n; y++)
    for (let x = 0; x < n; x++) {
      g.fillStyle = (x + y) % 2 ? a : b;
      g.fillRect(x * s, y * s, s, s);
    }
  const t = makeTexture(c);
  texCache.set(key, t);
  return t;
}

// Soft tile texture: base colour with a rounded lighter inset, reads as a padded floor.
export function padTex(a, b) {
  const key = `p${a}${b}`;
  if (texCache.has(key)) return texCache.get(key);
  const c = canvas(128, 128);
  const g = c.getContext('2d');
  g.fillStyle = a;
  g.fillRect(0, 0, 128, 128);
  g.fillStyle = b;
  roundRect(g, 8, 8, 112, 112, 22);
  g.fill();
  const t = makeTexture(c);
  texCache.set(key, t);
  return t;
}

export function arrowTex(a, b) {
  const key = `a${a}${b}`;
  if (texCache.has(key)) return texCache.get(key);
  const c = canvas(128, 128);
  const g = c.getContext('2d');
  g.fillStyle = a;
  g.fillRect(0, 0, 128, 128);
  g.fillStyle = b;
  g.beginPath();
  g.moveTo(64, 14);
  g.lineTo(112, 64);
  g.lineTo(84, 64);
  g.lineTo(84, 114);
  g.lineTo(44, 114);
  g.lineTo(44, 64);
  g.lineTo(16, 64);
  g.closePath();
  g.fill();
  const t = makeTexture(c);
  texCache.set(key, t);
  return t;
}

export function roundRect(g, x, y, w, h, r) {
  g.beginPath();
  g.moveTo(x + r, y);
  g.arcTo(x + w, y, x + w, y + h, r);
  g.arcTo(x + w, y + h, x, y + h, r);
  g.arcTo(x, y + h, x, y, r);
  g.arcTo(x, y, x + w, y, r);
  g.closePath();
}

export function shade(hex, amt) {
  const c = new THREE.Color(hex);
  const hsl = {};
  c.getHSL(hsl);
  c.setHSL(hsl.h, hsl.s, Math.max(0, Math.min(1, hsl.l + amt)));
  return '#' + c.getHexString();
}
