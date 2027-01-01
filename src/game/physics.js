import RAPIER from '@dimforge/rapier3d-compat';

export let R = null;

export async function initPhysics() {
  if (!R) {
    await RAPIER.init();
    R = RAPIER;
  }
  return R;
}

// Collision groups: (membership << 16) | filter
export const G_STATIC = 0x0001;
export const G_CHAR = 0x0002;
export const G_OBST = 0x0004;
export const G_SENSOR = 0x0008;

export const groups = (member, filter) => (member << 16) | filter;
export const CHAR_GROUPS = groups(G_CHAR, G_STATIC | G_CHAR | G_OBST);
export const WORLD_GROUPS = groups(G_STATIC, G_CHAR | G_OBST);
export const OBST_GROUPS = groups(G_OBST, G_CHAR | G_STATIC);
// Filter used for ground/shadow probes that should ignore contestants.
export const PROBE_NO_CHARS = groups(0xffff, G_STATIC | G_OBST);
export const PROBE_ALL = groups(0xffff, G_STATIC | G_OBST | G_CHAR);

export const GRAVITY = -30;
