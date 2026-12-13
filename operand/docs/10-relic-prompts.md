# Relic prompts: character scenes (19 sheets of 9)

Relics are the game's collectible cards, so each one is a character scene that acts out its
effect. Paste a sheet prompt into ChatGPT unchanged, then cut the image with the command under it.
The cut files go to `godot/art/relic_scenes/` (the code-drawn Relics in `godot/art/relics/` stay
as the fallback until these replace them). See docs/09-sheet-prompts.md for how cutting works.

## Sheet 1 of 19: Unit Vector, Factor, Summand, Subtrahend, Divisor, Doublet, Runner, Stepper, Successor

```
Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

These are the most special items in the game, like the illustrated cards of a collectible card game: each illustration is a small scene with a CHARACTER full of personality and humour (expressive face, clear pose) acting out what the item does. Keep each scene compact enough to fit inside a circle, because the game frames it in its own hexagon medallion.

Style, identical for all 9: rich, detailed retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, ink #343A46 plus warm skin tones, browns and greys, with their lighter/darker shades. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Game shorthand: a "cell" is a cream square tile with a dark outline; odd digits on cells are blue and even digits are red. Red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, pointy at top and bottom, never a cube. A "Play token" is a red round token, a "Rewrite" is a pink eraser, a "Tool card" is a small cream card printed with a wrench, a "Boss seal" is a round red wax seal, a "clue cell" is a dark slate square split diagonally with a white number in its top-right half. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. A tiny proud arrow-shaped mascot with stubby legs, pointing right from a small origin dot, flexing a red bicep with a small red +4 floating above it.
2. A burly blacksmith whose beard is shaped like a × sign, hammering a glowing red × on an anvil, red sparks flying.
3. A cheerful bricklayer stacking red plus-shaped bricks into a small wall, a smear of mortar on his cheek.
4. A sneaky raccoon in a striped shirt carrying off a heavy red minus-sign bar over its shoulder, grinning.
5. A calm samurai slicing cleanly through the air with a katana whose hilt is a red ÷ sign, two dots flying apart.
6. Two identical twin owls on one branch, each holding up a cell with an even red digit, 2 and 4, a red plus between them.
7. A red-cheeked jogger in a red headband sprinting along a row of three cells showing 3, 4 and 5, a red plus trailing behind.
8. A mountain goat hopping up three evenly spaced stone steps, each step carrying a cell 1, 3 and 5, a red plus on top.
9. A mother duck leading two ducklings in a line, the ducklings wearing cells 4 and 5 on their backs, a red arrow from 4 to 5.
```

Cut it:

```
python3 tools/slice-sheet.py relics_01.png godot/art/relic_scenes 3x3 64x64 128x128 unit factor summand subtrahend divisor doublet triplet double_doublet successor
```

## Sheet 2 of 19: Monotone, Mirror, Sprinter, Strider, Induction, Homogeneous, Half-Line, Negative Balance, Reserve

```
Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

These are the most special items in the game, like the illustrated cards of a collectible card game: each illustration is a small scene with a CHARACTER full of personality and humour (expressive face, clear pose) acting out what the item does. Keep each scene compact enough to fit inside a circle, because the game frames it in its own hexagon medallion.

Style, identical for all 9: rich, detailed retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, ink #343A46 plus warm skin tones, browns and greys, with their lighter/darker shades. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Game shorthand: a "cell" is a cream square tile with a dark outline; odd digits on cells are blue and even digits are red. Red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, pointy at top and bottom, never a cube. A "Play token" is a red round token, a "Rewrite" is a pink eraser, a "Tool card" is a small cream card printed with a wrench, a "Boss seal" is a round red wax seal, a "clue cell" is a dark slate square split diagonally with a white number in its top-right half. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. A bored train conductor leaning out of a little train whose three carriages are identical cells each showing a red +.
2. A vain cat admiring itself in a blue-framed hand mirror, the reflection holding up the same even cell 8, a blue chip glinting.
3. A sprinter bursting out of the starting blocks past cells 3, 4, 5, a blue stopwatch in one hand.
4. A stilt-walker taking huge even strides over a blue line marked with equal gaps, blue chips falling from its pocket.
5. A tiny mouse pushing the first of a row of blue dominoes, which topple in order showing 1, 2 and 3 pips.
6. A proud farmer holding a basket of perfectly identical round blue stones, each carved with the same × sign.
7. A carpenter holding up a short row of exactly three cells, the rest of the row sawn off and dropped, a red plus on his apron.
8. A sad banker turning out his empty pockets, a moth flying out, a red minus tag hanging from his hat.
9. A squirrel hoarding pink erasers in a tree hollow like acorns, a stack of blue chips beside the hollow.
```

Cut it:

```
python3 tools/slice-sheet.py relics_02.png godot/art/relic_scenes 3x3 64x64 128x128 monotone mirror trident bipartite induction homogeneous half_line negative_balance reserve
```

## Sheet 3 of 19: Limit, Octave, Random Variable, Minimum, Entropy, Prime Chip, Set Theory, Patience, Half-Life

