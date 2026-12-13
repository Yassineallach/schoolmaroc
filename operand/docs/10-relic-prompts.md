# Relic prompts: the puzzle's own characters (19 sheets of 9)

Relics are the game's collectible cards, and like jokers belong to playing cards, every Relic
belongs to the world of the puzzle: cell folk, clue elders, sign folk, the pencil and the
eraser, on the grid. Each scene shows the Relic's effect. Paste a sheet prompt into ChatGPT
unchanged, then cut the image with the command under it. The cut files go to
`godot/art/relic_scenes/` (the code-drawn Relics in `godot/art/relics/` stay as the fallback).

## Sheet 1 of 19: Unit Vector, Factor, Summand, Subtrahend, Divisor, Doublet, Runner, Stepper, Successor

```
Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

These are the collectible cards of a Kakuro number-puzzle game, and every character comes from the world of the puzzle itself, the way joker cards belong to playing cards:
- CELL FOLK: cream square puzzle cells come alive, with a dark outline, a face, stubby arms and legs, and their digit printed large on their belly (odd digits blue, even digits red).
- CLUE ELDERS: dark slate puzzle clue cells split by a diagonal line, a white target number in the top-right half, with a face; they are the wise elders, teachers and judges.
- SIGN FOLK: the + − × ÷ signs themselves come alive. The sign's own thick shape IS the whole body, with a face in its centre and small arms and legs at its ends; never devils or imps, no horns, no tails, and no clothes that hide the shape. They are red when the item gives Mult and blue when it gives Chips.
- The PENCIL that writes digits and the pink ERASER that rubs them out are characters too; the puzzle GRID is the ground they live on.
No animals, no humans and no objects from outside the puzzle unless a description names them. Each scene is full of personality and humour (expressive faces, clear poses) and shows what the item does. Keep each scene compact enough to fit inside a circle, because the game frames it in its own hexagon medallion.

Style, identical for all 9: rich, detailed retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, slate #33444B, ink #343A46 and their lighter/darker shades. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Game shorthand: red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, pointy at top and bottom, never a cube. A "Play token" is a red round token. A "Tool card" is a small cream card printed with a wrench. A "Boss seal" is a round red wax seal. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. A small cell-folk with a blue 1 on its belly flexing proudly, a red +4 floating above its head.
2. A burly × sign-folk blacksmith hammering two cell-folk together on an anvil, red sparks flying.
3. A cheerful + sign-folk bricklayer building a wall of red plus-shaped bricks, mortar on its cheek.
4. A sneaky red − sign-folk with a robber's eye mask tiptoeing away, carrying a second heavy red minus bar over its shoulder like loot.
5. A calm ÷ sign-folk samurai slicing a cell-folk's shadow neatly in two, its two dots flying like shuriken.
6. Twin cell-folk with red 2 and red 4 on their bellies, arm in arm, a red plus above them.
7. Three cell-folk 3, 4 and 5 running a relay in a row, passing a baton, a red plus trailing behind.
8. Cell-folk 1, 3 and 5 climbing evenly spaced steps of grid, each one step higher, a red plus on top.
9. A cell-folk 4 proudly leading the way, a cell-folk 5 walking right behind it holding its hand, a red arrow from 4 to 5.
```

Cut it:

```
python3 tools/slice-sheet.py relics_01.png godot/art/relic_scenes 3x3 64x64 128x128 unit factor summand subtrahend divisor doublet triplet double_doublet successor
```

## Sheet 2 of 19: Monotone, Mirror, Sprinter, Strider, Induction, Homogeneous, Half-Line, Negative Balance, Reserve

```
Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

These are the collectible cards of a Kakuro number-puzzle game, and every character comes from the world of the puzzle itself, the way joker cards belong to playing cards:
- CELL FOLK: cream square puzzle cells come alive, with a dark outline, a face, stubby arms and legs, and their digit printed large on their belly (odd digits blue, even digits red).
- CLUE ELDERS: dark slate puzzle clue cells split by a diagonal line, a white target number in the top-right half, with a face; they are the wise elders, teachers and judges.
- SIGN FOLK: the + − × ÷ signs themselves come alive. The sign's own thick shape IS the whole body, with a face in its centre and small arms and legs at its ends; never devils or imps, no horns, no tails, and no clothes that hide the shape. They are red when the item gives Mult and blue when it gives Chips.
- The PENCIL that writes digits and the pink ERASER that rubs them out are characters too; the puzzle GRID is the ground they live on.
No animals, no humans and no objects from outside the puzzle unless a description names them. Each scene is full of personality and humour (expressive faces, clear poses) and shows what the item does. Keep each scene compact enough to fit inside a circle, because the game frames it in its own hexagon medallion.

Style, identical for all 9: rich, detailed retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, slate #33444B, ink #343A46 and their lighter/darker shades. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Game shorthand: red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, pointy at top and bottom, never a cube. A "Play token" is a red round token. A "Tool card" is a small cream card printed with a wrench. A "Boss seal" is a round red wax seal. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. Three identical + sign-folk marching in step, matching red hats, a red plus banner above them.
2. A cell-folk with a red 8 admiring itself in a blue-framed hand mirror, its reflection identical, a blue chip glinting.
3. Cell-folk 3, 4 and 5 sprinting in a row past a finish line, a blue stopwatch above them.
4. Cell-folk 1, 3 and 5 hopping along a blue line in equal strides, blue chips bouncing behind them.
5. A row of blue cell-folk 1, 2 and 3 falling over one after another like dominoes, the first one pushed by a pencil.
6. Three identical × sign-folk stacked on each other's shoulders in a tower, blue chips at their feet.
7. A row of exactly three cell-folk holding hands, the row cut short by a pencil line behind them, a red plus above.
8. A sad cell-folk turning out its empty pockets, a moth flying out, a red minus tag on its head.
9. A clue elder guarding two spare pink erasers in a little treasure chest, a stack of blue chips beside it.
```

Cut it:

```
python3 tools/slice-sheet.py relics_02.png godot/art/relic_scenes 3x3 64x64 128x128 monotone mirror trident bipartite induction homogeneous half_line negative_balance reserve
```

## Sheet 3 of 19: Limit, Octave, Random Variable, Minimum, Entropy, Prime Chip, Set Theory, Patience, Half-Life

