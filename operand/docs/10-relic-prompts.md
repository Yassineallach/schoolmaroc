# Relic prompts: the four mascots (19 sheets of 9)

Every Relic stars one of the game's four mascots, PLUS, MINUS, DIVIDE and TIMES
(`docs/art-reference/sign-folk.png`), in a costume with props that act out its effect, the way
every joker is the joker in a new outfit. PLUS adds and gains, MINUS loses, erases and pays,
TIMES multiplies, doubles and repeats, DIVIDE splits, sorts and rules chance.

**Attach `docs/art-reference/sign-folk.png` to every prompt** so ChatGPT keeps the mascots exactly as
drawn. Paste the sheet prompt unchanged, then cut the image with the command under it. The cut
files go to `godot/art/relic_scenes/` (the code-drawn Relics in `godot/art/relics/` stay as the
fallback).

## Sheet 1 of 19: Unit Vector, Factor, Summand, Subtrahend, Divisor, Doublet, Runner, Stepper, Successor

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷, whose top dot is its head) and TIMES (the red ×). Every illustration below stars one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. Like a joker card that always shows the joker in a new outfit, the mascot wears a costume and holds props to act out what the item does; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

Each scene is full of personality and humour (expressive face, clear pose) and compact enough to fit inside a circle, because the game frames it in its own hexagon medallion. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Props from the puzzle game: a "cell" is a cream square tile with a dark outline and a digit (odd digits blue, even digits red). Red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, never a cube. A "Play token" is a red round token, a "Tool card" is a small cream card printed with a wrench, a "Boss seal" is a round red wax seal, a "clue cell" is a dark slate square split diagonally with a white number in its top-right half, the pink eraser rubs digits out. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. PLUS flexing proudly on a single cream cell with a blue 1, a red +4 floating above its head.
2. TIMES as a burly blacksmith hammering a glowing red × on an anvil, red sparks flying.
3. PLUS as a cheerful bricklayer in a hard hat building a small wall of plus-shaped bricks, a red plus on the wall.
4. MINUS as a sneaky burglar with an eye mask, tiptoeing away with a sack of loot, a red plus glowing from the sack.
5. DIVIDE as a calm samurai with a headband slicing a cream cell cleanly in two with a katana, a red plus above.
6. PLUS juggling two cream cells with red 2 and red 4, a red plus above.
7. PLUS as a sprinter in a red headband racing along a row of cells 3, 4, 5, a red plus trailing behind.
8. PLUS as a hiker climbing evenly spaced stairs topped with cells 1, 3, 5, a red plus at the top.
9. PLUS as a crossing guard waving a cell 4 forward, a cell 5 following right behind it, a red arrow from 4 to 5.
```

Cut it:

```
python3 tools/slice-sheet.py relics_01.png godot/art/relic_scenes 3x3 64x64 128x128 unit factor summand subtrahend divisor doublet triplet double_doublet successor
```

## Sheet 2 of 19: Monotone, Mirror, Sprinter, Strider, Induction, Homogeneous, Half-Line, Negative Balance, Reserve

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷, whose top dot is its head) and TIMES (the red ×). Every illustration below stars one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. Like a joker card that always shows the joker in a new outfit, the mascot wears a costume and holds props to act out what the item does; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

Each scene is full of personality and humour (expressive face, clear pose) and compact enough to fit inside a circle, because the game frames it in its own hexagon medallion. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Props from the puzzle game: a "cell" is a cream square tile with a dark outline and a digit (odd digits blue, even digits red). Red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, never a cube. A "Play token" is a red round token, a "Tool card" is a small cream card printed with a wrench, a "Boss seal" is a round red wax seal, a "clue cell" is a dark slate square split diagonally with a white number in its top-right half, the pink eraser rubs digits out. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. PLUS as a train conductor in front of three identical carriages each marked with the same +, a red plus banner.
2. PLUS admiring itself in a blue-framed hand mirror, its reflection holding the same red 8 cell, a blue chip glinting.
3. MINUS as a coach with a stopwatch timing cells 3, 4, 5 racing past, blue chips flying.
4. DIVIDE on stilts taking huge equal strides over cells 1, 3, 5 along a blue line, blue chips behind.
5. MINUS pushing the first of a row of blue dominoes, which topple in order showing 1, 2 and 3 pips.
6. TIMES as a proud farmer holding a basket of identical blue stones each carved with the same ×, blue chips.
7. DIVIDE as a carpenter sawing a row of cells so only three are left, a red plus above.
8. MINUS as a sad banker turning out its empty pockets, a moth flying out, a red minus tag on its hat.
9. PLUS as a squirrel-costumed hoarder stashing spare pink erasers in a tree hollow, blue chips beside it.
```

Cut it:

```
python3 tools/slice-sheet.py relics_02.png godot/art/relic_scenes 3x3 64x64 128x128 monotone mirror trident bipartite induction homogeneous half_line negative_balance reserve
```

