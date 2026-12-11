// Mathematical hands. A played line is classified on two independent axes:
//   Pattern: what the digits are (replaces poker rank combinations)
//   Form:    which operators join them (replaces suit uniformity / Flush)
// Line score = (tile chips + Pattern chips + Form chips) × (Pattern mult + Form mult), then modifiers.
// Each Pattern levels up with a Planet, each Form with a Moon (both sold in Orbit packs).
// Ranks are listed lowest to highest. When several Patterns match, the highest rank wins,
// and every lower one that also matches still counts for "contains X" effects.

const patternRows = [
  // id, name, rule, minLen, chips, mult, +chips/lvl, +mult/lvl, planet, reference hand / planet, secret
  // A digit may appear only once per line (the Kakuro rule), so Patterns describe what the digits
  // are like, never repeats. Six hands, ranked by how hard each is to reach on a real target
  // (tools/reach-patterns.mjs).
  ['scatter', 'Scatter', 'No Pattern applies.', 2, 5, 1, 10, 1, 'Sedna', 'High Card / Pluto'],
  ['parity', 'Evens or Odds', 'Three or more cells, all even or all odd (2-8-4, 9-1-5).', 3, 20, 2, 15, 1, 'Hygiea', 'Flush / Jupiter'],
  ['sequence', 'Run', 'Three or more cells holding consecutive values, in any order (3-5-4).', 3, 30, 3, 20, 2, 'Haumea', 'Straight / Saturn'],
  ['prime_set', 'Primes', 'Three or more cells, every one prime (2, 3, 5, 7).', 3, 40, 4, 25, 2, 'Makemake', 'none (new)'],
  ['progression', 'Step', 'Three or more cells in cell order with the same gap of 2 or more (1-3-5, 9-6-3).', 3, 50, 5, 30, 3, 'Orcus', 'none (new)'],
  ['geometric', 'Ratio', 'Three or more cells in cell order, each the last one times the same number (1-2-4, 9-3-1).', 3, 70, 7, 35, 3, 'Eris', 'Straight Flush / Neptune (top hand)'],
];

const formRows = [
  // id, name, rule, chips, mult, +chips/lvl, +mult/lvl, moon, reference
  // The game picks the operators that score best, so mixing types is easy; one type all the way
  // along the line is the hard, valuable choice.
  ['simple', 'Simple', 'Plus and minus only, both used (no × or ÷).', 10, 1, 10, 1, 'Phobos', 'none (new)'],
  ['mixed', 'Mixed', 'Two or more operator types in the line.', 5, 1, 10, 1, 'Titan', 'none (new)'],
  ['sum', 'All Plus', '3+ cells, every operator is plus (+).', 15, 2, 15, 1, 'Io', 'Flush / Jupiter (operator uniformity)'],
  ['product', 'All Times', '3+ cells, every operator is times (×).', 30, 3, 20, 2, 'Ganymede', 'none (new; extends Flush)'],
  ['difference', 'All Minus', '3+ cells, every operator is minus (−).', 35, 3, 20, 2, 'Europa', 'none (new; extends Flush)'],
  ['quotient', 'All Divide', '3+ cells, every operator is divide (÷).', 45, 4, 25, 3, 'Callisto', 'none (new; extends Flush)'],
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