```
Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

These are the collectible cards of a Kakuro number-puzzle game, and every character comes from the world of the puzzle itself, the way joker cards belong to playing cards:
- CELL FOLK: cream square puzzle cells come alive, with a dark outline, a face, stubby arms and legs, and their digit printed large on their belly (odd digits blue, even digits red).
- CLUE ELDERS: dark slate puzzle clue cells split by a diagonal line, a white target number in the top-right half, with a face; they are the wise elders, teachers and judges.
- SIGN FOLK: the + − × ÷ signs themselves come alive. The sign's own thick shape IS the whole body, with a face in its centre and small arms and legs at its ends; never devils or imps, no horns, no tails, and no clothes that hide the shape. They are red when the item gives Mult and blue when it gives Chips.
- The PENCIL that writes digits and the pink ERASER that rubs them out are characters too; the puzzle GRID is the ground they live on.
No animals, no humans and no objects from outside the puzzle unless a description names them. Each scene is full of personality and humour (expressive faces, clear poses) and shows what the item does. Keep each scene compact enough to fit inside a circle, because the game frames it in its own hexagon medallion.

Style, identical for all 9: rich, detailed retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, slate #33444B, ink #343A46 and their lighter/darker shades. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Game shorthand: red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, pointy at top and bottom, never a cube. A "Play token" is a red round token. A "Tool card" is a small cream card printed with a wrench. A "Boss seal" is a round red wax seal. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. A pink eraser rubbed down to a tiny exhausted stub, lying beside a cell-folk with a red 0, a red plus above.
2. A cell-folk with a red 8 pulling a small Tool card with a wrench out of a top hat.
3. A cell-folk with a question mark on its belly rolling a big red die, a red plus above.
4. The smallest cell-folk, a blue 1, standing at the bottom of a valley of taller cell-folk, holding a red ×2 trophy.
5. A + sign-folk and a × sign-folk swapping places in a shuffle, a gold price coin with a red slash rolling away.
6. A cell-folk with a blue 7 balancing a big blue chip stamped with a gold 7 on its head.
7. A ring of red curly braces { } hugging three small flat badges, a cell-folk peeking in.
8. A calm clue elder meditating beside a full, untouched pink eraser and an hourglass, a gold coin on its lap.
9. A cell-folk holding a flask of glowing red liquid half gone, a red plus above it.
```

Cut it:

```
python3 tools/slice-sheet.py relics_03.png godot/art/relic_scenes 3x3 64x64 128x128 limit octave random_variable minimum entropy prime_chip set_theory patience half_life
```

## Sheet 4 of 19: Even Function, Odd Function, Identity, Dividend, Recurrence, Composite Streak, Accrual, Monotonic, Decay

```
Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

These are the collectible cards of a Kakuro number-puzzle game, and every character comes from the world of the puzzle itself, the way joker cards belong to playing cards:
- CELL FOLK: cream square puzzle cells come alive, with a dark outline, a face, stubby arms and legs, and their digit printed large on their belly (odd digits blue, even digits red).
- CLUE ELDERS: dark slate puzzle clue cells split by a diagonal line, a white target number in the top-right half, with a face; they are the wise elders, teachers and judges.
- SIGN FOLK: the + − × ÷ signs themselves come alive. The sign's own thick shape IS the whole body, with a face in its centre and small arms and legs at its ends; never devils or imps, no horns, no tails, and no clothes that hide the shape. They are red when the item gives Mult and blue when it gives Chips.
- The PENCIL that writes digits and the pink ERASER that rubs them out are characters too; the puzzle GRID is the ground they live on.
No animals, no humans and no objects from outside the puzzle unless a description names them. Each scene is full of personality and humour (expressive faces, clear poses) and shows what the item does. Keep each scene compact enough to fit inside a circle, because the game frames it in its own hexagon medallion.

Style, identical for all 9: rich, detailed retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, slate #33444B, ink #343A46 and their lighter/darker shades. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Game shorthand: red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, pointy at top and bottom, never a cube. A "Play token" is a red round token. A "Tool card" is a small cream card printed with a wrench. A "Boss seal" is a round red wax seal. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. Cell-folk 2 and 4 standing mirror-symmetric on either side of a red U-shaped curve, a red plus.
2. Cell-folk 3 and 5 at the two ends of a blue S-shaped curve, turned opposite ways, blue chips.
3. A cell-folk with a blue 1 on a museum pedestal in a spotlight, a blue chip and a red plus on cushions beside it.
4. A cell-folk with a red 2 dropping a gold coin into a piggy bank with a grin.
5. A cell-folk running inside a wheel made of a red loop arrow, tally marks on the wheel.
6. Grey cell-folk 4, 6 and 9 linked arm in arm in a line, a red flame streak burning above them.
7. A flat badge on a pedestal with coin stacks growing taller beside it, a green arrow climbing.
8. Cell-folk climbing a staircase of blue bars that only goes up, waving from the top.
9. A blue candle-shaped clue elder melting a little, its target number dripping smaller, blue chips in the puddle.
```

Cut it:

```
python3 tools/slice-sheet.py relics_04.png godot/art/relic_scenes 3x3 64x64 128x128 even_function odd_function identity dividend recurrence composite_streak accrual monotonic decay
```

## Sheet 5 of 19: Adjacency, Remainder, Sieve, Gradient, Base Case, Assignment, Isotope, Abstention, Perfect Square

```
Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

These are the collectible cards of a Kakuro number-puzzle game, and every character comes from the world of the puzzle itself, the way joker cards belong to playing cards:
- CELL FOLK: cream square puzzle cells come alive, with a dark outline, a face, stubby arms and legs, and their digit printed large on their belly (odd digits blue, even digits red).
- CLUE ELDERS: dark slate puzzle clue cells split by a diagonal line, a white target number in the top-right half, with a face; they are the wise elders, teachers and judges.
- SIGN FOLK: the + − × ÷ signs themselves come alive. The sign's own thick shape IS the whole body, with a face in its centre and small arms and legs at its ends; never devils or imps, no horns, no tails, and no clothes that hide the shape. They are red when the item gives Mult and blue when it gives Chips.
- The PENCIL that writes digits and the pink ERASER that rubs them out are characters too; the puzzle GRID is the ground they live on.
No animals, no humans and no objects from outside the puzzle unless a description names them. Each scene is full of personality and humour (expressive faces, clear poses) and shows what the item does. Keep each scene compact enough to fit inside a circle, because the game frames it in its own hexagon medallion.

Style, identical for all 9: rich, detailed retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, slate #33444B, ink #343A46 and their lighter/darker shades. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Game shorthand: red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, pointy at top and bottom, never a cube. A "Play token" is a red round token. A "Tool card" is a small cream card printed with a wrench. A "Boss seal" is a round red wax seal. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. A cell-folk with a blue 5 in the middle holding hands with four neighbouring cell-folk above, below and to each side, all glowing gold.
2. A patch of grid where a few cells are empty and glowing blue, one lonely cell-folk counting them.
3. A clue elder shaking a sieve of cell-folk, the primes 2, 3 and 7 caught in the mesh, a gold coin dropping through.
4. A cell-folk climbing a red slope that gets brighter toward the top, an arrow pointing up it.
5. A strong little cell-folk with a blue 1 holding up a tower of cells from the bottom, a Tool card with a wrench at its feet.
6. A clue elder teacher handing a cell-folk a clipboard with one ticked box, a gold coin clipped to it.
7. A tiny glowing cell-folk with three electron orbits whizzing around it, smug, a red ×3 above.
8. A cell-folk politely refusing a sealed booster packet with a raised palm, a red plus above its head.
9. Four cell-folk 1, 4, 9 and 6 posing as a perfect 2×2 square for a group photo, framed in blue.
```