## Sheet 3 of 19: Limit, Octave, Random Variable, Minimum, Entropy, Prime Chip, Set Theory, Patience, Half-Life

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷, whose top dot is its head) and TIMES (the red ×). Every illustration below stars one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. Like a joker card that always shows the joker in a new outfit, the mascot wears a costume and holds props to act out what the item does; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

Each scene is full of personality and humour (expressive face, clear pose) and compact enough to fit inside a circle, because the game frames it in its own hexagon medallion. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Props from the puzzle game: a "cell" is a cream square tile with a dark outline and a digit (odd digits blue, even digits red). Red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, never a cube. A "Play token" is a red round token, a "Tool card" is a small cream card printed with a wrench, a "Boss seal" is a round red wax seal, a "clue cell" is a dark slate square split diagonally with a white number in its top-right half, the pink eraser rubs digits out. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. MINUS exhausted beside a pink eraser rubbed down to a tiny stub and a cell with a red 0, a red plus above.
2. TIMES as a magician pulling a small cream Tool card with a wrench out of a top hat, a cell with a red 8 on the brim.
3. DIVIDE as a carnival barker rolling a big red die, a red plus with a question mark above.
4. MINUS at the bottom of a green valley holding up a cell with a blue 1 like a trophy, a red ×2 above.
5. DIVIDE as a card dealer shuffling, a gold price coin with a red slash rolling away: the reroll is free.
6. PLUS as a gambler in a top hat flipping a big blue chip stamped with a gold 7.
7. PLUS as a juggler spinning red curly braces { } like hoops around three small flat badges.
8. MINUS meditating cross-legged beside a full hourglass and an untouched pink eraser, a gold coin on its lap.
9. DIVIDE as a scientist in goggles holding a flask of glowing red liquid, half of it gone, a red plus.
```

Cut it:

```
python3 tools/slice-sheet.py relics_03.png godot/art/relic_scenes 3x3 64x64 128x128 limit octave random_variable minimum entropy prime_chip set_theory patience half_life
```

## Sheet 4 of 19: Even Function, Odd Function, Identity, Dividend, Recurrence, Composite Streak, Accrual, Monotonic, Decay

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷, whose top dot is its head) and TIMES (the red ×). Every illustration below stars one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. Like a joker card that always shows the joker in a new outfit, the mascot wears a costume and holds props to act out what the item does; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

Each scene is full of personality and humour (expressive face, clear pose) and compact enough to fit inside a circle, because the game frames it in its own hexagon medallion. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Props from the puzzle game: a "cell" is a cream square tile with a dark outline and a digit (odd digits blue, even digits red). Red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, never a cube. A "Play token" is a red round token, a "Tool card" is a small cream card printed with a wrench, a "Boss seal" is a round red wax seal, a "clue cell" is a dark slate square split diagonally with a white number in its top-right half, the pink eraser rubs digits out. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. PLUS standing in the middle of a symmetric red U-shaped curve, cells 2 and 4 on either side.
2. MINUS surfing an S-shaped blue curve, cells 3 and 5 at its two ends, blue chips.
3. PLUS as a museum guard beside a cell with a blue 1 on a pedestal, a blue chip and a red plus on cushions.
4. DIVIDE as a banker splitting a gold coin stamped with the prime 2 into a second coin.
5. TIMES running inside a hamster wheel made of a red loop arrow, tally marks on the wheel.
6. TIMES as a torchbearer leading grey cells 4, 6, 9 in a line, a red flame streak on the torch.
7. PLUS as a banker watching coin stacks grow taller, a green arrow climbing.
8. PLUS as a mountaineer on a staircase of blue bars that only goes up.
9. MINUS as a candle melting a little more with every step, blue wax pooling.
```

Cut it:

```
python3 tools/slice-sheet.py relics_04.png godot/art/relic_scenes 3x3 64x64 128x128 even_function odd_function identity dividend recurrence composite_streak accrual monotonic decay
```

## Sheet 5 of 19: Adjacency, Remainder, Sieve, Gradient, Base Case, Assignment, Isotope, Abstention, Perfect Square

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷, whose top dot is its head) and TIMES (the red ×). Every illustration below stars one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. Like a joker card that always shows the joker in a new outfit, the mascot wears a costume and holds props to act out what the item does; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