```
Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

These are the most special items in the game, like the illustrated cards of a collectible card game: each illustration is a small scene with a CHARACTER full of personality and humour (expressive face, clear pose) acting out what the item does. Keep each scene compact enough to fit inside a circle, because the game frames it in its own hexagon medallion.

Style, identical for all 9: rich, detailed retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, ink #343A46 plus warm skin tones, browns and greys, with their lighter/darker shades. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Game shorthand: a "cell" is a cream square tile with a dark outline; odd digits on cells are blue and even digits are red. Red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, pointy at top and bottom, never a cube. A "Play token" is a red round token, a "Rewrite" is a pink eraser, a "Tool card" is a small cream card printed with a wrench, a "Boss seal" is a round red wax seal, a "clue cell" is a dark slate square split diagonally with a white number in its top-right half. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. A worn-out pink eraser character, rubbed down to a tiny stub, lying exhausted beside a cell with a red 0, a red plus above it.
2. An octopus juggling a cell showing a red 8 with one arm while pulling a small Tool card with a wrench out of a hat with another.
3. A carnival showman spinning a big red die, a red plus with a question mark floating above it.
4. A little mole at the bottom of a green valley holding up a cell with a blue 1 like a trophy, a red ×2 above it.
5. A playful cat knocking a shuffle-arrow sign into a spin, a gold price coin with a red slash rolling away: the reroll is free.
6. A gambler in a top hat flipping a big blue poker chip stamped with a gold prime 7.
7. A juggler spinning a pair of red curly braces { } like hoops, three small flat badges floating inside them.
8. An old tortoise meditating beside a full, untouched hourglass, a gold coin balanced on its shell.
9. A scientist in goggles holding up a flask half full of glowing red liquid, the other half already gone, taking notes.
```

Cut it:

```
python3 tools/slice-sheet.py relics_03.png godot/art/relic_scenes 3x3 64x64 128x128 limit octave random_variable minimum entropy prime_chip set_theory patience half_life
```

## Sheet 4 of 19: Even Function, Odd Function, Identity, Dividend, Recurrence, Composite Streak, Accrual, Monotonic, Decay

```
Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

These are the most special items in the game, like the illustrated cards of a collectible card game: each illustration is a small scene with a CHARACTER full of personality and humour (expressive face, clear pose) acting out what the item does. Keep each scene compact enough to fit inside a circle, because the game frames it in its own hexagon medallion.

Style, identical for all 9: rich, detailed retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, ink #343A46 plus warm skin tones, browns and greys, with their lighter/darker shades. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Game shorthand: a "cell" is a cream square tile with a dark outline; odd digits on cells are blue and even digits are red. Red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, pointy at top and bottom, never a cube. A "Play token" is a red round token, a "Rewrite" is a pink eraser, a "Tool card" is a small cream card printed with a wrench, a "Boss seal" is a round red wax seal, a "clue cell" is a dark slate square split diagonally with a white number in its top-right half. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. A perfectly symmetrical red butterfly whose wings trace a U-shaped curve, cells with red 2 and red 4 on each wing.
2. A blue snake winding through a small graph in an S-shaped curve, cells with blue 3 and blue 5 at its ends.
3. A lone cell with a blue 1 on a museum pedestal under a spotlight, a blue chip and a red plus on little velvet cushions beside it.
4. A goose laying a golden coin stamped with the prime 2, a second coin already in its nest.
5. A hamster running inside a wheel shaped like a red loop arrow, tally marks scratched on the wheel.
6. A chain gang of three grey cells showing 4, 6 and 9 marching linked arm in arm, a little red flame burning above them.
7. A piggy bank wearing glasses, coin stacks growing taller beside it, a green arrow climbing.
8. A mountaineer climbing a staircase of blue bars that only goes up, a flag at the top.
9. An old blue candle man, melting a little more with every step, a pool of blue wax behind him.
```

Cut it:

```
python3 tools/slice-sheet.py relics_04.png godot/art/relic_scenes 3x3 64x64 128x128 even_function odd_function identity dividend recurrence composite_streak accrual monotonic decay
```

## Sheet 5 of 19: Adjacency, Remainder, Sieve, Gradient, Base Case, Assignment, Isotope, Abstention, Perfect Square