Cut it:

```
python3 tools/slice-sheet.py relics_05.png godot/art/relic_scenes 3x3 64x64 128x128 adjacency remainder sieve gradient base_case assignment isotope abstention perfect_square
```

## Sheet 6 of 19: Population, First Prime, Pending Primes, Rebate, Conjecture, Practitioner, Capacity, Scratchpad, Annuity

```
Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

These are the collectible cards of a Kakuro number-puzzle game, and every character comes from the world of the puzzle itself, the way joker cards belong to playing cards:
- CELL FOLK: cream square puzzle cells come alive, with a dark outline, a face, stubby arms and legs, and their digit printed large on their belly (odd digits blue, even digits red).
- CLUE ELDERS: dark slate puzzle clue cells split by a diagonal line, a white target number in the top-right half, with a face; they are the wise elders, teachers and judges.
- SIGN FOLK: the + − × ÷ signs themselves come alive. The sign's own thick shape IS the whole body, with a face in its centre and small arms and legs at its ends; never devils or imps, no horns, no tails, and no clothes that hide the shape. They are red when the item gives Mult and blue when it gives Chips.
- The PENCIL that writes digits and the pink ERASER that rubs them out are characters too; the puzzle GRID is the ground they live on.
No animals, no humans and no objects from outside the puzzle unless a description names them. Each scene is full of personality and humour (expressive faces, clear poses) and shows what the item does. Keep each scene compact enough to fit inside a circle, because the game frames it in its own hexagon medallion.

Style, identical for all 9: rich, detailed retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, slate #33444B, ink #343A46 and their lighter/darker shades. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Game shorthand: red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, pointy at top and bottom, never a cube. A "Play token" is a red round token. A "Tool card" is a small cream card printed with a wrench. A "Boss seal" is a round red wax seal. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. A flat badge parent leading two little badge children by the hand, a green plus above.
2. A cell-folk with a red 2 on the winner's podium wearing a gold crown, a red ×2 above.
3. A pencil-drawn cell-folk 5 and 7 hiding behind a pencil, a gold coin glinting between them.
4. A pink eraser rubbing a cell-folk's blue 7 off, the cell-folk handing back a gold coin with a wink.
5. A thinking cell-folk beside an opened booster packet, a question mark and a wrench rising in its thought bubble.
6. A busy cell-folk mechanic surrounded by used wrenches and pencils, wiping sweat, a red plus on its cap.
7. A clue elder unpacking a box of special cells, gold, cyan and steel grey, plus one extra empty slot, a green plus.
8. A pencil scribbling working on a spiral notepad, a spare pink eraser beside it, a gold coin on the page corner.
9. A clue elder postman delivering a calendar page with a gold coin pinned to it.
```

Cut it:

```
python3 tools/slice-sheet.py relics_06.png godot/art/relic_scenes 3x3 64x64 128x128 population first_prime held_primes rebate conjecture practitioner capacity scratchpad annuity
```

## Sheet 7 of 19: Depreciation, Squares, Prime Mult, Gilt Edge, Valuation, Leading Digit, Eight Pending, Null Set, Tolerance

```
Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

These are the collectible cards of a Kakuro number-puzzle game, and every character comes from the world of the puzzle itself, the way joker cards belong to playing cards:
- CELL FOLK: cream square puzzle cells come alive, with a dark outline, a face, stubby arms and legs, and their digit printed large on their belly (odd digits blue, even digits red).
- CLUE ELDERS: dark slate puzzle clue cells split by a diagonal line, a white target number in the top-right half, with a face; they are the wise elders, teachers and judges.
- SIGN FOLK: the + − × ÷ signs themselves come alive. The sign's own thick shape IS the whole body, with a face in its centre and small arms and legs at its ends; never devils or imps, no horns, no tails, and no clothes that hide the shape. They are red when the item gives Mult and blue when it gives Chips.
- The PENCIL that writes digits and the pink ERASER that rubs them out are characters too; the puzzle GRID is the ground they live on.
No animals, no humans and no objects from outside the puzzle unless a description names them. Each scene is full of personality and humour (expressive faces, clear poses) and shows what the item does. Keep each scene compact enough to fit inside a circle, because the game frames it in its own hexagon medallion.

Style, identical for all 9: rich, detailed retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, slate #33444B, ink #343A46 and their lighter/darker shades. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Game shorthand: red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, pointy at top and bottom, never a cube. A "Play token" is a red round token. A "Tool card" is a small cream card printed with a wrench. A "Boss seal" is a round red wax seal. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. A cell-folk shopkeeper watching a red price tag slide down a falling red line.
2. A cell-folk 4 standing on a 2×2 of dots and a cell-folk 9 on a 3×3 of dots, blue chips and a red plus.
3. The four prime cell-folk 2, 3, 5 and 7 in a chorus line, a red glow under them.
4. A gold-coated cell-folk shining proudly, gold coins spilling around its feet.
5. A clue elder appraiser weighing a flat badge on a brass scale against gold coins, a red plus.
6. The first cell-folk of a row, a gold cell with a red 6, planting a flag, a red loop arrow circling it.
7. A pencil-drawn cell-folk with a red 8 waiting in line, a red glow beneath it.
8. An empty badge slot shaped like a flat hexagon with a red empty-set sign ∅ inside, a cell-folk peering in.
9. A row of + + × sign-folk, the odd × sign-folk let through by a relaxed clue elder with a green tick.
```