Each scene is full of personality and humour (expressive face, clear pose) and compact enough to fit inside a circle, because the game frames it in its own hexagon medallion. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Props from the puzzle game: a "cell" is a cream square tile with a dark outline and a digit (odd digits blue, even digits red). Red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, never a cube. A "Play token" is a red round token, a "Tool card" is a small cream card printed with a wrench, a "Boss seal" is a round red wax seal, a "clue cell" is a dark slate square split diagonally with a white number in its top-right half, the pink eraser rubs digits out. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. PLUS at the centre of a plus-shaped patch of cells, holding hands with its four gold-lit neighbours.
2. DIVIDE counting the empty cells left in a small grid, the empty ones glowing blue.
3. DIVIDE as a gold panner sifting cells, primes 2, 3, 7 caught in the mesh, a gold coin dropping through.
4. PLUS skiing up a red slope that gets brighter toward the top, an arrow pointing up.
5. PLUS as a strongman holding up a tower of cells from the bottom cell 1, a Tool card with a wrench at its feet.
6. DIVIDE as a teacher handing over a clipboard with one ticked box, a gold coin clipped to it.
7. TIMES as a tiny glowing atom with three electron orbits whizzing around it, smug, a red ×3.
8. MINUS politely refusing a sealed booster packet with a raised glove, a red plus above.
9. TIMES as a photographer framing four cells 1, 4, 9, 6 posed as a perfect 2×2 square in a blue frame.
```

Cut it:

```
python3 tools/slice-sheet.py relics_05.png godot/art/relic_scenes 3x3 64x64 128x128 adjacency remainder sieve gradient base_case assignment isotope abstention perfect_square
```

## Sheet 6 of 19: Population, First Prime, Pending Primes, Rebate, Conjecture, Practitioner, Capacity, Scratchpad, Annuity

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷, whose top dot is its head) and TIMES (the red ×). Every illustration below stars one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. Like a joker card that always shows the joker in a new outfit, the mascot wears a costume and holds props to act out what the item does; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

Each scene is full of personality and humour (expressive face, clear pose) and compact enough to fit inside a circle, because the game frames it in its own hexagon medallion. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Props from the puzzle game: a "cell" is a cream square tile with a dark outline and a digit (odd digits blue, even digits red). Red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, never a cube. A "Play token" is a red round token, a "Tool card" is a small cream card printed with a wrench, a "Boss seal" is a round red wax seal, a "clue cell" is a dark slate square split diagonally with a white number in its top-right half, the pink eraser rubs digits out. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. PLUS as a proud parent leading two little flat badges by the hand, a green plus.
2. TIMES crowning a cell with a red 2 on a winner's podium, a red ×2.
3. DIVIDE as a magician hiding pencilled cells 5 and 7 up its sleeve, a gold coin glinting.
4. MINUS as a shop clerk rubbing out a cell's blue 7 with a pink eraser and handing back a gold coin with a wink.
5. DIVIDE as a thinker beside an opened booster packet, a question mark and a wrench in its thought bubble.
6. PLUS as a busy mechanic surrounded by used wrenches and pencils, wiping sweat, a red plus on its cap.
7. PLUS as a delivery worker opening a box of gold, cyan and steel special cells plus one extra empty slot, a green plus.
8. PLUS scribbling on a spiral notepad with a pencil, a spare pink eraser beside it, a gold coin on the page.
9. PLUS as a postman delivering a calendar page with a gold coin pinned to it.
```

Cut it:

```
python3 tools/slice-sheet.py relics_06.png godot/art/relic_scenes 3x3 64x64 128x128 population first_prime held_primes rebate conjecture practitioner capacity scratchpad annuity
```

## Sheet 7 of 19: Depreciation, Squares, Prime Mult, Gilt Edge, Valuation, Leading Digit, Eight Pending, Null Set, Tolerance

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷, whose top dot is its head) and TIMES (the red ×). Every illustration below stars one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. Like a joker card that always shows the joker in a new outfit, the mascot wears a costume and holds props to act out what the item does; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