```
Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

These are the most special items in the game, like the illustrated cards of a collectible card game: each illustration is a small scene with a CHARACTER full of personality and humour (expressive face, clear pose) acting out what the item does. Keep each scene compact enough to fit inside a circle, because the game frames it in its own hexagon medallion.

Style, identical for all 9: rich, detailed retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, ink #343A46 plus warm skin tones, browns and greys, with their lighter/darker shades. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Game shorthand: a "cell" is a cream square tile with a dark outline; odd digits on cells are blue and even digits are red. Red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, pointy at top and bottom, never a cube. A "Play token" is a red round token, a "Rewrite" is a pink eraser, a "Tool card" is a small cream card printed with a wrench, a "Boss seal" is a round red wax seal, a "clue cell" is a dark slate square split diagonally with a white number in its top-right half. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. A cell with a blue 5 at the centre of a small plus-shaped patch, its four side neighbours lit gold, all holding hands.
2. A dog eyeing a small grid where several cells are left empty and glowing blue.
3. A gold panner sifting a pan of cells in a river, prime cells 2, 3 and 7 caught in the mesh, a gold coin dropping through.
4. A skier climbing up a red slope that gets brighter toward the top, an arrow pointing up the slope.
5. A small strong figure holding up a cell with a blue 1 on a stone plinth, a Tool card with a wrench leaning against the plinth.
6. A stern teacher handing over a clipboard with one ticked box, a gold coin paper-clipped to it.
7. A smug tiny glowing atom character with a red nucleus and three electron orbits, a red ×3 above it.
8. A monk politely refusing a sealed purple booster packet with a raised palm, a red plus above his head.
9. Four cells 1, 4, 9 and 6 posing as a perfect 2×2 square for a group photo, framed in blue.
```

Cut it:

```
python3 tools/slice-sheet.py relics_05.png godot/art/relic_scenes 3x3 64x64 128x128 adjacency remainder sieve gradient base_case assignment isotope abstention perfect_square
```

## Sheet 6 of 19: Population, First Prime, Pending Primes, Rebate, Conjecture, Practitioner, Capacity, Scratchpad, Annuity

```
Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

These are the most special items in the game, like the illustrated cards of a collectible card game: each illustration is a small scene with a CHARACTER full of personality and humour (expressive face, clear pose) acting out what the item does. Keep each scene compact enough to fit inside a circle, because the game frames it in its own hexagon medallion.

Style, identical for all 9: rich, detailed retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, ink #343A46 plus warm skin tones, browns and greys, with their lighter/darker shades. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Game shorthand: a "cell" is a cream square tile with a dark outline; odd digits on cells are blue and even digits are red. Red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, pointy at top and bottom, never a cube. A "Play token" is a red round token, a "Rewrite" is a pink eraser, a "Tool card" is a small cream card printed with a wrench, a "Boss seal" is a round red wax seal, a "clue cell" is a dark slate square split diagonally with a white number in its top-right half. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. A mother badge leading two little badge children by the hand, a green plus above them.
2. A medal ceremony: a cell with a red 2 on the winner's podium wearing a gold crown, a red ×2 above it.
3. A magician hiding pencilled cells 5 and 7 up his sleeve, a gold coin glinting in his hand.
4. A shop clerk erasing a cell with a blue 7 with a pink eraser and handing a gold coin back over the counter with a wink.
5. A thinking philosopher beside an opened booster packet, a question mark and a wrench rising out of it in a thought bubble.
6. A busy mechanic surrounded by well-used wrenches and pencils, wiping sweat, a red plus on his cap.
7. A delivery worker opening a box holding a small grid with gold, cyan and grey special cells and one extra empty slot, a green plus.
8. A student scribbling on a spiral notepad, a spare pink eraser on the desk and a gold coin on the corner of the page.
9. A postman delivering a calendar page with a gold coin pinned to it.
```

Cut it:

```
python3 tools/slice-sheet.py relics_06.png godot/art/relic_scenes 3x3 64x64 128x128 population first_prime held_primes rebate conjecture practitioner capacity scratchpad annuity
```

## Sheet 7 of 19: Depreciation, Squares, Prime Mult, Gilt Edge, Valuation, Leading Digit, Eight Pending, Null Set, Tolerance

```
Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

These are the most special items in the game, like the illustrated cards of a collectible card game: each illustration is a small scene with a CHARACTER full of personality and humour (expressive face, clear pose) acting out what the item does. Keep each scene compact enough to fit inside a circle, because the game frames it in its own hexagon medallion.

Style, identical for all 9: rich, detailed retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, ink #343A46 plus warm skin tones, browns and greys, with their lighter/darker shades. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Game shorthand: a "cell" is a cream square tile with a dark outline; odd digits on cells are blue and even digits are red. Red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, pointy at top and bottom, never a cube. A "Play token" is a red round token, a "Rewrite" is a pink eraser, a "Tool card" is a small cream card printed with a wrench, a "Boss seal" is a round red wax seal, a "clue cell" is a dark slate square split diagonally with a white number in its top-right half. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. A sad red price tag drooping on a market stall, its value sliding down a falling red trend line.
2. Two square-headed robots, one with a red 4 on its chest standing on a 2×2 of dots, one with a blue 9 on a 3×3 of dots.
3. A jeweller setting four prime cells 2, 3, 5 and 7 in a row, a red glow under them.
4. A librarian holding up a gold-coated cell with shining gilded edges, gold coins spilling from it.
5. An appraiser with a monocle weighing a purple badge on a brass scale against a pile of gold coins, a red plus above.
6. An explorer planting a flag on the first cell of a row (a gold cell with a red 6), a red loop arrow circling that first cell.
7. A fortune teller cradling a crystal ball showing a pencilled red 8, a red glow under the ball.
8. A ghost sitting in an empty frame shaped like a flat badge slot, a big red empty-set sign ∅ on the wall behind it.
9. A relaxed inspector with calipers waving through a row of + + × cells, a green tick above the odd ×.
```

