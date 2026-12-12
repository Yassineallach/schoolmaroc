// Image prompts for the illustrated art (docs/07-mechanics-and-assets.md). Only the items a
// player collects get illustrated art; the scenes are in catalog/art-scenes.mjs, and
// tools/build-asset-prompts.mjs writes the prompts. Everything else is drawn by the game.
// Prompts are written to be pasted into an image generator unchanged. Generators rarely give an
// exact pixel size or a clean transparent background, so every prompt asks for a fixed pixel
// grid on a flat magenta background, and tools/import-art.py turns the result into the game
// file: it removes the magenta, snaps the image to the grid and scales it up to the file size.
export const BACKGROUND = '#FF00FF';

// Per category: folder, pixel grid the art is drawn on, file size (grid scaled up by a whole
// number), and what the game draws around the picture (so the art leaves it out).
export const CATS = {
  relics: { folder: 'relics', grid: [32, 32], size: [128, 128], frame: 'Draw only the object: the game puts its own hexagon medallion around it, so no hexagon, no badge, no frame' },
  patterns: { folder: 'hands', grid: [32, 32], size: [128, 128], frame: 'A flat emblem with no frame' },
  forms: { folder: 'hands', grid: [32, 32], size: [128, 128], frame: 'A flat emblem with no frame' },
  celestials: { folder: 'upgrades', grid: [32, 32], size: [128, 128], frame: 'Only the round body of the world, no glow and no orbit ring around it' },
  theorems: { folder: 'theorems', grid: [32, 32], size: [128, 128], frame: 'The emblem sits on a small cream parchment scroll with rolled ends, scroll fills the grid' },
  tools: { folder: 'tools', grid: [32, 32], size: [128, 128], frame: 'The picture is printed on a small square cream tablet with rounded corners and a darker bottom edge' },
  anomalies: { folder: 'anomalies', grid: [32, 32], size: [128, 128], frame: 'The picture is etched inside a purple crystal shard standing upright' },
  bags: { folder: 'variants', grid: [32, 32], size: [128, 128], frame: 'Draw only the object, no frame' },
  bosses: { folder: 'bosses', grid: [32, 32], size: [128, 128], frame: 'Draw only the face, round in outline: the game puts its own coin rim around it, so no coin and no rim' },
  lemmas: { folder: 'lemmas', grid: [24, 24], size: [96, 96], frame: 'The picture is on a small cream tag with a punched hole at the top' },
  rigor: { folder: 'rigor', grid: [24, 24], size: [96, 96], frame: 'A round wax seal stamp in red #F0544A with the picture pressed into it' },
  tile_mods: { folder: 'cells', grid: [12, 12], size: [48, 48], frame: 'A tiny badge symbol, as simple as possible, readable when very small' },
  packs: { folder: 'packs', grid: [32, 40], size: [128, 160], frame: 'A sealed paper booster packet seen from the front, crimped top and bottom edges, its theme printed on the wrapper' },
  challenges: { folder: 'trials', grid: [32, 32], size: [128, 128], frame: 'The picture is on a slate #33444B shield-shaped badge' },
  achievements: { folder: 'achievements', grid: [32, 32], size: [128, 128], frame: 'The picture is on a gold #F2B544 round medal hanging from a short blue ribbon' },
  systems: { folder: 'ui', grid: [32, 32], size: [128, 128], frame: 'An interface element' },
};

// Illustrated categories: the items a player collects get a scene each (catalog/art-scenes.mjs),
// on a finer grid; the game draws the frame (hexagon, coin, card) around it. Everything else
// is drawn by the game's code and needs no art.
export const ILLUSTRATED = {
  relics: { grid: [64, 64], size: [128, 128], frame: 'No frame and no border: the game draws its hexagon frame around the picture, so keep the scene inside a rough circle in the middle' },
  celestials: { grid: [64, 64], size: [128, 128], frame: 'Only the round world itself, filling a circle, no frame, no glow around it' },
  theorems: { grid: [64, 64], size: [128, 128], frame: 'No frame and no border: the game shows it on its own scroll' },
  tools: { grid: [64, 64], size: [128, 128], frame: 'No frame and no border: the game draws the card around it' },
  anomalies: { grid: [64, 64], size: [128, 128], frame: 'No frame and no border: the game draws the card around it' },
  bags: { grid: [64, 64], size: [128, 128], frame: 'No frame and no border' },
  bosses: { grid: [64, 64], size: [128, 128], frame: 'A round face filling a circle; no coin rim and no border, the game draws the coin around it' },
  lemmas: { grid: [32, 32], size: [96, 96], frame: 'No frame and no border: the game draws the tag around it' },
  packs: { grid: [64, 80], size: [128, 160], frame: 'The whole sealed packet seen from the front, crimped top and bottom edges, no extra frame' },
};

export function illustratedPrompt(scene, grid, frame) {
  return `Detailed pixel art illustration on a ${grid[0]}×${grid[1]} pixel grid, shown enlarged so every pixel is a sharp square block of the same size; ` +
    `no detail smaller than one grid pixel, no anti-aliasing, no blur. A collectible card game item illustration with character and humour. ` +
    `Scene: ${scene}. ${frame}. ` +
    `Style: rich shading with three or four tones per colour and ordered dithering, a dark ink #343A46 outline around the main shapes, warm light from the top left, ` +
    `a cohesive retro palette of about 24 colours built around blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4 and ink #343A46; never use magenta or hot pink. ` +
    `Background: one flat solid magenta ${BACKGROUND} everywhere outside the illustration, edge to edge; no gradient, no glow, no vignette, no drop shadow, no border, no scenery behind it. ` +
    `The subject fills about 85% of the grid. No text, no letters, no signature, no watermark; digits or maths signs only where the scene names them.`;
}