Each scene is full of personality and humour (expressive face, clear pose) and compact enough to fit inside a circle, because the game frames it in its own hexagon medallion. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Props from the puzzle game: a "cell" is a cream square tile with a dark outline and a digit (odd digits blue, even digits red). Red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, never a cube. A "Play token" is a red round token, a "Tool card" is a small cream card printed with a wrench, a "Boss seal" is a round red wax seal, a "clue cell" is a dark slate square split diagonally with a white number in its top-right half, the pink eraser rubs digits out. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. MINUS as a sad shopkeeper watching a red price tag slide down a falling red line.
2. TIMES standing between a cell 4 on a 2×2 of dots and a cell 9 on a 3×3 of dots, blue chips and a red plus.
3. PLUS as a jeweller setting the four prime cells 2, 3, 5, 7 in a row, a red glow under them.
4. PLUS polishing a gold-coated cell until it shines, gold coins spilling around it.
5. DIVIDE as an appraiser with a monocle weighing a flat badge against gold coins on a brass scale, a red plus.
6. TIMES as an explorer planting a flag on the first cell of a row, a red loop arrow circling that cell.
7. PLUS as a fortune teller cradling a crystal ball showing a pencilled red 8, a red glow beneath.
8. TIMES sitting in an empty flat badge-shaped frame, a red empty-set sign ∅ on the wall behind it.
9. DIVIDE as a relaxed inspector waving a row of + + × cells through with a green tick.
```

Cut it:

```
python3 tools/slice-sheet.py relics_07.png godot/art/relic_scenes 3x3 64x64 128x128 depreciation squares prime_mult gilt_edge valuation leading_digit eight_held null_set tolerance_mod
```

## Sheet 8 of 19: Echo, Absorption, Zero Generator, Modulo Six, Final Term, Fibonacci, Alloy, Small Numbers, Pseudoprime

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷, whose top dot is its head) and TIMES (the red ×). Every illustration below stars one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. Like a joker card that always shows the joker in a new outfit, the mascot wears a costume and holds props to act out what the item does; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

Each scene is full of personality and humour (expressive face, clear pose) and compact enough to fit inside a circle, because the game frames it in its own hexagon medallion. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Props from the puzzle game: a "cell" is a cream square tile with a dark outline and a digit (odd digits blue, even digits red). Red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, never a cube. A "Play token" is a red round token, a "Tool card" is a small cream card printed with a wrench, a "Boss seal" is a round red wax seal, a "clue cell" is a dark slate square split diagonally with a white number in its top-right half, the pink eraser rubs digits out. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. TIMES shouting into a canyon, two fading copies of itself echoing back.
2. MINUS as a vortex swallowing a small flat badge, a red plus glowing in the swirl.
3. MINUS operating a gear machine that stamps out grey cells with white 0s, a red plus on its side.
4. TIMES ringing a bell on a six-segment dial, the sixth segment lit red, a red ×4.
5. TIMES breaking the finish tape under a chequered flag, a red loop arrow around it.
6. PLUS as a snail-shell-wearing explorer crawling over squares marked 8, 5, 3, a red spiral traced behind it.
7. TIMES as a smith pouring molten iron into a mould, steel-grey ingots stacked beside it, a red ×.
8. TIMES as a teacher leading four small cells 1, 2, 3, 4 holding hands, a red loop arrow arching over them.
9. DIVIDE in a fake moustache and glasses carrying a cell 9 past a doorman into a club of prime cells.
```

Cut it:

```
python3 tools/slice-sheet.py relics_08.png godot/art/relic_scenes 3x3 64x64 128x128 echo absorption zero_generator modulo_six final_term fibonacci alloy small_numbers pseudoprime
```

## Sheet 9 of 19: Orbit, Trade-off, Chalkboard, Perfect Number, Astrolabe, Increment, Recurrence Relation, Divergence, Spectrum Reading

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷, whose top dot is its head) and TIMES (the red ×). Every illustration below stars one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. Like a joker card that always shows the joker in a new outfit, the mascot wears a costume and holds props to act out what the item does; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

Each scene is full of personality and humour (expressive face, clear pose) and compact enough to fit inside a circle, because the game frames it in its own hexagon medallion. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Props from the puzzle game: a "cell" is a cream square tile with a dark outline and a digit (odd digits blue, even digits red). Red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, never a cube. A "Play token" is a red round token, a "Tool card" is a small cream card printed with a wrench, a "Boss seal" is a round red wax seal, a "clue cell" is a dark slate square split diagonally with a white number in its top-right half, the pink eraser rubs digits out. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. PLUS as an astronaut riding a ringed planet, a green level-up arrow rising.
2. MINUS on a balance scale trading one pink eraser for three red Play tokens, the token side heavy.
3. TIMES as a teacher at a green chalkboard covered in 2 4 6 8, a red ×3 chalked in the corner.
4. PLUS presenting a cell with a red 6 on a velvet cushion, a violet four-point star above it.
5. TIMES as an old navigator sighting a ringed planet through a brass astrolabe, a red ×.
6. PLUS turning the handle of a blue tally counter showing 007, blue chips popping out.
7. TIMES chasing its own tail in a red loop, a red ×2 in the middle.
8. DIVIDE splitting into three paths at a fork in the road, a cracked badge left behind, a red ×.
9. DIVIDE as a scientist holding a prism, the rainbow meeting in a violet four-point star.
```

Cut it:

```
python3 tools/slice-sheet.py relics_09.png godot/art/relic_scenes 3x3 64x64 128x128 orbit trade_off chalkboard perfect_number astrolabe increment recurrence_relation divergence spectrum_reading
```

## Sheet 10 of 19: Step Skip, Replication, Nines, Escape Velocity, Gilding, Counterexample, Appreciation, Shrinking Bound, Deficit

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷, whose top dot is its head) and TIMES (the red ×). Every illustration below stars one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. Like a joker card that always shows the joker in a new outfit, the mascot wears a costume and holds props to act out what the item does; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

Each scene is full of personality and humour (expressive face, clear pose) and compact enough to fit inside a circle, because the game frames it in its own hexagon medallion. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Props from the puzzle game: a "cell" is a cream square tile with a dark outline and a digit (odd digits blue, even digits red). Red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, never a cube. A "Play token" is a red round token, a "Tool card" is a small cream card printed with a wrench, a "Boss seal" is a round red wax seal, a "clue cell" is a dark slate square split diagonally with a white number in its top-right half, the pink eraser rubs digits out. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. MINUS hopping from a cell 2 over a gap onto a cell 4, a red arc over the missing 3.
2. TIMES as a photocopier operator printing identical cyan crystal cells, a red ×.
3. MINUS as a jailer guarding a cell 9 behind a padlock, counting gold coins.
4. PLUS riding a rocket lifting off, a trail of gold coins falling behind.
5. PLUS painting gold over a cell with a blue 7.
6. MINUS tapping a big round red Boss seal with a cell 1, the seal cracking.
7. PLUS climbing a ladder of price tags up a green arrow, cheering.
8. MINUS lining up five pink erasers like nesting dolls, each smaller than the last.
9. MINUS guarding a cell 7 behind a red no-entry sign, a red plus glowing beside it.
```