Cut it:

```
python3 tools/slice-sheet.py relics_07.png godot/art/relic_scenes 3x3 64x64 128x128 depreciation squares prime_mult gilt_edge valuation leading_digit eight_held null_set tolerance_mod
```

## Sheet 8 of 19: Echo, Absorption, Zero Generator, Modulo Six, Final Term, Fibonacci, Alloy, Small Numbers, Pseudoprime

```
Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

These are the most special items in the game, like the illustrated cards of a collectible card game: each illustration is a small scene with a CHARACTER full of personality and humour (expressive face, clear pose) acting out what the item does. Keep each scene compact enough to fit inside a circle, because the game frames it in its own hexagon medallion.

Style, identical for all 9: rich, detailed retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, ink #343A46 plus warm skin tones, browns and greys, with their lighter/darker shades. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Game shorthand: a "cell" is a cream square tile with a dark outline; odd digits on cells are blue and even digits are red. Red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, pointy at top and bottom, never a cube. A "Play token" is a red round token, a "Rewrite" is a pink eraser, a "Tool card" is a small cream card printed with a wrench, a "Boss seal" is a round red wax seal, a "clue cell" is a dark slate square split diagonally with a white number in its top-right half. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. A cell with a red 6 shouting into a canyon, two fading copies of the cell echoing behind it.
2. A purple vortex creature with a wide mouth swallowing a small badge to its right, a red plus glowing in its belly.
3. A steam machine with gauges stamping out grey cells with a white 0 onto a conveyor belt, a red plus on its side.
4. A six-segment dial creature, five segments grey and the sixth lit red, a red ×4 ringing like a bell above it.
5. A runner breaking the finish tape under a chequered flag, a red loop arrow circling the flag.
6. A snail with a golden spiral shell crawling over squares marked 8, 5 and 3, the spiral traced in red.
7. A smith pouring molten iron into an ingot mould, three steel-grey ingots stacked beside him, a red ×.
8. Four tiny mice holding cells 1, 2, 3 and 4, a red loop arrow arching over them.
9. A cell with a blue 9 in a purple disguise mask sneaking past a bouncer into a club of prime cells.
```

Cut it:

```
python3 tools/slice-sheet.py relics_08.png godot/art/relic_scenes 3x3 64x64 128x128 echo absorption zero_generator modulo_six final_term fibonacci alloy small_numbers pseudoprime
```

## Sheet 9 of 19: Orbit, Trade-off, Chalkboard, Perfect Number, Astrolabe, Increment, Recurrence Relation, Divergence, Spectrum Reading

```
Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

These are the most special items in the game, like the illustrated cards of a collectible card game: each illustration is a small scene with a CHARACTER full of personality and humour (expressive face, clear pose) acting out what the item does. Keep each scene compact enough to fit inside a circle, because the game frames it in its own hexagon medallion.

Style, identical for all 9: rich, detailed retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, ink #343A46 plus warm skin tones, browns and greys, with their lighter/darker shades. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Game shorthand: a "cell" is a cream square tile with a dark outline; odd digits on cells are blue and even digits are red. Red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, pointy at top and bottom, never a cube. A "Play token" is a red round token, a "Rewrite" is a pink eraser, a "Tool card" is a small cream card printed with a wrench, a "Boss seal" is a round red wax seal, a "clue cell" is a dark slate square split diagonally with a white number in its top-right half. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. A tiny astronaut riding a ringed planet, a green level-up arrow rising from the planet.
2. A market trader on a balance scale swapping a pink eraser for three red Play tokens, the token side heavy.
3. A chalk-dusted teacher at a green chalkboard covered in even digits 2 4 6 8, a red ×3 chalked in the corner.
4. A cell with a red 6 on a velvet cushion wearing a crown, a violet four-point star shining above it.
5. An old navigator adjusting a brass astrolabe pointed at a small ringed planet, a red × above.
6. A gnome turning the handle of a blue tally counter showing 007, blue chips popping out.
7. Two red arrows chasing each other in a loop like fish, a red ×2 in the middle.
8. Three red arrows flying apart from a fork in the road, a cracked badge left behind, a red × glowing.
9. A scientist holding a prism splitting a beam of light into a rainbow that meets in a violet four-point star.
```

Cut it:

```
python3 tools/slice-sheet.py relics_09.png godot/art/relic_scenes 3x3 64x64 128x128 orbit trade_off chalkboard perfect_number astrolabe increment recurrence_relation divergence spectrum_reading
```

## Sheet 10 of 19: Step Skip, Replication, Nines, Escape Velocity, Gilding, Counterexample, Appreciation, Shrinking Bound, Deficit

