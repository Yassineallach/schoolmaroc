// Mathematical hands. A played line is classified on two independent axes:
//   Pattern: what the digits are (replaces poker rank combinations)
//   Form:    which operators join them (replaces suit uniformity / Flush)
// Line score = (tile chips + Pattern chips + Form chips) × (Pattern mult + Form mult), then modifiers.
// Each Pattern levels up with a Planet, each Form with a Moon (both sold in Orbit packs).
// Ranks are listed lowest to highest. When several Patterns match, the highest rank wins,
// and every lower one that also matches still counts for "contains X" effects.

const patternRows = [
  // id, name, rule, minLen, chips, mult, +chips/lvl, +mult/lvl, planet, reference hand / planet, secret
  // Ranked by how hard each Pattern is to reach on a real target (tools/reach-patterns.mjs), not by
  // poker rarity: digits are chosen freely, so repeated digits (Pair … Quint) are easy and cheap,
  // while ordered digits (Progression, Geometric) get harder as lines get longer.
  ['scatter', 'Scatter', 'No other pattern applies.', 2, 5, 1, 10, 1, 'Sedna', 'High Card / Pluto'],
  ['pair', 'Pair', 'Two cells share a digit.', 2, 10, 2, 15, 1, 'Ceres', 'Pair / Mercury'],
  ['two_pair', 'Two Pair', 'Two different digits each appear twice.', 4, 15, 2, 15, 1, 'Vesta', 'Two Pair / Uranus'],
  ['triple', 'Triple', 'Three cells share a digit.', 3, 20, 2, 15, 1, 'Juno', 'Three of a Kind / Venus'],
  ['distinct', 'Distinct', 'Four or more cells, all different digits (the classic Kakuro rule).', 4, 25, 2, 20, 1, 'Pallas', 'none (new)'],
  ['parity', 'Parity', 'Three or more cells, all even or all odd.', 3, 25, 3, 15, 2, 'Hygiea', 'none (new)'],
  ['full_house', 'Full House', 'A Triple and a Pair in a 5-cell line.', 5, 30, 3, 20, 1, 'Quaoar', 'Full House / Earth'],
  ['quad', 'Quad', 'Four cells share a digit.', 4, 30, 3, 20, 1, 'Ixion', 'Four of a Kind / Mars'],
  ['sequence', 'Sequence', 'Three or more cells that are consecutive values once sorted (3-5-4).', 3, 30, 4, 30, 3, 'Haumea', 'Straight / Saturn'],
  ['quint', 'Quint', 'Five cells share a digit. Secret until first played.', 5, 35, 4, 20, 2, 'Gonggong', 'Five of a Kind / Planet X', true],
  ['prime_set', 'Prime Set', 'Three or more cells, every one prime (2, 3, 5, 7).', 3, 35, 4, 25, 2, 'Makemake', 'none (new)'],
  ['palindrome', 'Palindrome', 'Four or more cells reading the same both ways, not all equal (8-1-1-8, 3-5-7-5-3).', 4, 40, 4, 25, 2, 'Varuna', 'none (new)'],
  ['progression', 'Progression', 'Three or more cells in cell order with a constant step of 2 or more (1-3-5, 9-6-3).', 3, 45, 4, 30, 3, 'Orcus', 'none (new)'],
  ['geometric', 'Geometric', 'Three or more cells in cell order with a constant ratio of 2 or more (1-2-4, 9-3-1).', 3, 70, 7, 35, 3, 'Eris', 'Straight Flush / Neptune (top regular hand)'],
];

const formRows = [
  // id, name, rule, chips, mult, +chips/lvl, +mult/lvl, moon, reference
  ['simple', 'Simple', 'A 2-cell line (one operator, any type).', 0, 0, 5, 1, 'Phobos', 'none (new)'],
  ['sum', 'Sum', '3+ cells, every operator is +.', 0, 0, 10, 1, 'Io', 'Flush / Jupiter (operator uniformity)'],
  ['difference', 'Difference', '3+ cells, every operator is −.', 10, 1, 15, 1, 'Europa', 'none (new; extends Flush)'],
  ['product', 'Product', '3+ cells, every operator is ×.', 15, 2, 15, 1, 'Ganymede', 'none (new; extends Flush)'],
  ['quotient', 'Quotient', '3+ cells, every operator is ÷.', 25, 3, 20, 2, 'Callisto', 'none (new; extends Flush)'],
  ['blend', 'Blend', 'Exactly two operator types.', 5, 1, 10, 1, 'Titan', 'none (new)'],
  ['triad', 'Triad', 'Exactly three operator types.', 15, 2, 15, 2, 'Triton', 'Flush House / Ceres (secret tier)'],
  ['spectrum', 'Spectrum', 'All four operators in one 5-cell line.', 40, 4, 25, 3, 'Enceladus', 'Flush Five / Eris (secret tier)'],
];

export const patterns = patternRows.map(([id, name, rule, minLen, chips, mult, lvlChips, lvlMult, celestial, ref, secret]) =>
  ({ id, name, rule, minLen, chips, mult, lvlChips, lvlMult, celestial, ref, secret: !!secret }));

export const forms = formRows.map(([id, name, rule, chips, mult, lvlChips, lvlMult, celestial, ref]) =>
  ({ id, name, rule, chips, mult, lvlChips, lvlMult, celestial, ref }));

// Planet and Moon cards are generated from the hands above: one per Pattern and per Form.
export const celestials = [
  ...patterns.map(p => ({ id: 'planet_' + p.id, name: p.celestial, kind: 'Planet', levels: p.name,
    effect: `Level up ${p.name}: +${p.lvlChips} Chips, +${p.lvlMult} Mult.`, ref: p.ref })),
  ...forms.map(f => ({ id: 'moon_' + f.id, name: f.celestial, kind: 'Moon', levels: f.name,
    effect: `Level up ${f.name}: +${f.lvlChips} Chips, +${f.lvlMult} Mult.`, ref: f.ref })),
];