Cut it:

```
python3 tools/slice-sheet.py relics_10.png godot/art/relic_scenes 3x3 64x64 128x128 step_skip replication nines escape_velocity gilding counterexample appreciation shrinking_bound deficit
```

## Sheet 11 of 19: Exponential Growth, Zero Sum, Law of Large Numbers, Capital Rules, Doubling, Exchange, Iteration, Second Step, Diminishing Returns

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷, whose top dot is its head) and TIMES (the red ×). Every illustration below stars one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. Like a joker card that always shows the joker in a new outfit, the mascot wears a costume and holds props to act out what the item does; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

Each scene is full of personality and humour (expressive face, clear pose) and compact enough to fit inside a circle, because the game frames it in its own hexagon medallion. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Props from the puzzle game: a "cell" is a cream square tile with a dark outline and a digit (odd digits blue, even digits red). Red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, never a cube. A "Play token" is a red round token, a "Tool card" is a small cream card printed with a wrench, a "Boss seal" is a round red wax seal, a "clue cell" is a dark slate square split diagonally with a white number in its top-right half, the pink eraser rubs digits out. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. TIMES riding a green curve that shoots up out of a stack of gold coins.
2. MINUS balancing three grey zero cells on a seesaw, blue chips glowing under them.
3. DIVIDE pouring a sack of green dice that pile into a bell curve, a red ×.
4. PLUS as a banker in front of an open vault of gold coins, a stack of blue chips beside it.
5. TIMES as a magician splitting one cream tag into two with a wand, a red ×2.
6. DIVIDE swapping a cell 3 and a cell 8 between its hands, a gold coin between them.
7. PLUS running inside a wheel of two curved reroll arrows, a red plus ticking up.
8. PLUS on stairs of cells 1, 3, 5, standing on the second step which glows red, a red plus.
9. TIMES running out of steam, its red glow fading, a pink eraser beside it.
```

Cut it:

```
python3 tools/slice-sheet.py relics_11.png godot/art/relic_scenes 3x3 64x64 128x128 exponential_growth zero_sum law_large_numbers capital doubling exchange iteration second_pair diminishing_returns
```

## Sheet 12 of 19: Fizz, Residue Class, Approximation, Last Term, Prime Echo, Breadth, Proof Certificate, Smear, Retrospect

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷, whose top dot is its head) and TIMES (the red ×). Every illustration below stars one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. Like a joker card that always shows the joker in a new outfit, the mascot wears a costume and holds props to act out what the item does; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

Each scene is full of personality and humour (expressive face, clear pose) and compact enough to fit inside a circle, because the game frames it in its own hexagon medallion. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Props from the puzzle game: a "cell" is a cream square tile with a dark outline and a digit (odd digits blue, even digits red). Red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, never a cube. A "Play token" is a red round token, a "Tool card" is a small cream card printed with a wrench, a "Boss seal" is a round red wax seal, a "clue cell" is a dark slate square split diagonally with a white number in its top-right half, the pink eraser rubs digits out. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. TIMES shaking a soda bottle labelled 10 that fizzes over, a red loop arrow in the froth.
2. DIVIDE sorting cells 3, 6, 9 into the same blue bin, blue chips popping out.
3. MINUS falling off a line and caught by a red-and-white life ring marked ≈.
4. TIMES as the last runner breaking the tape, holding a big red Play token marked ×3, three spent grey tokens behind.
5. TIMES shouting at a cell with a blue 7, two red echo rings rolling out.
6. MINUS holding a pink eraser in each glove, a red Play token at its feet crossed out.
7. DIVIDE stamping a gold seal onto a cell with a red 4.
8. PLUS and TIMES smudged together into one blurry sign, a pencil smudging them.
9. MINUS looking back over its shoulder at a trail of skipped cream tags, a red ×.
```