Cut it:

```
python3 tools/slice-sheet.py relics_07.png godot/art/relic_scenes 3x3 64x64 128x128 depreciation squares prime_mult gilt_edge valuation leading_digit eight_held null_set tolerance_mod
```

## Sheet 8 of 19: Echo, Absorption, Zero Generator, Modulo Six, Final Term, Fibonacci, Alloy, Small Numbers, Pseudoprime

```
Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

These are the collectible cards of a Kakuro number-puzzle game, and every character comes from the world of the puzzle itself, the way joker cards belong to playing cards:
- CELL FOLK: cream square puzzle cells come alive, with a dark outline, a face, stubby arms and legs, and their digit printed large on their belly (odd digits blue, even digits red).
- CLUE ELDERS: dark slate puzzle clue cells split by a diagonal line, a white target number in the top-right half, with a face; they are the wise elders, teachers and judges.
- SIGN FOLK: the + − × ÷ signs themselves come alive. The sign's own thick shape IS the whole body, with a face in its centre and small arms and legs at its ends; never devils or imps, no horns, no tails, and no clothes that hide the shape. They are red when the item gives Mult and blue when it gives Chips.
- The PENCIL that writes digits and the pink ERASER that rubs them out are characters too; the puzzle GRID is the ground they live on.
No animals, no humans and no objects from outside the puzzle unless a description names them. Each scene is full of personality and humour (expressive faces, clear poses) and shows what the item does. Keep each scene compact enough to fit inside a circle, because the game frames it in its own hexagon medallion.

Style, identical for all 9: rich, detailed retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, slate #33444B, ink #343A46 and their lighter/darker shades. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Game shorthand: red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, pointy at top and bottom, never a cube. A "Play token" is a red round token. A "Tool card" is a small cream card printed with a wrench. A "Boss seal" is a round red wax seal. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. A cell-folk with a red 6 shouting, two fading copies of itself echoing behind it.
2. A purple vortex swallowing a small badge to its right, a red plus glowing in the swirl.
3. A gear machine stamping out grey cell-folk with white 0s onto a conveyor, a red plus on its side.
4. Six cell-folk in a ring, the sixth one glowing red and ringing a bell, a red ×4 above.
5. The last cell-folk in a row breaking a finish tape under a chequered flag, a red loop arrow around it.
6. Cell-folk 1, 1, 2, 3, 5 and 8 standing on squares of growing size, a red spiral curling through them.
7. A steel-grey iron cell-folk flexing, two more iron cells stacked behind it, a red ×.
8. Four little cell-folk 1, 2, 3 and 4 holding hands, a red loop arrow arching over them.
9. A cell-folk with a blue 9 in a purple disguise mask sneaking into a line of prime cell-folk.
```

Cut it:

```
python3 tools/slice-sheet.py relics_08.png godot/art/relic_scenes 3x3 64x64 128x128 echo absorption zero_generator modulo_six final_term fibonacci alloy small_numbers pseudoprime
```

## Sheet 9 of 19: Orbit, Trade-off, Chalkboard, Perfect Number, Astrolabe, Increment, Recurrence Relation, Divergence, Spectrum Reading

```
Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

These are the collectible cards of a Kakuro number-puzzle game, and every character comes from the world of the puzzle itself, the way joker cards belong to playing cards:
- CELL FOLK: cream square puzzle cells come alive, with a dark outline, a face, stubby arms and legs, and their digit printed large on their belly (odd digits blue, even digits red).
- CLUE ELDERS: dark slate puzzle clue cells split by a diagonal line, a white target number in the top-right half, with a face; they are the wise elders, teachers and judges.
- SIGN FOLK: the + − × ÷ signs themselves come alive. The sign's own thick shape IS the whole body, with a face in its centre and small arms and legs at its ends; never devils or imps, no horns, no tails, and no clothes that hide the shape. They are red when the item gives Mult and blue when it gives Chips.
- The PENCIL that writes digits and the pink ERASER that rubs them out are characters too; the puzzle GRID is the ground they live on.
No animals, no humans and no objects from outside the puzzle unless a description names them. Each scene is full of personality and humour (expressive faces, clear poses) and shows what the item does. Keep each scene compact enough to fit inside a circle, because the game frames it in its own hexagon medallion.

Style, identical for all 9: rich, detailed retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, slate #33444B, ink #343A46 and their lighter/darker shades. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Game shorthand: red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, pointy at top and bottom, never a cube. A "Play token" is a red round token. A "Tool card" is a small cream card printed with a wrench. A "Boss seal" is a round red wax seal. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. A cell-folk riding a ringed planet like a horse, a green level-up arrow rising.
2. A cell-folk on a balance scale trading one pink eraser for three red Play tokens, the token side heavy.
3. A clue elder teacher at a green chalkboard covered in even digits 2 4 6 8, a red ×3 chalked in the corner.
4. A cell-folk with a red 6 on a velvet cushion wearing a crown, a violet four-point star above it.
5. A clue elder navigator sighting a small ringed planet through a brass astrolabe, a red ×.
6. A cell-folk turning the handle of a blue tally counter that shows 007, blue chips popping out.
7. Two red loop arrows chasing each other around a cell-folk, a red ×2 above.
8. Three sign folk running apart in three directions, a cracked badge left behind, a red ×.
9. A prism splitting a beam into a rainbow over a row of + + + sign-folk, the colours meeting in a violet star.
```

Cut it:

```
python3 tools/slice-sheet.py relics_09.png godot/art/relic_scenes 3x3 64x64 128x128 orbit trade_off chalkboard perfect_number astrolabe increment recurrence_relation divergence spectrum_reading
```

## Sheet 10 of 19: Step Skip, Replication, Nines, Escape Velocity, Gilding, Counterexample, Appreciation, Shrinking Bound, Deficit

