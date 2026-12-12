// Writes docs/07-mechanics-and-assets.md (every mechanic, what it does, and an image prompt for
// its asset) and docs/05-asset-list.csv (the same as a table) from the game's own data
// (godot/data/catalog.json, so effects are the current ones) and catalog/art-prompts.mjs.
// Run after tools/build-catalog.mjs: node tools/build-asset-prompts.mjs
import { readFileSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';
import * as items from '../catalog/items.mjs';
import { CATS, MOTIFS, prompt as makePrompt } from '../catalog/art-prompts.mjs';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const cat = JSON.parse(readFileSync(join(root, 'godot/data/catalog.json'), 'utf8'));
const RARITY = { common: 'blue #2F8FE8', uncommon: 'green #3DBB87', rare: 'red #F0544A', legendary: 'purple #8B64D6' };
const px = a => `${a[0]}x${a[1]}`;

// Core systems as a player meets them (catalog/items.mjs keeps the design notes), with the
// size of the interface asset each one needs.
const SYSTEM = {
  s_loop: { effect: 'A run is 8 Antes. Each Ante has three Challenges (Minor, Major, Boss): write digits into the grid, submit lines to score, then cash out, visit the shop, and go on. Win by beating the Ante 8 Boss.' },
  s_score: { effect: 'Each submitted line scores Chips × Mult: its Pattern and Form give a base, every digit adds its value in Chips, special cells and pending digits add more, then every Relic acts in order from the top of the Relics column, then Boss and Rule Variant rules.', size: '256x96' },
  s_handeval: { effect: 'The game reads every full line for its digit Pattern (Run, Step, Primes …) and its operator Form (All Plus, Mixed …) and shows both as you type.', size: '256x64' },
  s_blinds: { effect: 'Minor and Major Challenges can be skipped for a Lemma; the Boss cannot. Each pays money when won. After Ante 8, Endless mode continues.' },
  s_scaling: { effect: 'Each Challenge has a score to reach, rising every Ante (300 at the first Challenge, 17,000 × 2 at the Ante 8 Boss); higher Rigor makes it rise faster.' },
  s_economy: { effect: 'Money comes from winning Challenges, unused Plays, interest ($1 per $5 held, up to $5) and items. It buys Relics, Upgrades, Tools, Packs and Theorems.', size: '64x64' },
  s_shop: { effect: 'After each Challenge: two items, two Packs and one Theorem per Ante. Reroll the items for money; the reroll price rises and resets each shop.', size: '320x128' },
  s_rng: { effect: 'Every run has a seed. The same seed gives the same grids, shops and Bosses, so runs can be shared and replayed.', size: '64x64' },
  s_rarity: { effect: 'Relics are Common, Uncommon, Rare or Legendary; the shop offers Common 70%, Uncommon 25%, Rare 5%. Legendary Relics come only from the Genius Anomaly.', size: '48x48 each' },
  s_sell: { effect: 'Relics and consumables sell for half their cost. Drag Relics up and down the column to change their order, which changes the score.', size: '96x48' },
  s_unlock: { effect: 'Some items are locked until you meet a goal (shown in the Collection). The Collection shows every item you have discovered.', size: '128x128' },
  s_stats: { effect: 'Your profile keeps statistics and a history of runs.', size: '64x64' },
  s_save: { effect: 'The run saves after every action; close the game and continue later from the same moment.', size: '64x64' },
  s_endless: { effect: 'After beating Ante 8 you can keep playing; requirements grow much faster.', size: '64x64' },
  s_grid: { effect: 'Each Ante has one Kakuro-style grid, revealed area by area out of fog (8 open lines per Challenge, more grow when you need them). Lines cross, so a digit you lock in becomes part of the crossing line.', size: '96x96 each (9-slice tiles)' },
  s_ops: { effect: 'You only write digits; the game finds the operators (+ − × ÷, with × and ÷ first, exact division) that reach the target, choosing the best-scoring way.', size: '64x64 each' },
  s_suits: { effect: 'Digits have no suits; operators play that role.' },
  s_faces: { effect: 'Prime digits (2, 3, 5, 7) are a group that many items care about.', size: '32x32' },
  s_hidden_cards: { effect: 'Some Bosses and Trials hide targets until you write into or fill a line.', size: '96x96' },
  s_art: { effect: 'All of OPERAND\'s art and sound is its own.' },
  s_platform: { effect: 'Achievements are kept on the device.' },
};

// What each kind of mechanic is, in play.
const SECTIONS = [
  ['systems', 'Core systems', 'How a run works. Most have an on-screen element; the prompt is for that element.', items.systems.map(s => ({ ...s, ...SYSTEM[s.id] }))],
  ['relics', 'Relics', 'Passive items held in the Relics column (5 slots to start). They act on every line in order, top to bottom: adding Chips or Mult, multiplying Mult, paying money, or changing rules. Bought in the shop or from Relic Packs; sold for half their cost.', cat.modifiers],
  ['patterns', 'Patterns (what the digits are like)', 'Each scored line is read for a digit Pattern. Rarer Patterns score more and can be levelled up by Planets.', cat.patterns.map(p => ({ ...p, effect: `${p.rule} Base ${p.chips} Chips × ${p.mult} Mult.` }))],
  ['forms', 'Forms (which operators the line uses)', 'Each scored line also has an operator Form. Pure Forms (one operator type) are rarer and add more. Levelled up by Moons.', cat.forms.map(f => ({ ...f, effect: `${f.rule} Adds ${f.chips} Chips and ${f.mult} Mult.` }))],
  ['celestials', 'Upgrades: Planets and Moons', 'Consumables that level up one Pattern (Planets) or one Form (Moons) for the rest of the run.', cat.celestials],
  ['theorems', 'Theorems', 'Permanent run upgrades: one is offered per Ante in the shop ($10).', cat.theorems],
  ['tools', 'Tools', 'Consumables held in the Upgrades & Tools slots (2). Most act on grid cells or lines during a Challenge.', cat.tools],
  ['anomalies', 'Anomalies', 'Rare, powerful consumables with a cost or a twist, from Anomaly Packs.', cat.anomalies],
  ['bags', 'Rule Variants', 'Chosen when a run starts: each changes the rules for the whole run.', cat.bags],
  ['bosses', 'Bosses', 'The third Challenge of every Ante has a Boss with a rule against you. Difficulty is the measured tier (docs/06-balance.md).', cat.bosses],
  ['lemmas', 'Lemmas', 'Rewards for skipping a Minor or Major Challenge; each acts once.', cat.lemmas],
  ['rigor', 'Rigor levels', 'Difficulty levels, chosen at run setup; each adds its rule to the ones below it.', cat.rigor],
  ['tile_mods', 'Special cells and stickers', 'Coatings, finishes and marks on grid cells (they act on the digit written there), and stickers on Relics.', cat.tile_mods],
  ['packs', 'Packs', 'Bought in the shop: open to choose items from a few random ones. Normal, Jumbo and Mega sizes.', cat.packs],
  ['challenges', 'Trials', 'Fixed-rule runs with their own starting items and restrictions.', cat.challenges],
  ['achievements', 'Achievements', 'Goals across runs, recorded on the profile.', cat.achievements],
];

const missing = [];
const rows = [];
let md = `# OPERAND: every mechanic, what it does, and an asset prompt\n\n` +
  `Generated by \`tools/build-asset-prompts.mjs\` from the game's data (\`godot/data/catalog.json\`, so the effects are the current ones) ` +
  `and the picture ideas in \`catalog/art-prompts.mjs\`. Do not edit by hand: change those and run it again. ` +
  `The same rows are in \`05-asset-list.csv\` for batch generation; file names and sizes follow \`05-assets.md\`.\n\n` +
  `## How to use the prompts\n\n` +
  `1. Paste a prompt into the image generator exactly as written. Each one is complete: subject, pixel grid, colours, what to leave out, and a flat magenta background.\n` +
  `2. Save the image under any name, then turn it into the game file:\n\n` +
  `   \`python3 tools/import-art.py <your image> <file path from the entry> <grid> <size>\`\n\n` +
  `   for example \`python3 tools/import-art.py chips.png art/ui/chips_panel.png 32x16 128x64\`. It removes the magenta background, snaps the picture to its pixel grid (so every pixel is crisp and the same size) and scales it up by a whole number to the file size. Each entry below lists its grid and size.\n` +
  `3. If the generator draws a glow, a border or text anyway, generate again: the import cannot remove those.\n\n` +
  `Generators do not follow a pixel grid exactly; the import fixes small drift, but a picture drawn at a very different scale comes out blocky. Generating at 1024×1024 (or the nearest the generator offers to the grid\'s shape) works best.\n\n## Contents\n\n`;
md += SECTIONS.map(([k, title, , list]) => `- [${title}](#${title.toLowerCase().replace(/[^a-z0-9 -]/g, '').replace(/ /g, '-')}) (${list.length})`).join('\n') + '\n\n';

for (const [k, title, what, list] of SECTIONS) {
  const c = CATS[k];
  md += `## ${title}\n\n${what}\n\n` + (k === 'systems' ? '' : `**Assets:** drawn on a ${px(c.grid)} pixel grid, saved as ${px(c.size)} PNG in \`art/${c.folder}/\`.\n\n`);
  for (const it of list) {
    const motif = MOTIFS[k]?.[it.id];
    if (!motif) { missing.push(`${k}:${it.id}`); continue; }
    const extra = [];
    if (it.rarity) extra.push(it.rarity[0].toUpperCase() + it.rarity.slice(1));
    if (it.cost) extra.push(`$${it.cost}`);
    if (k === 'bosses') extra.push(`difficulty ${it.difficulty}${it.showdown ? ', final Boss' : ''}`);
    md += `### ${it.name}${extra.length ? ` (${extra.join(', ')})` : ''}\n\n**What it does:** ${it.effect || '—'}\n\n`;
    if (typeof motif === 'string' && (motif.startsWith('no asset') || motif.startsWith('no single asset'))) {
      md += `**Asset:** ${motif}.\n\n`;
      rows.push([title, it.id, it.name, it.effect || '', '', '', '', '']);
      continue;
    }
    // One picture per item, or several pieces for an interface system.
    const pieces = typeof motif === 'string' ? [[it.id, c.grid, c.size, motif]] : motif;
    const accent = it.rarity ? `Accent colour: ${RARITY[it.rarity]}, its rarity colour` : '';
    for (const [file, grid, size, subject] of pieces) {
      const frame = k === 'systems' ? 'Draw only this one element, on its own' : c.frame;
      const pr = makePrompt(subject, grid, frame, accent);
      const path = `art/${c.folder}/${file}.png`;
      if (pieces.length > 1) md += `**Piece \`${file}\`**\n\n`;
      md += `**File:** \`${path}\` (grid ${px(grid)}, size ${px(size)}) · import: \`python3 tools/import-art.py <image> ${path} ${px(grid)} ${px(size)}\`\n\n**Prompt:**\n\n\`\`\`text\n${pr}\n\`\`\`\n\n`;
      rows.push([title, file, it.name, (it.effect || '').replace(/\n/g, ' '), path, px(grid), px(size), pr]);
    }
  }
}
if (missing.length) {
  console.error('No picture idea for:', missing.join(', '));
  process.exit(1);
}
writeFileSync(join(root, 'docs/07-mechanics-and-assets.md'), md);
const csv = s => `"${String(s).replace(/"/g, '""')}"`;
writeFileSync(join(root, 'docs/05-asset-list.csv'),
  'category,id,name,what it does,file to provide,pixel grid,file size (px),prompt\n' + rows.map(r => r.map(csv).join(',')).join('\n') + '\n');
// Just the prompts, one after another, for copying (docs/08-all-prompts.txt).
const withPrompt = rows.filter(r => r[7]);
let txt = `OPERAND: all ${withPrompt.length} image prompts. Paste each prompt as written. After generating, run the import line under it (replace image.png with your saved file).\n\n`;
let lastCat = '';
withPrompt.forEach((r, i) => {
  if (r[0] !== lastCat) { lastCat = r[0]; txt += `\n==================== ${r[0].toUpperCase()} ====================\n\n`; }
  txt += `#${i + 1}  ${r[2]}  (${r[1]})\nFile: ${r[4]}   grid ${r[5]}, size ${r[6]}\nImport: python3 tools/import-art.py image.png ${r[4]} ${r[5]} ${r[6]}\n\n${r[7]}\n\n`;
});
writeFileSync(join(root, 'docs/08-all-prompts.txt'), txt);
console.log(`${SECTIONS.reduce((a, s) => a + s[3].length, 0)} mechanics written; ${rows.filter(r => r[4]).length} asset prompts`);