Cut it:

```
python3 tools/slice-sheet.py relics_12.png godot/art/relic_scenes 3x3 64x64 128x128 fizz residue_class approximation last_term prime_echo breadth proof_certificate smear retrospect
```

## Sheet 13 of 19: Rough Product, Plus Stone, Minus Arrow, Obelus, Shard Count, Duplicate, Polynomial, Draft Paper, Loaded Die

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷, whose top dot is its head) and TIMES (the red ×). Every illustration below stars one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. Like a joker card that always shows the joker in a new outfit, the mascot wears a costume and holds props to act out what the item does; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

Each scene is full of personality and humour (expressive face, clear pose) and compact enough to fit inside a circle, because the game frames it in its own hexagon medallion. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Props from the puzzle game: a "cell" is a cream square tile with a dark outline and a digit (odd digits blue, even digits red). Red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, never a cube. A "Play token" is a red round token, a "Tool card" is a small cream card printed with a wrench, a "Boss seal" is a round red wax seal, a "clue cell" is a dark slate square split diagonally with a white number in its top-right half, the pink eraser rubs digits out. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. TIMES as a miner, carved from rough stone, a gold coin falling out of a crack in it.
2. PLUS carved from glowing ruby, standing on a small altar, a red × hovering above.
3. MINUS shot from a bow like a blue arrow, blue chips scattering where it lands.
4. DIVIDE as an ancient stone statue carved into a tablet, moss on its corners, inked red.
5. TIMES as a crystal golem counting cyan shards on its fingers, a red ×.
6. DIVIDE staring in confusion at two identical flat badges.
7. PLUS, MINUS and TIMES riding a roller coaster that dips and rises, a red ×3.
8. MINUS buried in squared draft paper, three pink erasers in a jar, a badge slot on the wall crossed off.
9. DIVIDE as a cheeky gambler secretly tilting a green die with a lead weight, a red ×2.
```

Cut it:

```
python3 tools/slice-sheet.py relics_13.png godot/art/relic_scenes 3x3 64x64 128x128 rough_product plus_stone minus_arrow obelus shard_count duplicate_mod polynomial draft_paper loaded_die
```

## Sheet 14 of 19: Target Digit, Mixed Pair, Exploit, Survey, Toolsmith, Stargazer, Bootstrap, Absorb Coating, Replicator

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷, whose top dot is its head) and TIMES (the red ×). Every illustration below stars one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. Like a joker card that always shows the joker in a new outfit, the mascot wears a costume and holds props to act out what the item does; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

Each scene is full of personality and humour (expressive face, clear pose) and compact enough to fit inside a circle, because the game frames it in its own hexagon medallion. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Props from the puzzle game: a "cell" is a cream square tile with a dark outline and a digit (odd digits blue, even digits red). Red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, never a cube. A "Play token" is a red round token, a "Tool card" is a small cream card printed with a wrench, a "Boss seal" is a round red wax seal, a "clue cell" is a dark slate square split diagonally with a white number in its top-right half, the pink eraser rubs digits out. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. TIMES as an archer whose arrow hits a cell with a question mark in the bullseye, a red ×.
2. DIVIDE and PLUS holding hands on a date, a red ×2 heart above them.
3. MINUS as a burglar prying open a round red Boss seal with a crowbar, a gold coin popping out.
4. DIVIDE as a surveyor with a telescope on a tripod charting three different planets, a gold coin for each.
5. PLUS as a smith hammering a fresh wrench on an anvil, sparks flying.
6. PLUS lying on the grid pointing at a ringed planet, a price coin with a red slash beside it.
7. PLUS pulling itself up by the straps of its own sneakers, a gold coin marked 5 in its pocket, a red plus.
8. MINUS shrugging a gold coat off a cell, a red × glowing on its chest.
9. TIMES stepping out of a glowing copy of a cell that has a small red loop mark in its corner.
```

Cut it:

```
python3 tools/slice-sheet.py relics_14.png godot/art/relic_scenes 3x3 64x64 128x128 target_digit mixed_pair exploit survey toolsmith stargazer bootstrap absorb_coating replicator
```

## Sheet 15 of 19: Poverty Line, Nine Pending, Variance, Collection, Ancient Operator, Liquidity, Composition (f∘g), Smallest Prime, Seventh Erasure

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷, whose top dot is its head) and TIMES (the red ×). Every illustration below stars one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. Like a joker card that always shows the joker in a new outfit, the mascot wears a costume and holds props to act out what the item does; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