```
Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

These are the collectible cards of a Kakuro number-puzzle game, and every character comes from the world of the puzzle itself, the way joker cards belong to playing cards:
- CELL FOLK: cream square puzzle cells come alive, with a dark outline, a face, stubby arms and legs, and their digit printed large on their belly (odd digits blue, even digits red).
- CLUE ELDERS: dark slate puzzle clue cells split by a diagonal line, a white target number in the top-right half, with a face; they are the wise elders, teachers and judges.
- SIGN FOLK: the + − × ÷ signs themselves come alive. The sign's own thick shape IS the whole body, with a face in its centre and small arms and legs at its ends; never devils or imps, no horns, no tails, and no clothes that hide the shape. They are red when the item gives Mult and blue when it gives Chips.
- The PENCIL that writes digits and the pink ERASER that rubs them out are characters too; the puzzle GRID is the ground they live on.
No animals, no humans and no objects from outside the puzzle unless a description names them. Each scene is full of personality and humour (expressive faces, clear poses) and shows what the item does. Keep each scene compact enough to fit inside a circle, because the game frames it in its own hexagon medallion.

Style, identical for all 9: rich, detailed retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, slate #33444B, ink #343A46 and their lighter/darker shades. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Game shorthand: red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, pointy at top and bottom, never a cube. A "Play token" is a red round token. A "Tool card" is a small cream card printed with a wrench. A "Boss seal" is a round red wax seal. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. Cell-folk 2 and 4 hopping over a gap where the 3 should be, a red arc over the gap.
2. A cyan crystal cell-folk splitting into two identical copies, a red ×.
3. A cell-folk with a blue 9 locked behind a padlock in the grid, a gold coin beside it.
4. A cell-folk riding a small rocket off the grid, gold coins trailing behind.
5. A pencil painting gold over a cell-folk with a blue 7, half of it already gold.
6. One small cell-folk with a blue 1 cracking a big round red Boss seal with a tap.
7. Price tags climbing a green up-arrow like a ladder, a cell-folk cheering.
8. Five pink erasers lined up like nesting dolls, each smaller than the last.
9. A cell-folk with a blue 7 behind a red no-entry sign, a red plus glowing beside it.
```

Cut it:

```
python3 tools/slice-sheet.py relics_10.png godot/art/relic_scenes 3x3 64x64 128x128 step_skip replication nines escape_velocity gilding counterexample appreciation shrinking_bound deficit
```

## Sheet 11 of 19: Exponential Growth, Zero Sum, Law of Large Numbers, Capital Rules, Doubling, Exchange, Iteration, Second Step, Diminishing Returns

```
Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

These are the collectible cards of a Kakuro number-puzzle game, and every character comes from the world of the puzzle itself, the way joker cards belong to playing cards:
- CELL FOLK: cream square puzzle cells come alive, with a dark outline, a face, stubby arms and legs, and their digit printed large on their belly (odd digits blue, even digits red).
- CLUE ELDERS: dark slate puzzle clue cells split by a diagonal line, a white target number in the top-right half, with a face; they are the wise elders, teachers and judges.
- SIGN FOLK: the + − × ÷ signs themselves come alive. The sign's own thick shape IS the whole body, with a face in its centre and small arms and legs at its ends; never devils or imps, no horns, no tails, and no clothes that hide the shape. They are red when the item gives Mult and blue when it gives Chips.
- The PENCIL that writes digits and the pink ERASER that rubs them out are characters too; the puzzle GRID is the ground they live on.
No animals, no humans and no objects from outside the puzzle unless a description names them. Each scene is full of personality and humour (expressive faces, clear poses) and shows what the item does. Keep each scene compact enough to fit inside a circle, because the game frames it in its own hexagon medallion.

Style, identical for all 9: rich, detailed retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, slate #33444B, ink #343A46 and their lighter/darker shades. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Game shorthand: red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, pointy at top and bottom, never a cube. A "Play token" is a red round token. A "Tool card" is a small cream card printed with a wrench. A "Boss seal" is a round red wax seal. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. A green curve shooting up out of a stack of gold coins, a cell-folk riding it.
2. Three grey cell-folk with white 0s on a balanced seesaw, blue chips glowing under them.
3. Green cell-folk piling up into a bell-shaped curve, a red × above.
4. A cell-folk banker in front of an open vault of gold coins, a stack of blue chips beside it.
5. A × sign-folk splitting one cream tag into two identical tags, a red ×2.
6. Two cell-folk 3 and 8 swapping places, a gold coin between them.
7. A cell-folk running inside a wheel of two curved reroll arrows, a red plus ticking up.
8. Cell-folk 1, 3 and 5 on stairs, the second step glowing red, a red plus.
9. A tired × sign-folk running out of steam, its red glow fading, a pink eraser beside it.
```

Cut it:

```
python3 tools/slice-sheet.py relics_11.png godot/art/relic_scenes 3x3 64x64 128x128 exponential_growth zero_sum law_large_numbers capital doubling exchange iteration second_pair diminishing_returns
```

## Sheet 12 of 19: Fizz, Residue Class, Approximation, Last Term, Prime Echo, Breadth, Proof Certificate, Smear, Retrospect

```
Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

These are the collectible cards of a Kakuro number-puzzle game, and every character comes from the world of the puzzle itself, the way joker cards belong to playing cards:
- CELL FOLK: cream square puzzle cells come alive, with a dark outline, a face, stubby arms and legs, and their digit printed large on their belly (odd digits blue, even digits red).
- CLUE ELDERS: dark slate puzzle clue cells split by a diagonal line, a white target number in the top-right half, with a face; they are the wise elders, teachers and judges.
- SIGN FOLK: the + − × ÷ signs themselves come alive. The sign's own thick shape IS the whole body, with a face in its centre and small arms and legs at its ends; never devils or imps, no horns, no tails, and no clothes that hide the shape. They are red when the item gives Mult and blue when it gives Chips.
- The PENCIL that writes digits and the pink ERASER that rubs them out are characters too; the puzzle GRID is the ground they live on.
No animals, no humans and no objects from outside the puzzle unless a description names them. Each scene is full of personality and humour (expressive faces, clear poses) and shows what the item does. Keep each scene compact enough to fit inside a circle, because the game frames it in its own hexagon medallion.

Style, identical for all 9: rich, detailed retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, slate #33444B, ink #343A46 and their lighter/darker shades. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Game shorthand: red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, pointy at top and bottom, never a cube. A "Play token" is a red round token. A "Tool card" is a small cream card printed with a wrench. A "Boss seal" is a round red wax seal. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. A soda bottle labelled 10 fizzing over, cell-folk bubbling up in the froth, a red loop arrow.
2. Cell-folk 3, 6 and 9 jumping into the same blue bin, blue chips popping out.
3. A cell-folk falling from a line, caught by a red-and-white life ring marked ≈.
4. The last cell-folk in a row holding a big red Play token marked ×3, three spent grey tokens behind it.
5. A cell-folk with a blue 7 shouting, two red echo rings rolling out.
6. A cell-folk holding a pink eraser in each hand, a red Play token at its feet crossed out.
7. A clue elder stamping a gold seal onto a cell-folk with a red 4.
8. A + sign-folk and a × sign-folk smudged together into one blurry sign, a pencil smudging them.
9. A clue elder looking back over its shoulder at a trail of cream tags it skipped, a red ×.
```