```
Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

These are the most special items in the game, like the illustrated cards of a collectible card game: each illustration is a small scene with a CHARACTER full of personality and humour (expressive face, clear pose) acting out what the item does. Keep each scene compact enough to fit inside a circle, because the game frames it in its own hexagon medallion.

Style, identical for all 9: rich, detailed retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, ink #343A46 plus warm skin tones, browns and greys, with their lighter/darker shades. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Game shorthand: a "cell" is a cream square tile with a dark outline; odd digits on cells are blue and even digits are red. Red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, pointy at top and bottom, never a cube. A "Play token" is a red round token, a "Rewrite" is a pink eraser, a "Tool card" is a small cream card printed with a wrench, a "Boss seal" is a round red wax seal, a "clue cell" is a dark slate square split diagonally with a white number in its top-right half. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. A frog hopping along stepping-stone cells 2, then over a gap where 3 should be, onto 4.
2. A copier machine printing identical cyan crystal cells in a stack, a red × on its side.
3. A jailer guarding a cell with a blue 9 behind a padlock, counting gold coins.
4. A small rocket lifting off, a trail of gold coins falling behind it.
5. A painter on a ladder brushing gold over a cell with a blue 7.
6. A single black swan standing proud on a cracked red wax seal, a cell with a blue 1 under its wing.
7. A happy shopkeeper watching price tags climb a green up-arrow.
8. Five pink erasers lined up like nesting dolls, each smaller than the last.
9. A cell with a blue 7 behind a red no-entry sign, a red plus glowing beside it.
```

Cut it:

```
python3 tools/slice-sheet.py relics_10.png godot/art/relic_scenes 3x3 64x64 128x128 step_skip replication nines escape_velocity gilding counterexample appreciation shrinking_bound deficit
```

## Sheet 11 of 19: Exponential Growth, Zero Sum, Law of Large Numbers, Capital Rules, Doubling, Exchange, Iteration, Second Step, Diminishing Returns

```
Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

These are the most special items in the game, like the illustrated cards of a collectible card game: each illustration is a small scene with a CHARACTER full of personality and humour (expressive face, clear pose) acting out what the item does. Keep each scene compact enough to fit inside a circle, because the game frames it in its own hexagon medallion.

Style, identical for all 9: rich, detailed retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, ink #343A46 plus warm skin tones, browns and greys, with their lighter/darker shades. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Game shorthand: a "cell" is a cream square tile with a dark outline; odd digits on cells are blue and even digits are red. Red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, pointy at top and bottom, never a cube. A "Play token" is a red round token, a "Rewrite" is a pink eraser, a "Tool card" is a small cream card printed with a wrench, a "Boss seal" is a round red wax seal, a "clue cell" is a dark slate square split diagonally with a white number in its top-right half. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. A beanstalk shooting up in a steep curve out of a stack of gold coins, coins hanging like leaves.
2. Three grey cells with white 0s sitting on a seesaw in perfect balance, blue chips glowing under them.
3. A sack spilling green dice that pile up into a bell-shaped curve, a red × above.
4. A vault door swung open on stacked gold coins, a stack of blue chips beside it.
5. A magician splitting one cream tag into two with a wand, a red ×2.
6. Two hands swapping two cells 3 and 8 over a gold coin.
7. A hamster in a wheel made of two curved reroll arrows, a red plus ticking up with each lap.
8. Two climbers on stone stairs of cells 1, 3, 5, the second step glowing red, a red plus.
9. A sleepy diner over a half-eaten bowl of noodles, a red × above it fading slowly.
```

Cut it:

```
python3 tools/slice-sheet.py relics_11.png godot/art/relic_scenes 3x3 64x64 128x128 exponential_growth zero_sum law_large_numbers capital doubling exchange iteration second_pair diminishing_returns
```

## Sheet 12 of 19: Fizz, Residue Class, Approximation, Last Term, Prime Echo, Breadth, Proof Certificate, Smear, Retrospect

```
Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

These are the most special items in the game, like the illustrated cards of a collectible card game: each illustration is a small scene with a CHARACTER full of personality and humour (expressive face, clear pose) acting out what the item does. Keep each scene compact enough to fit inside a circle, because the game frames it in its own hexagon medallion.

Style, identical for all 9: rich, detailed retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, ink #343A46 plus warm skin tones, browns and greys, with their lighter/darker shades. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Game shorthand: a "cell" is a cream square tile with a dark outline; odd digits on cells are blue and even digits are red. Red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, pointy at top and bottom, never a cube. A "Play token" is a red round token, a "Rewrite" is a pink eraser, a "Tool card" is a small cream card printed with a wrench, a "Boss seal" is a round red wax seal, a "clue cell" is a dark slate square split diagonally with a white number in its top-right half. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. A soda bottle labelled with the number 10 bursting open with fizz, a red loop arrow in the froth.
2. A sorting machine dropping cells 3, 6 and 9 into the same blue bin, a blue chip popping out.
3. A tightrope walker falling into a red-and-white life ring marked ≈, saved just in time.
4. The last runner in a race breaking the tape, holding a big red Play token marked ×3, three spent grey tokens behind.
5. A cell with a blue 7 shouting into a cave, two red echo rings rolling back out.
6. A wide-armed scarecrow holding a pink eraser in each hand, a red Play token at its feet crossed out.
7. A framed certificate on a wall, its gold seal stamped onto a cell with a red 4 below it.
8. A painter smudging a red + into a purple × with his thumb.
9. An old man looking back over his shoulder at a trail of cream tags left behind, a red ×.
```