Each scene is full of personality and humour (expressive face, clear pose) and compact enough to fit inside a circle, because the game frames it in its own hexagon medallion. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Props from the puzzle game: a "cell" is a cream square tile with a dark outline and a digit (odd digits blue, even digits red). Red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, never a cube. A "Play token" is a red round token, a "Tool card" is a small cream card printed with a wrench, a "Boss seal" is a round red wax seal, a "clue cell" is a dark slate square split diagonally with a white number in its top-right half, the pink eraser rubs digits out. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. MINUS as a ragged tinkerer with a single gold coin marked 4 building a wrench from scraps.
2. TIMES as a king on a throne holding a pencilled cell 9 as a sceptre, a red ×.
3. DIVIDE surfing a wildly jagged blue wave, a red ×.
4. TIMES as a museum curator beside a display case of green flat badges, a red ×.
5. TIMES as an archaeologist dusting a stone dial carved with + − × ÷, an arrow turning it, a red ×.
6. MINUS watching a flat badge melt into a puddle of gold coins, a red ×.
7. DIVIDE as a mechanic linking two flat badges with gears, the right one passing its glow to a pale copy on the left.
8. PLUS standing on a tall stack of blue chips holding up a tiny cell with a red 2.
9. MINUS rubbing out a cell's blue 7 with a pink eraser, crumbs flying, a red ×.
```

Cut it:

```
python3 tools/slice-sheet.py relics_15.png godot/art/relic_scenes 3x3 64x64 128x128 poverty_line nine_held variance collection ancient_operator liquidity composition smallest_prime seventh
```

## Sheet 16 of 19: Duality, Trinity, Tetrad, Order, Uniformity, Leverage, Invariant, Recursion, Qualification

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷, whose top dot is its head) and TIMES (the red ×). Every illustration below stars one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. Like a joker card that always shows the joker in a new outfit, the mascot wears a costume and holds props to act out what the item does; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

Each scene is full of personality and humour (expressive face, clear pose) and compact enough to fit inside a circle, because the game frames it in its own hexagon medallion. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Props from the puzzle game: a "cell" is a cream square tile with a dark outline and a digit (odd digits blue, even digits red). Red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, never a cube. A "Play token" is a red round token, a "Tool card" is a small cream card printed with a wrench, a "Boss seal" is a round red wax seal, a "clue cell" is a dark slate square split diagonally with a white number in its top-right half, the pink eraser rubs digits out. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. DIVIDE holding a red even half and a blue odd half joined into a yin-yang, a red ×2.
2. TIMES posing like a hero with prime cells 2, 3, 5 in a triangle around it, capes flowing, a red ×3.
3. TIMES lining up cells 1, 2, 4, 8, each twice the size of the last, a red ×3.
4. TIMES as a drill sergeant before cells 5, 6, 7 lined up on parade, a red ×3 banner.
5. MINUS leading a marching band of three identical − signs, a red ×2 banner.
6. MINUS using a long pencil as a lever to lift a tall stack of blue chips, two pink erasers as the weight.
7. DIVIDE spinning a flat badge like a top until it splits into two, two tally marks and a gold coin beside it.
8. DIVIDE holding a picture of itself holding a picture of itself, an arrow pointing left.
9. TIMES as an inspector stamping approval on a grid patch with six special cells, a red ×3.
```

Cut it:

```
python3 tools/slice-sheet.py relics_16.png godot/art/relic_scenes 3x3 64x64 128x128 duality trinity tetrad order uniformity leverage invariant recursion qualification
```

## Sheet 17 of 19: Proof by Contradiction, Eratosthenes, Gauss, Euler, Hilbert, Cantor, The Calculator, The Multiplier, The Repeater

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷, whose top dot is its head) and TIMES (the red ×). Every illustration below stars one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. Like a joker card that always shows the joker in a new outfit, the mascot wears a costume and holds props to act out what the item does; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