Cut it:

```
python3 tools/slice-sheet.py relics_12.png godot/art/relic_scenes 3x3 64x64 128x128 fizz residue_class approximation last_term prime_echo breadth proof_certificate smear retrospect
```

## Sheet 13 of 19: Rough Product, Plus Stone, Minus Arrow, Obelus, Shard Count, Duplicate, Polynomial, Draft Paper, Loaded Die

```
Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

These are the collectible cards of a Kakuro number-puzzle game, and every character comes from the world of the puzzle itself, the way joker cards belong to playing cards:
- CELL FOLK: cream square puzzle cells come alive, with a dark outline, a face, stubby arms and legs, and their digit printed large on their belly (odd digits blue, even digits red).
- CLUE ELDERS: dark slate puzzle clue cells split by a diagonal line, a white target number in the top-right half, with a face; they are the wise elders, teachers and judges.
- SIGN FOLK: the + − × ÷ signs themselves come alive. The sign's own thick shape IS the whole body, with a face in its centre and small arms and legs at its ends; never devils or imps, no horns, no tails, and no clothes that hide the shape. They are red when the item gives Mult and blue when it gives Chips.
- The PENCIL that writes digits and the pink ERASER that rubs them out are characters too; the puzzle GRID is the ground they live on.
No animals, no humans and no objects from outside the puzzle unless a description names them. Each scene is full of personality and humour (expressive faces, clear poses) and shows what the item does. Keep each scene compact enough to fit inside a circle, because the game frames it in its own hexagon medallion.

Style, identical for all 9: rich, detailed retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, slate #33444B, ink #343A46 and their lighter/darker shades. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Game shorthand: red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, pointy at top and bottom, never a cube. A "Play token" is a red round token. A "Tool card" is a small cream card printed with a wrench. A "Boss seal" is a round red wax seal. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. A rough stone × sign-folk with a gold coin falling out of a crack in it.
2. A + sign-folk carved from glowing ruby on a small altar, a red × hovering above.
3. A − sign-folk shot from a bow as a blue arrow, blue chips scattering where it lands.
4. An ancient stone ÷ sign-folk carved into a tablet, moss on its corners, inked red.
5. A cyan crystal cell-folk shattering into shards, counting them on its fingers, a red ×.
6. Two identical flat badges looking at each other in confusion.
7. A + sign-folk, a × sign-folk and a − sign-folk riding a roller coaster that dips and rises, a red ×3.
8. A pencil buried in squared draft paper, three pink erasers in a jar, a badge slot on the wall crossed off.
9. A cheeky green die with a lead weight inside, tilting itself, a red ×2.
```

Cut it:

```
python3 tools/slice-sheet.py relics_13.png godot/art/relic_scenes 3x3 64x64 128x128 rough_product plus_stone minus_arrow obelus shard_count duplicate_mod polynomial draft_paper loaded_die
```

## Sheet 14 of 19: Target Digit, Mixed Pair, Exploit, Survey, Toolsmith, Stargazer, Bootstrap, Absorb Coating, Replicator

```
Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

These are the collectible cards of a Kakuro number-puzzle game, and every character comes from the world of the puzzle itself, the way joker cards belong to playing cards:
- CELL FOLK: cream square puzzle cells come alive, with a dark outline, a face, stubby arms and legs, and their digit printed large on their belly (odd digits blue, even digits red).
- CLUE ELDERS: dark slate puzzle clue cells split by a diagonal line, a white target number in the top-right half, with a face; they are the wise elders, teachers and judges.
- SIGN FOLK: the + − × ÷ signs themselves come alive. The sign's own thick shape IS the whole body, with a face in its centre and small arms and legs at its ends; never devils or imps, no horns, no tails, and no clothes that hide the shape. They are red when the item gives Mult and blue when it gives Chips.
- The PENCIL that writes digits and the pink ERASER that rubs them out are characters too; the puzzle GRID is the ground they live on.
No animals, no humans and no objects from outside the puzzle unless a description names them. Each scene is full of personality and humour (expressive faces, clear poses) and shows what the item does. Keep each scene compact enough to fit inside a circle, because the game frames it in its own hexagon medallion.

Style, identical for all 9: rich, detailed retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, slate #33444B, ink #343A46 and their lighter/darker shades. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Game shorthand: red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, pointy at top and bottom, never a cube. A "Play token" is a red round token. A "Tool card" is a small cream card printed with a wrench. A "Boss seal" is a round red wax seal. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. A cell-folk with a question mark standing in the bullseye of a target, a red ×.
2. A ÷ sign-folk and a + sign-folk holding hands on a date, a red ×2 heart above them.
3. A − sign-folk prying open a round red Boss seal with a crowbar, a gold coin popping out.
4. A clue elder surveyor with a telescope charting three different planets, a gold coin for each.
5. A cell-folk smith hammering a fresh wrench on an anvil, sparks flying.
6. A cell-folk lying on the grid pointing at a ringed planet, a price coin with a red slash beside it.
7. A cell-folk pulling itself up by a strap, a gold coin marked 5 in its pocket, a red plus above.
8. A cell-folk shrugging off its gold coat, a red × glowing on its chest.
9. A cell-folk stepping out of a glowing copy of itself, each copy with a red loop mark in its corner.
```

Cut it:

```
python3 tools/slice-sheet.py relics_14.png godot/art/relic_scenes 3x3 64x64 128x128 target_digit mixed_pair exploit survey toolsmith stargazer bootstrap absorb_coating replicator
```

## Sheet 15 of 19: Poverty Line, Nine Pending, Variance, Collection, Ancient Operator, Liquidity, Composition (f∘g), Smallest Prime, Seventh Erasure