Cut it:

```
python3 tools/slice-sheet.py relics_12.png godot/art/relic_scenes 3x3 64x64 128x128 fizz residue_class approximation last_term prime_echo breadth proof_certificate smear retrospect
```

## Sheet 13 of 19: Rough Product, Plus Stone, Minus Arrow, Obelus, Shard Count, Duplicate, Polynomial, Draft Paper, Loaded Die

```
Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

These are the most special items in the game, like the illustrated cards of a collectible card game: each illustration is a small scene with a CHARACTER full of personality and humour (expressive face, clear pose) acting out what the item does. Keep each scene compact enough to fit inside a circle, because the game frames it in its own hexagon medallion.

Style, identical for all 9: rich, detailed retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, ink #343A46 plus warm skin tones, browns and greys, with their lighter/darker shades. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Game shorthand: a "cell" is a cream square tile with a dark outline; odd digits on cells are blue and even digits are red. Red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, pointy at top and bottom, never a cube. A "Play token" is a red round token, a "Rewrite" is a pink eraser, a "Tool card" is a small cream card printed with a wrench, a "Boss seal" is a round red wax seal, a "clue cell" is a dark slate square split diagonally with a white number in its top-right half. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. A miner holding up a rough stone × sign, a gold coin falling out of it.
2. A glowing ruby carved as a + sign on a small altar, a red × hovering over it.
3. An archer shooting a blue arrow whose shaft is a long minus sign, blue chips scattering where it lands.
4. An ancient stone tablet carved with a red ÷ obelus, moss on its corners.
5. A crystal golem counting cyan crystal shards on its fingers, a red ×.
6. Two identical purple badges looking at each other in confusion.
7. A roller coaster on a track that dips and rises three times, its cars carrying +, × and −, a red ×3.
8. A writer at a desk buried in squared draft paper, three pink erasers in a jar, one badge slot crossed off on the wall.
9. A cheeky green die with a lead weight hidden inside, tilting itself, a red ×2.
```

Cut it:

```
python3 tools/slice-sheet.py relics_13.png godot/art/relic_scenes 3x3 64x64 128x128 rough_product plus_stone minus_arrow obelus shard_count duplicate_mod polynomial draft_paper loaded_die
```

## Sheet 14 of 19: Target Digit, Mixed Pair, Exploit, Survey, Toolsmith, Stargazer, Bootstrap, Absorb Coating, Replicator

```
Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

These are the most special items in the game, like the illustrated cards of a collectible card game: each illustration is a small scene with a CHARACTER full of personality and humour (expressive face, clear pose) acting out what the item does. Keep each scene compact enough to fit inside a circle, because the game frames it in its own hexagon medallion.

Style, identical for all 9: rich, detailed retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, ink #343A46 plus warm skin tones, browns and greys, with their lighter/darker shades. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Game shorthand: a "cell" is a cream square tile with a dark outline; odd digits on cells are blue and even digits are red. Red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, pointy at top and bottom, never a cube. A "Play token" is a red round token, a "Rewrite" is a pink eraser, a "Tool card" is a small cream card printed with a wrench, a "Boss seal" is a round red wax seal, a "clue cell" is a dark slate square split diagonally with a white number in its top-right half. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. A dart hitting the bullseye of a target where a cell with a question mark sits, a red ×.
2. A ÷ cell and a + cell holding hands on a date, a red ×2 heart above them.
3. A burglar with a crowbar prying open a red wax seal, a gold coin popping out.
4. A surveyor with a telescope on a tripod charting three different planets, a gold coin for each.
5. A smith hammering a fresh wrench on an anvil, sparks flying.
6. A child on a hill pointing at a ringed planet in the stars, a price coin with a red slash on the grass.
7. A boot pulling itself up by its own strap, a gold coin marked 5 tucked inside, a red plus above.
8. A sponge creature soaking the gold coat off a cell, a red × glowing in its body.
9. A cell stepping out of a glowing copy of itself, each copy with a small red loop mark in its corner.
```

Cut it:

```
python3 tools/slice-sheet.py relics_14.png godot/art/relic_scenes 3x3 64x64 128x128 target_digit mixed_pair exploit survey toolsmith stargazer bootstrap absorb_coating replicator
```

## Sheet 15 of 19: Poverty Line, Nine Pending, Variance, Collection, Ancient Operator, Liquidity, Composition (f∘g), Smallest Prime, Seventh Erasure