Each scene is full of personality and humour (expressive face, clear pose) and compact enough to fit inside a circle, because the game frames it in its own hexagon medallion. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Props from the puzzle game: a "cell" is a cream square tile with a dark outline and a digit (odd digits blue, even digits red). Red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, never a cube. A "Play token" is a red round token, a "Tool card" is a small cream card printed with a wrench, a "Boss seal" is a round red wax seal, a "clue cell" is a dark slate square split diagonally with a white number in its top-right half, the pink eraser rubs digits out. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. MINUS striking an equals sign with a lightning bolt, a pink eraser below and a green level-up arrow rising.
2. LEGENDARY: DIVIDE as a grand ancient scholar in a gold-trimmed robe sifting cells 1 to 9 through a sieve, the primes glowing gold, an eraser on a 7, a radiant red ×.
3. LEGENDARY: TIMES in a regal gold-trimmed portrait frame holding cells 8 and 9 under a golden bell curve, a radiant red ×2.
4. LEGENDARY: MINUS as a grand scholar by candlelight at a slate counting 23 erasures, a pink eraser in hand, gold trim, a radiant red ×.
5. LEGENDARY: MINUS as a grand hotel keeper in a gold-trimmed coat locking a grey Boss seal shut with a golden padlock and chains, an endless row of doors behind.
6. LEGENDARY: DIVIDE as a grand professor at a blackboard drawing a diagonal through a grid of digits, a Tool card and its inverted-colour mirror copy beside it, gold trim.
7. PLUS tapping the + key on a pocket calculator whose screen shows + + +, blue chips spilling out.
8. TIMES as a rubber stamp stamping × marks onto three cells, a red ×.
9. TIMES with a parrot on its shoulder, a row of cells 1, 2, 3 and a second row 6, 7, 8 copying it, a red plus.
```

Cut it:

```
python3 tools/slice-sheet.py relics_17.png godot/art/relic_scenes 3x3 64x64 128x128 contradiction eratosthenes gauss euler hilbert cantor calculator multiplier repeater
```

## Sheet 18 of 19: The Purist, The Mathematician, Prime Hunter, Cross Product, Exact Change, Large Target, Small Target, Ladder, Arithmetician

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷, whose top dot is its head) and TIMES (the red ×). Every illustration below stars one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. Like a joker card that always shows the joker in a new outfit, the mascot wears a costume and holds props to act out what the item does; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

Each scene is full of personality and humour (expressive face, clear pose) and compact enough to fit inside a circle, because the game frames it in its own hexagon medallion. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Props from the puzzle game: a "cell" is a cream square tile with a dark outline and a digit (odd digits blue, even digits red). Red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, never a cube. A "Play token" is a red round token, a "Tool card" is a small cream card printed with a wrench, a "Boss seal" is a round red wax seal, a "clue cell" is a dark slate square split diagonally with a white number in its top-right half, the pink eraser rubs digits out. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. PLUS in white monk's robes, holding itself up proudly in front of a dark Kakuro clue cell, a red ×2.
2. DIVIDE as a professor with four badges + − × ÷ pinned to its cap, a red plus.
3. DIVIDE as a detective with a magnifying glass inspecting a line of prime cells 2, 3, 5, 7, a red ×.
4. TIMES standing on the gold junction cell where two rows of cells cross, a red ×2.
5. PLUS as a cashier placing a gold coin on the junction cell where two rows of cells cross.
6. PLUS aiming a bow at an enormous dark clue cell showing 45, a tall stack of blue chips beside it.
7. TIMES squinting at a tiny dark clue cell showing 7 pinned on a post, a red ×.
8. PLUS climbing a ladder whose rungs are cells 1, 2, 4 rising in order, a red ×2.
9. PLUS as a farmer counting fence posts topped with cells 2, 5, 8, a red +3 hopping between them.
```

Cut it:

```
python3 tools/slice-sheet.py relics_18.png godot/art/relic_scenes 3x3 64x64 128x128 purist mathematician prime_hunter cross_product exact_change large_target small_target palindromist arithmetician
```

## Sheet 19 of 19: Geometer, Parity Bit, Factorial, Completionist, Floor Function, Paradox

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷, whose top dot is its head) and TIMES (the red ×). Every illustration below stars one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. Like a joker card that always shows the joker in a new outfit, the mascot wears a costume and holds props to act out what the item does; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 6 separate character illustrations in a grid of 3 columns and 3 rows; the last 3 cells stay empty and transparent. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

Each scene is full of personality and humour (expressive face, clear pose) and compact enough to fit inside a circle, because the game frames it in its own hexagon medallion. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence.
Props from the puzzle game: a "cell" is a cream square tile with a dark outline and a digit (odd digits blue, even digits red). Red means Mult and blue means Chips: a red plus or a red ×N label shows Mult, blue chips show Chips, gold coins show money. A "badge" is a FLAT six-sided medal seen from the front, never a cube. A "Play token" is a red round token, a "Tool card" is a small cream card printed with a wrench, a "Boss seal" is a round red wax seal, a "clue cell" is a dark slate square split diagonally with a white number in its top-right half, the pink eraser rubs digits out. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 6 illustrations, in reading order (left to right, top row first):
1. TIMES with a drafting compass over cells 1, 3, 9, each three times the last, a red ×.
2. PLUS flipping a switch to the even side above cells 2, 4, 6, a red plus.
3. TIMES shouting beside a cell 3 with a red exclamation mark, a dark clue cell with 6 bursting out, a red ×.
4. PLUS as a painter stepping back from a grid patch filled to the last cell, a green tick, a red ×.
5. DIVIDE tripping down a step and landing between red floor brackets ⌊ ⌋.
6. TIMES confused beside an impossible triangle, a big red ×3, a red Play token crossed out at its feet.
```

Cut it:

```
python3 tools/slice-sheet.py relics_19.png godot/art/relic_scenes 3x3 64x64 128x128 geometer parity_bit factorial completionist floor_function paradox
```