```
Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

These are the collectible cards of a Kakuro number-puzzle game, and every character comes from the world of the puzzle itself, the way joker cards belong to playing cards:
- CELL FOLK: cream square puzzle cells come alive, with a dark outline, a face, stubby arms and legs, and their digit printed large on their belly (odd digits blue, even digits red).
- CLUE ELDERS: dark slate puzzle clue cells split by a diagonal line, a white target number in the top-right half, with a face; they are the wise elders, teachers and judges.
- SIGN FOLK: the + − × ÷ signs themselves come alive. The sign's own thick shape IS the whole body, with a face in its centre and small arms and legs at its ends; never devils or imps, no horns, no tails, and no clothes that hide the shape. They are red when the item gives Mult and blue when it gives Chips.
- The PENCIL that writes digits and the pink ERASER that rubs them out are characters too; the puzzle GRID is the ground they live on.
No animals, no humans and no objects from outside the puzzle unless a description names them. Each scene is full of personality and humour (expressive faces, clear poses) and shows what the item does. Keep each scene compact enough to fit inside a circle, because the game frames it in its own hexagon medallion.

Style, identical for all 9: rich, detailed retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, slate #33444B, ink #343A46 and their lighter/darker shades. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Game shorthand: red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, pointy at top and bottom, never a cube. A "Play token" is a red round token. A "Tool card" is a small cream card printed with a wrench. A "Boss seal" is a round red wax seal. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. A ragged cell-folk with a single gold coin marked 4 building a wrench out of scraps.
2. A pencil-drawn cell-folk with a blue 9 on a throne holding a sceptre, a red ×.
3. Cell-folk surfing a wildly jagged blue wave, a red ×.
4. A display case of green flat badges with little labels, a clue elder admiring them, a red ×.
5. A stone dial carved with + − × ÷ turning, the + sign-folk glowing red at the top, a red ×.
6. A flat badge melting into a puddle of gold coins, a red ×.
7. Two flat badges linked by gears, the right one passing its glow to a pale copy on the left, a ∘ between them.
8. A tiny cell-folk with a red 2 standing proud on a tall stack of blue chips.
9. A pink eraser rubbing out a cell-folk's blue 7, crumbs flying, a red ×.
```

Cut it:

```
python3 tools/slice-sheet.py relics_15.png godot/art/relic_scenes 3x3 64x64 128x128 poverty_line nine_held variance collection ancient_operator liquidity composition smallest_prime seventh
```

## Sheet 16 of 19: Duality, Trinity, Tetrad, Order, Uniformity, Leverage, Invariant, Recursion, Qualification

```
Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

These are the collectible cards of a Kakuro number-puzzle game, and every character comes from the world of the puzzle itself, the way joker cards belong to playing cards:
- CELL FOLK: cream square puzzle cells come alive, with a dark outline, a face, stubby arms and legs, and their digit printed large on their belly (odd digits blue, even digits red).
- CLUE ELDERS: dark slate puzzle clue cells split by a diagonal line, a white target number in the top-right half, with a face; they are the wise elders, teachers and judges.
- SIGN FOLK: the + − × ÷ signs themselves come alive. The sign's own thick shape IS the whole body, with a face in its centre and small arms and legs at its ends; never devils or imps, no horns, no tails, and no clothes that hide the shape. They are red when the item gives Mult and blue when it gives Chips.
- The PENCIL that writes digits and the pink ERASER that rubs them out are characters too; the puzzle GRID is the ground they live on.
No animals, no humans and no objects from outside the puzzle unless a description names them. Each scene is full of personality and humour (expressive faces, clear poses) and shows what the item does. Keep each scene compact enough to fit inside a circle, because the game frames it in its own hexagon medallion.

Style, identical for all 9: rich, detailed retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, slate #33444B, ink #343A46 and their lighter/darker shades. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Game shorthand: red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, pointy at top and bottom, never a cube. A "Play token" is a red round token. A "Tool card" is a small cream card printed with a wrench. A "Boss seal" is a round red wax seal. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. A red even cell-folk and a blue odd cell-folk curled into a yin-yang, a red ×2.
2. Prime cell-folk 2, 3 and 5 posing in a triangle like heroes, capes flowing, a red ×3.
3. Cell-folk 1, 2, 4 and 8 standing in a row, each twice the size of the last, a red ×3.
4. Cell-folk 5, 6 and 7 lined up in order like soldiers on parade, a red ×3 banner.
5. Three identical − sign-folk marching in a row, a red ×2 banner.
6. A cell-folk using a long pencil as a lever to lift a tall stack of blue chips, two pink erasers as the weight.
7. A flat badge spinning like a top, a copy of it splitting off, two tally marks and a gold coin beside it.
8. A flat badge inside a badge inside a badge, an arrow pointing left.
9. A clue elder stamping approval on a grid patch with six special cells (gold, cyan, grey), a red ×3.
```

Cut it:

```
python3 tools/slice-sheet.py relics_16.png godot/art/relic_scenes 3x3 64x64 128x128 duality trinity tetrad order uniformity leverage invariant recursion qualification
```

## Sheet 17 of 19: Proof by Contradiction, Eratosthenes, Gauss, Euler, Hilbert, Cantor, The Calculator, The Multiplier, The Repeater

```
Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

These are the collectible cards of a Kakuro number-puzzle game, and every character comes from the world of the puzzle itself, the way joker cards belong to playing cards:
- CELL FOLK: cream square puzzle cells come alive, with a dark outline, a face, stubby arms and legs, and their digit printed large on their belly (odd digits blue, even digits red).
- CLUE ELDERS: dark slate puzzle clue cells split by a diagonal line, a white target number in the top-right half, with a face; they are the wise elders, teachers and judges.
- SIGN FOLK: the + − × ÷ signs themselves come alive. The sign's own thick shape IS the whole body, with a face in its centre and small arms and legs at its ends; never devils or imps, no horns, no tails, and no clothes that hide the shape. They are red when the item gives Mult and blue when it gives Chips.
- The PENCIL that writes digits and the pink ERASER that rubs them out are characters too; the puzzle GRID is the ground they live on.
No animals, no humans and no objects from outside the puzzle unless a description names them. Each scene is full of personality and humour (expressive faces, clear poses) and shows what the item does. Keep each scene compact enough to fit inside a circle, because the game frames it in its own hexagon medallion.

Style, identical for all 9: rich, detailed retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, slate #33444B, ink #343A46 and their lighter/darker shades. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Game shorthand: red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, pointy at top and bottom, never a cube. A "Play token" is a red round token. A "Tool card" is a small cream card printed with a wrench. A "Boss seal" is a round red wax seal. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. A clue elder's equals sign cracking under a lightning bolt, a pink eraser below and a green level-up arrow rising.
2. LEGENDARY: an ancient, robed clue elder with a gold-trimmed beard sifting the cell-folk 1 to 9 through a sieve, the primes glowing gold, an eraser on a 7, a radiant red ×.
3. LEGENDARY: a regal clue elder in an ornate gold frame holding cell-folk 8 and 9 under a golden bell curve, a radiant red ×2.
4. LEGENDARY: a grand clue elder scholar by candlelight at a slate counting 23 erasures, a pink eraser in hand, gold trim, a radiant red ×.
5. LEGENDARY: a grand clue elder in a gold-trimmed coat locking a grey Boss seal shut with a golden padlock and chains, an endless row of doors behind.
6. LEGENDARY: a grand clue elder at a blackboard drawing a diagonal line through a grid of digits, a Tool card and its inverted-colour mirror copy beside it, gold trim.
7. A pocket calculator with a smiling screen showing + + +, + sign-folk hopping out of it with blue chips.
8. A × sign-folk rubber stamp stamping × marks onto three cell-folk, a red ×.
9. Cell-folk 1, 2, 3 in a row and a second row 6, 7, 8 copying their pose exactly, a red plus.
```