```
Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

These are the most special items in the game, like the illustrated cards of a collectible card game: each illustration is a small scene with a CHARACTER full of personality and humour (expressive face, clear pose) acting out what the item does. Keep each scene compact enough to fit inside a circle, because the game frames it in its own hexagon medallion.

Style, identical for all 9: rich, detailed retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, ink #343A46 plus warm skin tones, browns and greys, with their lighter/darker shades. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Game shorthand: a "cell" is a cream square tile with a dark outline; odd digits on cells are blue and even digits are red. Red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, pointy at top and bottom, never a cube. A "Play token" is a red round token, a "Rewrite" is a pink eraser, a "Tool card" is a small cream card printed with a wrench, a "Boss seal" is a round red wax seal, a "clue cell" is a dark slate square split diagonally with a white number in its top-right half. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. A ragged tinkerer with a single gold coin marked 4 building a wrench from scraps.
2. A king on a throne holding a pencilled cell with a blue 9 as a sceptre, a red ×.
3. A surfer riding a wildly jagged blue wave, a red × above.
4. A museum display case of green badges with little labels, a red ×.
5. An archaeologist dusting a stone dial carved with +, −, × and ÷, an arrow turning it, a red ×.
6. A purple badge melting like ice cream into a puddle of gold coins, a thirsty banker, a red ×.
7. Two badges linked by gears, the right one passing its glow to a pale copy on the left, a small ∘ between them.
8. A tiny cell with a red 2 standing proud on a tall stack of blue chips.
9. A pink eraser character rubbing out a cell with a blue 7, crumbs flying, a red ×.
```

Cut it:

```
python3 tools/slice-sheet.py relics_15.png godot/art/relic_scenes 3x3 64x64 128x128 poverty_line nine_held variance collection ancient_operator liquidity composition smallest_prime seventh
```

## Sheet 16 of 19: Duality, Trinity, Tetrad, Order, Uniformity, Leverage, Invariant, Recursion, Qualification

```
Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

These are the most special items in the game, like the illustrated cards of a collectible card game: each illustration is a small scene with a CHARACTER full of personality and humour (expressive face, clear pose) acting out what the item does. Keep each scene compact enough to fit inside a circle, because the game frames it in its own hexagon medallion.

Style, identical for all 9: rich, detailed retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, ink #343A46 plus warm skin tones, browns and greys, with their lighter/darker shades. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Game shorthand: a "cell" is a cream square tile with a dark outline; odd digits on cells are blue and even digits are red. Red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, pointy at top and bottom, never a cube. A "Play token" is a red round token, a "Rewrite" is a pink eraser, a "Tool card" is a small cream card printed with a wrench, a "Boss seal" is a round red wax seal, a "clue cell" is a dark slate square split diagonally with a white number in its top-right half. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. A yin-yang made of a red even half and a blue odd half, a red ×2.
2. Three prime cells 2, 3 and 5 posing as a trio of heroes in a triangle, capes flowing, a red ×3.
3. Four cells 1, 2, 4 and 8 like nesting dolls, each twice the size of the last, a red ×3.
4. Cells 5, 6 and 7 lined up like soldiers on parade, a red ×3 banner.
5. A marching band where every member holds an identical − sign, a red ×2.
6. A tiny figure using a long lever and a rock to lift a giant stack of blue chips, two pink erasers as the weight.
7. A spinning gyroscope upright on a wobbly table, one purple badge splitting into two beside it, a gold coin.
8. A painter painting a picture of himself painting a picture, a small badge in each frame, an arrow pointing left.
9. A licence card with a photo of a grid patch of six special cells, stamped approved, a red ×3.
```

Cut it:

```
python3 tools/slice-sheet.py relics_16.png godot/art/relic_scenes 3x3 64x64 128x128 duality trinity tetrad order uniformity leverage invariant recursion qualification
```

## Sheet 17 of 19: Proof by Contradiction, Eratosthenes, Gauss, Euler, Hilbert, Cantor, The Calculator, The Multiplier, The Repeater

```
Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

These are the most special items in the game, like the illustrated cards of a collectible card game: each illustration is a small scene with a CHARACTER full of personality and humour (expressive face, clear pose) acting out what the item does. Keep each scene compact enough to fit inside a circle, because the game frames it in its own hexagon medallion.

Style, identical for all 9: rich, detailed retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, ink #343A46 plus warm skin tones, browns and greys, with their lighter/darker shades. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Game shorthand: a "cell" is a cream square tile with a dark outline; odd digits on cells are blue and even digits are red. Red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, pointy at top and bottom, never a cube. A "Play token" is a red round token, a "Rewrite" is a pink eraser, a "Tool card" is a small cream card printed with a wrench, a "Boss seal" is a round red wax seal, a "clue cell" is a dark slate square split diagonally with a white number in its top-right half. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. A lightning bolt striking an equals sign and cracking it, a pink eraser and a green level-up arrow rising from the crack.
2. LEGENDARY: a grand ancient Greek scholar in a gold-trimmed robe shaking a sieve of cells 1 to 9, the primes glowing gold, an eraser rubbing out a 7, a radiant red ×.
3. LEGENDARY: a regal portrait in an ornate gold oval frame of a stately figure holding cells 8 and 9 under a bell curve, a radiant red ×2.
4. LEGENDARY: a grand scholar by candlelight at a slate counting 23 erasures, a pink eraser in hand, gold trim, a radiant red ×.
5. LEGENDARY: an endless hotel corridor of doors with a bellhop locking a grey Boss seal shut with a gold padlock and chains, gold trim.
6. LEGENDARY: a professor at a blackboard drawing a diagonal through a grid, a wrench card beside its mirror-image copy in inverted colours, gold trim.
7. A pocket calculator with arms and legs, its screen smiling and showing + + +, blue chips spilling from it.
8. A rubber stamp character stamping × marks all over three cells, a red ×.
9. A parrot on a tape recorder repeating a row of cells 1, 2, 3, a red plus.
```

Cut it:

```
python3 tools/slice-sheet.py relics_17.png godot/art/relic_scenes 3x3 64x64 128x128 contradiction eratosthenes gauss euler hilbert cantor calculator multiplier repeater
```

## Sheet 18 of 19: The Purist, The Mathematician, Prime Hunter, Cross Product, Exact Change, Large Target, Small Target, Ladder, Arithmetician

```
Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

These are the most special items in the game, like the illustrated cards of a collectible card game: each illustration is a small scene with a CHARACTER full of personality and humour (expressive face, clear pose) acting out what the item does. Keep each scene compact enough to fit inside a circle, because the game frames it in its own hexagon medallion.

Style, identical for all 9: rich, detailed retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, ink #343A46 plus warm skin tones, browns and greys, with their lighter/darker shades. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Game shorthand: a "cell" is a cream square tile with a dark outline; odd digits on cells are blue and even digits are red. Red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, pointy at top and bottom, never a cube. A "Play token" is a red round token, a "Rewrite" is a pink eraser, a "Tool card" is a small cream card printed with a wrench, a "Boss seal" is a round red wax seal, a "clue cell" is a dark slate square split diagonally with a white number in its top-right half. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. A monk in white robes holding a single + sign like a sacred relic before a dark Kakuro clue cell, a red ×2.
2. A chalk-dusted professor with four operator pins + − × ÷ on his hat, a red plus.
3. A hunter with a magnifying glass tracking footprints shaped like prime cells 2, 3, 5, 7, a red ×.
4. Two crossing rows of cells meeting at a gold junction cell, an explorer planting a flag on it, a red ×2.
5. A cashier counting exact coins onto the junction cell where two rows of cells cross.
6. An archer aiming at an enormous dark clue cell showing 45, blue chips stacked high beside it.
7. An archer squinting at a tiny dark clue cell showing 7 pinned on a post, a red ×.
8. A climber on a ladder whose rungs are cells 1, 2, 4 rising in order, a red ×2.
9. A farmer counting fence posts topped with cells 2, 5 and 8, a red +3 hopping between them.
```

Cut it:

```
python3 tools/slice-sheet.py relics_18.png godot/art/relic_scenes 3x3 64x64 128x128 purist mathematician prime_hunter cross_product exact_change large_target small_target palindromist arithmetician
```

## Sheet 19 of 19: Geometer, Parity Bit, Factorial, Completionist, Floor Function, Paradox

```
Create a square image: a pixel art sprite sheet with 6 separate character illustrations in a grid of 3 columns and 3 rows; the last 3 cells stay empty and transparent. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

These are the most special items in the game, like the illustrated cards of a collectible card game: each illustration is a small scene with a CHARACTER full of personality and humour (expressive face, clear pose) acting out what the item does. Keep each scene compact enough to fit inside a circle, because the game frames it in its own hexagon medallion.

Style, identical for all 6: rich, detailed retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, ink #343A46 plus warm skin tones, browns and greys, with their lighter/darker shades. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Game shorthand: a "cell" is a cream square tile with a dark outline; odd digits on cells are blue and even digits are red. Red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, pointy at top and bottom, never a cube. A "Play token" is a red round token, a "Rewrite" is a pink eraser, a "Tool card" is a small cream card printed with a wrench, a "Boss seal" is a round red wax seal, a "clue cell" is a dark slate square split diagonally with a white number in its top-right half. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 6 illustrations, in reading order (left to right, top row first):
1. A geometer with a drafting compass drawing over cells 1, 3, 9, each three times the last, a red ×.
2. A little robot flipping a switch to the even side above cells 2, 4, 6, a red plus.
3. A cell with a blue 3 shouting a red exclamation mark, a dark clue cell showing 6 bursting out, a red ×.
4. A painter stepping back from a fully filled grid patch with a green check mark, a red ×.
5. A ball rolling down a stair and landing on the floor between red floor brackets ⌊ ⌋, a ÷ sign on the ball.
6. A confused onlooker before an impossible triangle sculpture, a big red ×3 above it and a red Play token crossed out at its feet.
```

Cut it:

```
python3 tools/slice-sheet.py relics_19.png godot/art/relic_scenes 3x3 64x64 128x128 geometer parity_bit factorial completionist floor_function paradox
```