Cut it:

```
python3 tools/slice-sheet.py relics_17.png godot/art/relic_scenes 3x3 64x64 128x128 contradiction eratosthenes gauss euler hilbert cantor calculator multiplier repeater
```

## Sheet 18 of 19: The Purist, The Mathematician, Prime Hunter, Cross Product, Exact Change, Large Target, Small Target, Ladder, Arithmetician

```
Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

These are the collectible cards of a Kakuro number-puzzle game, and every character comes from the world of the puzzle itself, the way joker cards belong to playing cards:
- CELL FOLK: cream square puzzle cells come alive, with a dark outline, a face, stubby arms and legs, and their digit printed large on their belly (odd digits blue, even digits red).
- CLUE ELDERS: dark slate puzzle clue cells split by a diagonal line, a white target number in the top-right half, with a face; they are the wise elders, teachers and judges.
- SIGN FOLK: the + − × ÷ signs themselves come alive. The sign's own thick shape IS the whole body, with a face in its centre and small arms and legs at its ends; never devils or imps, no horns, no tails, and no clothes that hide the shape. They are red when the item gives Mult and blue when it gives Chips.
- The PENCIL that writes digits and the pink ERASER that rubs them out are characters too; the puzzle GRID is the ground they live on.
No animals, no humans and no objects from outside the puzzle unless a description names them. Each scene is full of personality and humour (expressive faces, clear poses) and shows what the item does. Keep each scene compact enough to fit inside a circle, because the game frames it in its own hexagon medallion.

Style, identical for all 9: rich, detailed retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, slate #33444B, ink #343A46 and their lighter/darker shades. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Game shorthand: red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, pointy at top and bottom, never a cube. A "Play token" is a red round token. A "Tool card" is a small cream card printed with a wrench. A "Boss seal" is a round red wax seal. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. A clue elder with a white beard holding a single + sign-folk like a sacred relic, a red ×2.
2. A cell-folk professor with four operator pins + − × ÷ on its cap, a red plus.
3. A cell-folk detective with a magnifying glass inspecting a line of prime cell-folk 2, 3, 5, 7, a red ×.
4. Two lines of cell-folk crossing, the gold cell-folk at the junction flexing, a red ×2.
5. Two lines of cell-folk crossing, a gold coin sitting on the junction cell-folk's head.
6. A giant clue elder showing 45, a tall stack of blue chips beside it.
7. A tiny clue elder showing 7 standing next to a big red ×.
8. Cell-folk 1, 2 and 4 standing as the rungs of a ladder, rising in order, a red ×2.
9. Cell-folk 2, 5 and 8 leaping in equal hops, a red +3 over each hop.
```

Cut it:

```
python3 tools/slice-sheet.py relics_18.png godot/art/relic_scenes 3x3 64x64 128x128 purist mathematician prime_hunter cross_product exact_change large_target small_target palindromist arithmetician
```

## Sheet 19 of 19: Geometer, Parity Bit, Factorial, Completionist, Floor Function, Paradox

```
Create a square image: a pixel art sprite sheet with 6 separate character illustrations in a grid of 3 columns and 3 rows; the last 3 cells stay empty and transparent. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

These are the collectible cards of a Kakuro number-puzzle game, and every character comes from the world of the puzzle itself, the way joker cards belong to playing cards:
- CELL FOLK: cream square puzzle cells come alive, with a dark outline, a face, stubby arms and legs, and their digit printed large on their belly (odd digits blue, even digits red).
- CLUE ELDERS: dark slate puzzle clue cells split by a diagonal line, a white target number in the top-right half, with a face; they are the wise elders, teachers and judges.
- SIGN FOLK: the + − × ÷ signs themselves come alive. The sign's own thick shape IS the whole body, with a face in its centre and small arms and legs at its ends; never devils or imps, no horns, no tails, and no clothes that hide the shape. They are red when the item gives Mult and blue when it gives Chips.
- The PENCIL that writes digits and the pink ERASER that rubs them out are characters too; the puzzle GRID is the ground they live on.
No animals, no humans and no objects from outside the puzzle unless a description names them. Each scene is full of personality and humour (expressive faces, clear poses) and shows what the item does. Keep each scene compact enough to fit inside a circle, because the game frames it in its own hexagon medallion.

Style, identical for all 6: rich, detailed retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, slate #33444B, ink #343A46 and their lighter/darker shades. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Game shorthand: red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, pointy at top and bottom, never a cube. A "Play token" is a red round token. A "Tool card" is a small cream card printed with a wrench. A "Boss seal" is a round red wax seal. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 6 illustrations, in reading order (left to right, top row first):
1. Cell-folk 1, 3 and 9, each three times the size of the last, a drafting compass above, a red ×.
2. A cell-folk flipping a switch to the even side above cell-folk 2, 4, 6, a red plus.
3. A cell-folk with a blue 3 shouting a red exclamation mark, a clue elder with 6 bursting out, a red ×.
4. A clue elder admiring a grid patch filled to the very last cell, a green tick, a red ×.
5. A ÷ sign-folk falling down a step and landing between red floor brackets ⌊ ⌋.
6. A confused clue elder with an impossible triangle above its head, a big red ×3, a red Play token crossed out at its feet.
```

Cut it:

```
python3 tools/slice-sheet.py relics_19.png godot/art/relic_scenes 3x3 64x64 128x128 geometer parity_bit factorial completionist floor_function paradox
```
