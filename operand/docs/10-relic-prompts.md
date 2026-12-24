# Relic prompts: the four mascots as magic users (19 sheets of 9)

After cutting new Relic pictures, run `python3 tools/relic-focus.py`: it finds each character so the
game can size it to fill the card, letting only glow and sparks run off the edges.

Every Relic is one of the game's four mascots, PLUS, MINUS, DIVIDE and TIMES
(`docs/art-reference/sign-folk.png`), as a different kind of magic user suggested by its name:
wizards, sorcerers, alchemists, seers, enchanters. The pictures don't show effects.

**Attach `docs/art-reference/sign-folk.png` to every prompt** so ChatGPT keeps the mascots exactly as
drawn. Paste the sheet prompt unchanged, then cut the image with the command under it. The cut
files go to `godot/art/relic_scenes/`.

## Sheet 1 of 19: Unit Vector, Factor, Summand, Subtrahend, Divisor, Doublet, Runner, Stepper, Successor

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷: exactly two dots, one above its bar as its head and one below it, never three) and TIMES (the red ×). Every illustration below is one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. The whole set has a MAGIC theme: each illustration shows the mascot as a different kind of magic user or magical guise (wizards, sorcerers, alchemists, seers, enchanters), with robes, hats, wands, staffs, potions, runes and glowing sparkles; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no grid lines, no frames, no cards, no borders, no labels; magic sparkles and glows stay close around each character.

Each one full of personality and humour (expressive face, clear pose), compact enough to fit inside a circle. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant magical presence. No text and no letters anywhere. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. PLUS as an apprentice wizard in a tiny pointed hat, waving a wand with a single spark.
2. TIMES as a forge-mage in a rune-etched apron, hammering a glowing enchanted anvil.
3. PLUS as a summoner in a hooded robe, a small magic circle glowing at its feet.
4. MINUS as a shadow thief-mage in a dark cloak, vanishing in a puff of smoke.
5. DIVIDE as a spellblade warrior-mage with a glowing rune sword.
6. PLUS as a mirror-mage conjuring a ghostly twin of itself beside it.
7. PLUS as a swift wind-mage with a flowing scarf, trailing magic sparkles.
8. PLUS as a mage climbing a floating staircase of glowing rune stones.
9. PLUS as a young sorcerer prince in a starry cloak and small crown.
```

Cut it:

```
python3 tools/slice-sheet.py --fine relics_01.png godot/art/relic_scenes 3x3 - 104x112 unit factor summand subtrahend divisor doublet triplet double_doublet successor
```

## Sheet 2 of 19: Monotone, Mirror, Sprinter, Strider, Induction, Homogeneous, Half-Line, Negative Balance, Reserve

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷: exactly two dots, one above its bar as its head and one below it, never three) and TIMES (the red ×). Every illustration below is one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. The whole set has a MAGIC theme: each illustration shows the mascot as a different kind of magic user or magical guise (wizards, sorcerers, alchemists, seers, enchanters), with robes, hats, wands, staffs, potions, runes and glowing sparkles; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no grid lines, no frames, no cards, no borders, no labels; magic sparkles and glows stay close around each character.

Each one full of personality and humour (expressive face, clear pose), compact enough to fit inside a circle. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant magical presence. No text and no letters anywhere. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. PLUS as a chanting mage in plain grey robes, a single rune hovering above it.
2. MINUS as an illusionist gazing into an enchanted hand mirror that glows.
3. MINUS as a sea sorcerer in a coral crown holding a glowing trident.
4. DIVIDE as a mage stepping through two glowing portals at once.
5. MINUS as a lightning mage with crackling electricity between its gloves.
6. TIMES as an alchemist lining up identical bubbling potion bottles.
7. DIVIDE as a mage holding a staff that is broken in half, sparks at the break.
8. MINUS as a cursed wizard with empty pockets and a gloomy rain cloud above it.
9. PLUS as a hoarding wizard guarding a treasure chest of glowing scrolls.
```

Cut it:

```
python3 tools/slice-sheet.py --fine relics_02.png godot/art/relic_scenes 3x3 - 104x112 monotone mirror trident bipartite induction homogeneous half_line negative_balance reserve
```

## Sheet 3 of 19: Limit, Octave, Random Variable, Minimum, Entropy, Prime Chip, Set Theory, Patience, Half-Life

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷: exactly two dots, one above its bar as its head and one below it, never three) and TIMES (the red ×). Every illustration below is one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. The whole set has a MAGIC theme: each illustration shows the mascot as a different kind of magic user or magical guise (wizards, sorcerers, alchemists, seers, enchanters), with robes, hats, wands, staffs, potions, runes and glowing sparkles; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no grid lines, no frames, no cards, no borders, no labels; magic sparkles and glows stay close around each character.

Each one full of personality and humour (expressive face, clear pose), compact enough to fit inside a circle. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant magical presence. No text and no letters anywhere. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. MINUS as a weary wizard with a burnt-out wand, its last spark fizzling.
2. TIMES as a bard-mage playing an enchanted lute, music notes glowing.
3. DIVIDE as a chaos mage juggling glowing dice in the air.
4. MINUS as a gnome-sized earth mage in a mushroom hat.
5. DIVIDE as a wild chaos sorcerer with swirling purple magic around its gloves.
6. PLUS as a fortune mage flipping a glowing enchanted coin.
7. PLUS as a circle mage drawing a glowing ring of runes in the air.
8. MINUS as a sage meditating in mid-air, a glowing hourglass floating beside it.
9. DIVIDE as an alchemist holding a half-empty potion glowing green.
```

Cut it:

```
python3 tools/slice-sheet.py --fine relics_03.png godot/art/relic_scenes 3x3 - 104x112 limit octave random_variable minimum entropy prime_chip set_theory patience half_life
```

## Sheet 4 of 19: Even Function, Odd Function, Identity, Dividend, Recurrence, Composite Streak, Accrual, Monotonic, Decay

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷: exactly two dots, one above its bar as its head and one below it, never three) and TIMES (the red ×). Every illustration below is one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. The whole set has a MAGIC theme: each illustration shows the mascot as a different kind of magic user or magical guise (wizards, sorcerers, alchemists, seers, enchanters), with robes, hats, wands, staffs, potions, runes and glowing sparkles; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no grid lines, no frames, no cards, no borders, no labels; magic sparkles and glows stay close around each character.

Each one full of personality and humour (expressive face, clear pose), compact enough to fit inside a circle. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant magical presence. No text and no letters anywhere. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. PLUS as a balance mage holding two glowing orbs in perfect symmetry.
2. MINUS as a snake charmer mage with a glowing serpent curling around it.
3. PLUS as a mage looking at its own glowing reflection in a magic pool.
4. DIVIDE as a treasure wizard splitting a glowing gold coin with a spell.
5. TIMES as a time mage spinning inside a glowing clock-face circle.
6. TIMES as a fire mage with a trail of flames streaking behind it.
7. PLUS as a garden druid growing a glowing coin tree.
8. PLUS as a levitating mage rising higher on a column of light.
9. MINUS as a necromancer in a tattered cloak, a candle melting in its hand.
```

Cut it:

```
python3 tools/slice-sheet.py --fine relics_04.png godot/art/relic_scenes 3x3 - 104x112 even_function odd_function identity dividend recurrence composite_streak accrual monotonic decay
```

## Sheet 5 of 19: Adjacency, Remainder, Sieve, Gradient, Base Case, Assignment, Isotope, Abstention, Perfect Square

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷: exactly two dots, one above its bar as its head and one below it, never three) and TIMES (the red ×). Every illustration below is one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. The whole set has a MAGIC theme: each illustration shows the mascot as a different kind of magic user or magical guise (wizards, sorcerers, alchemists, seers, enchanters), with robes, hats, wands, staffs, potions, runes and glowing sparkles; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no grid lines, no frames, no cards, no borders, no labels; magic sparkles and glows stay close around each character.

Each one full of personality and humour (expressive face, clear pose), compact enough to fit inside a circle. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant magical presence. No text and no letters anywhere. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. PLUS as a friendly hedge witch holding hands with glowing spirit wisps.
2. DIVIDE as a potion brewer scraping the last drops from a cauldron.
3. DIVIDE as an alchemist sifting glowing gemstones through an enchanted sieve.
4. PLUS as a sky mage riding a flying broom up into the clouds.
5. PLUS as an earth golem-mage holding up a floating stone pillar.
6. DIVIDE as a magic-school headmaster with a long beard and a scroll of tasks.
7. TIMES as a glowing arcane being crackling with radioactive green magic.
8. MINUS as a hermit mage refusing a glowing scroll with a raised glove.
9. TIMES as a rune mage standing on a glowing square magic seal.
```

Cut it:

```
python3 tools/slice-sheet.py --fine relics_05.png godot/art/relic_scenes 3x3 - 104x112 adjacency remainder sieve gradient base_case assignment isotope abstention perfect_square
```

## Sheet 6 of 19: Population, First Prime, Pending Primes, Rebate, Conjecture, Practitioner, Capacity, Scratchpad, Annuity

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷: exactly two dots, one above its bar as its head and one below it, never three) and TIMES (the red ×). Every illustration below is one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. The whole set has a MAGIC theme: each illustration shows the mascot as a different kind of magic user or magical guise (wizards, sorcerers, alchemists, seers, enchanters), with robes, hats, wands, staffs, potions, runes and glowing sparkles; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no grid lines, no frames, no cards, no borders, no labels; magic sparkles and glows stay close around each character.

Each one full of personality and humour (expressive face, clear pose), compact enough to fit inside a circle. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant magical presence. No text and no letters anywhere. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. PLUS as a summoner surrounded by tiny friendly familiar spirits.
2. TIMES as an archmage wearing a golden laurel crown, holding a trophy staff.
3. DIVIDE as a sleight-of-hand mage hiding glowing cards up its sleeve.
4. MINUS as a potion shopkeeper handing back a glowing coin over the counter.
5. DIVIDE as a dreaming oracle mage, a glowing question mark above its head.
6. PLUS as a busy apprentice surrounded by wands, spellbooks and tools.
7. PLUS as a mage with an enchanted bottomless bag spilling scrolls.
8. PLUS as a student wizard scribbling spells in a notebook with a quill.
9. PLUS as an owl-post mage delivering a glowing letter.
```

Cut it:

```
python3 tools/slice-sheet.py --fine relics_06.png godot/art/relic_scenes 3x3 - 104x112 population first_prime held_primes rebate conjecture practitioner capacity scratchpad annuity
```

## Sheet 7 of 19: Depreciation, Squares, Prime Mult, Gilt Edge, Valuation, Leading Digit, Eight Pending, Null Set, Tolerance

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷: exactly two dots, one above its bar as its head and one below it, never three) and TIMES (the red ×). Every illustration below is one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. The whole set has a MAGIC theme: each illustration shows the mascot as a different kind of magic user or magical guise (wizards, sorcerers, alchemists, seers, enchanters), with robes, hats, wands, staffs, potions, runes and glowing sparkles; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no grid lines, no frames, no cards, no borders, no labels; magic sparkles and glows stay close around each character.

Each one full of personality and humour (expressive face, clear pose), compact enough to fit inside a circle. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant magical presence. No text and no letters anywhere. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. MINUS as a wizard whose robes and hat are slowly fading to grey.
2. TIMES as a chess-board battle mage moving enchanted pieces with its wand.
3. PLUS as a gem mage with glowing crystals orbiting it.
4. PLUS as a spellbook keeper holding a gold-edged grimoire.
5. DIVIDE as an enchanted-artifact appraiser with a glowing monocle.
6. TIMES as an expedition mage planting a glowing rune banner.
7. PLUS as a seer gazing into a glowing crystal ball.
8. TIMES as a void mage, a dark empty swirl in its open glove.
9. DIVIDE as a laid-back druid lounging on a floating leaf.
```

Cut it:

```
python3 tools/slice-sheet.py --fine relics_07.png godot/art/relic_scenes 3x3 - 104x112 depreciation squares prime_mult gilt_edge valuation leading_digit eight_held null_set tolerance_mod
```

## Sheet 8 of 19: Echo, Absorption, Zero Generator, Modulo Six, Final Term, Fibonacci, Alloy, Small Numbers, Pseudoprime

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷: exactly two dots, one above its bar as its head and one below it, never three) and TIMES (the red ×). Every illustration below is one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. The whole set has a MAGIC theme: each illustration shows the mascot as a different kind of magic user or magical guise (wizards, sorcerers, alchemists, seers, enchanters), with robes, hats, wands, staffs, potions, runes and glowing sparkles; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no grid lines, no frames, no cards, no borders, no labels; magic sparkles and glows stay close around each character.

Each one full of personality and humour (expressive face, clear pose), compact enough to fit inside a circle. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant magical presence. No text and no letters anywhere. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. TIMES as a sound mage whose shout ripples out in glowing rings.
2. MINUS as a dark mage pulling glowing energy into a swirling vortex.
3. MINUS as a mage-engineer cranking a glowing arcane machine.
4. TIMES as a dice-rolling oracle with a glowing six-sided die.
5. TIMES as a battle mage raising its staff in a final victory pose.
6. PLUS as a nature mage with a glowing spiral seashell staff.
7. TIMES as an alchemist fusing glowing metals in a crucible.
8. TIMES as a pixie mage with tiny glittering wings.
9. DIVIDE as a shapeshifter mage in the middle of a disguise spell.
```

Cut it:

```
python3 tools/slice-sheet.py --fine relics_08.png godot/art/relic_scenes 3x3 - 104x112 echo absorption zero_generator modulo_six final_term fibonacci alloy small_numbers pseudoprime
```

## Sheet 9 of 19: Orbit, Trade-off, Chalkboard, Perfect Number, Astrolabe, Increment, Recurrence Relation, Divergence, Spectrum Reading

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷: exactly two dots, one above its bar as its head and one below it, never three) and TIMES (the red ×). Every illustration below is one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. The whole set has a MAGIC theme: each illustration shows the mascot as a different kind of magic user or magical guise (wizards, sorcerers, alchemists, seers, enchanters), with robes, hats, wands, staffs, potions, runes and glowing sparkles; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no grid lines, no frames, no cards, no borders, no labels; magic sparkles and glows stay close around each character.

Each one full of personality and humour (expressive face, clear pose), compact enough to fit inside a circle. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant magical presence. No text and no letters anywhere. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. PLUS as a star mage with a small planet orbiting its pointed hat.
2. MINUS as a mystic merchant weighing glowing orbs on a magic scale.
3. TIMES as a magic professor chalking glowing runes on a blackboard.
4. PLUS as a crowned enchantress with a sparkling sceptre.
5. TIMES as an astrologer mage holding a glowing brass astrolabe.
6. PLUS as a growth mage making a glowing sprout grow taller.
7. TIMES as a loop mage spinning a glowing ouroboros ring.
8. DIVIDE as a mage splitting a beam of light into three paths.
9. DIVIDE as a light mage holding a glowing prism casting a rainbow.
```

Cut it:

```
python3 tools/slice-sheet.py --fine relics_09.png godot/art/relic_scenes 3x3 - 104x112 orbit trade_off chalkboard perfect_number astrolabe increment recurrence_relation divergence spectrum_reading
```

## Sheet 10 of 19: Step Skip, Replication, Nines, Escape Velocity, Gilding, Counterexample, Appreciation, Shrinking Bound, Deficit

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷: exactly two dots, one above its bar as its head and one below it, never three) and TIMES (the red ×). Every illustration below is one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. The whole set has a MAGIC theme: each illustration shows the mascot as a different kind of magic user or magical guise (wizards, sorcerers, alchemists, seers, enchanters), with robes, hats, wands, staffs, potions, runes and glowing sparkles; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no grid lines, no frames, no cards, no borders, no labels; magic sparkles and glows stay close around each character.

Each one full of personality and humour (expressive face, clear pose), compact enough to fit inside a circle. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant magical presence. No text and no letters anywhere. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. MINUS as a blink mage teleporting mid-jump, a sparkle where it was.
2. TIMES as a clone mage beside a shimmering copy of itself.
3. MINUS as a dungeon-keeper mage with a ring of glowing keys.
4. PLUS as a sky mage blasting off on a rocket-powered broomstick.
5. PLUS as a gold-enchanter touching a stone that turns to gold.
6. MINUS as a spell-breaker mage shattering a glowing magic seal.
7. PLUS as a collector mage admiring a glowing artifact on a pedestal.
8. MINUS as a mage casting a shrinking spell on its own hat.
9. MINUS as a mage with a cracked, empty mana flask.
```

Cut it:

```
python3 tools/slice-sheet.py --fine relics_10.png godot/art/relic_scenes 3x3 - 104x112 step_skip replication nines escape_velocity gilding counterexample appreciation shrinking_bound deficit
```

## Sheet 11 of 19: Exponential Growth, Zero Sum, Law of Large Numbers, Capital Rules, Doubling, Exchange, Iteration, Second Step, Diminishing Returns

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷: exactly two dots, one above its bar as its head and one below it, never three) and TIMES (the red ×). Every illustration below is one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. The whole set has a MAGIC theme: each illustration shows the mascot as a different kind of magic user or magical guise (wizards, sorcerers, alchemists, seers, enchanters), with robes, hats, wands, staffs, potions, runes and glowing sparkles; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no grid lines, no frames, no cards, no borders, no labels; magic sparkles and glows stay close around each character.

Each one full of personality and humour (expressive face, clear pose), compact enough to fit inside a circle. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant magical presence. No text and no letters anywhere. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. TIMES as a druid beside a magic beanstalk shooting up.
2. MINUS as a balance mage holding a glowing yin-yang orb.
3. DIVIDE as a crowd of tiny summoned spirits forming a hill, DIVIDE on top conducting them.
4. PLUS as a treasure-vault wizard beside a heap of glowing gold.
5. TIMES as a duplication mage splitting into two with a flash.
6. DIVIDE as a trader mage swapping two glowing orbs between its gloves.
7. PLUS as a mage spinning a glowing spell wheel round and round.
8. PLUS as a cobbler mage enchanting a pair of flying boots.
9. TIMES as a sleepy mage whose wand drips weak, fading sparks.
```

Cut it:

```
python3 tools/slice-sheet.py --fine relics_11.png godot/art/relic_scenes 3x3 - 104x112 exponential_growth zero_sum law_large_numbers capital doubling exchange iteration second_pair diminishing_returns
```

## Sheet 12 of 19: Fizz, Residue Class, Approximation, Last Term, Prime Echo, Breadth, Proof Certificate, Smear, Retrospect

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷: exactly two dots, one above its bar as its head and one below it, never three) and TIMES (the red ×). Every illustration below is one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. The whole set has a MAGIC theme: each illustration shows the mascot as a different kind of magic user or magical guise (wizards, sorcerers, alchemists, seers, enchanters), with robes, hats, wands, staffs, potions, runes and glowing sparkles; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no grid lines, no frames, no cards, no borders, no labels; magic sparkles and glows stay close around each character.

Each one full of personality and humour (expressive face, clear pose), compact enough to fit inside a circle. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant magical presence. No text and no letters anywhere. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. TIMES as a potion brewer whose bubbling flask fizzes over.
2. DIVIDE as a sorting-hat-style mage sorting glowing orbs into three bowls.
3. MINUS as a mage caught mid-fall by a floating magic cushion.
4. TIMES as a mage graduating from magic school in a cap and gown.
5. TIMES as a cave mage whose spell echoes as glowing rings.
6. MINUS as a scarecrow mage with arms wide, crows made of shadow around it.
7. DIVIDE as a scribe mage stamping a glowing wax seal on a scroll.
8. PLUS and TIMES as two mages whose spells collide in a colourful splash.
9. MINUS as an old chronomancer looking back through a glowing time portal.
```

Cut it:

```
python3 tools/slice-sheet.py --fine relics_12.png godot/art/relic_scenes 3x3 - 104x112 fizz residue_class approximation last_term prime_echo breadth proof_certificate smear retrospect
```

## Sheet 13 of 19: Rough Product, Plus Stone, Minus Arrow, Obelus, Shard Count, Duplicate, Polynomial, Draft Paper, Loaded Die

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷: exactly two dots, one above its bar as its head and one below it, never three) and TIMES (the red ×). Every illustration below is one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. The whole set has a MAGIC theme: each illustration shows the mascot as a different kind of magic user or magical guise (wizards, sorcerers, alchemists, seers, enchanters), with robes, hats, wands, staffs, potions, runes and glowing sparkles; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no grid lines, no frames, no cards, no borders, no labels; magic sparkles and glows stay close around each character.

Each one full of personality and humour (expressive face, clear pose), compact enough to fit inside a circle. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant magical presence. No text and no letters anywhere. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. TIMES as a stone golem mage with glowing runes in its cracks.
2. PLUS as a ruby idol glowing on an ancient altar.
3. MINUS as a ranger mage drawing a bow with a glowing magic arrow.
4. DIVIDE as an ancient pyramid sorcerer with a glowing ankh staff.
5. TIMES as a crystal mage covered in glittering shards.
6. DIVIDE as a mirror twin mage facing its identical double.
7. PLUS, MINUS and TIMES as a trio of wizards casting a spell together.
8. MINUS as a spell-writer surrounded by crumpled scrolls.
9. DIVIDE as a trickster mage secretly enchanting a die.
```

Cut it:

```
python3 tools/slice-sheet.py --fine relics_13.png godot/art/relic_scenes 3x3 - 104x112 rough_product plus_stone minus_arrow obelus shard_count duplicate_mod polynomial draft_paper loaded_die
```

## Sheet 14 of 19: Target Digit, Mixed Pair, Exploit, Survey, Toolsmith, Stargazer, Bootstrap, Absorb Coating, Replicator

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷: exactly two dots, one above its bar as its head and one below it, never three) and TIMES (the red ×). Every illustration below is one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. The whole set has a MAGIC theme: each illustration shows the mascot as a different kind of magic user or magical guise (wizards, sorcerers, alchemists, seers, enchanters), with robes, hats, wands, staffs, potions, runes and glowing sparkles; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no grid lines, no frames, no cards, no borders, no labels; magic sparkles and glows stay close around each character.

Each one full of personality and humour (expressive face, clear pose), compact enough to fit inside a circle. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant magical presence. No text and no letters anywhere. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. TIMES as an arcane archer aiming a glowing arrow.
2. DIVIDE and PLUS as two mages dancing in a swirl of sparkles.
3. MINUS as a rogue mage picking a glowing magic lock.
4. DIVIDE as a star-mapping mage with a glowing telescope.
5. PLUS as an enchanted-tool smith forging a glowing wrench.
6. PLUS as a dreamy stargazing mage in a starry nightcap.
7. PLUS as a mage pulling on magic seven-league boots.
8. MINUS as a mage absorbing glowing paint from the air into its gloves.
9. TIMES as an arcane automaton with a glowing core.
```

Cut it:

```
python3 tools/slice-sheet.py --fine relics_14.png godot/art/relic_scenes 3x3 - 104x112 target_digit mixed_pair exploit survey toolsmith stargazer bootstrap absorb_coating replicator
```

## Sheet 15 of 19: Poverty Line, Nine Pending, Variance, Collection, Ancient Operator, Liquidity, Composition (f∘g), Smallest Prime, Seventh Erasure

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷: exactly two dots, one above its bar as its head and one below it, never three) and TIMES (the red ×). Every illustration below is one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. The whole set has a MAGIC theme: each illustration shows the mascot as a different kind of magic user or magical guise (wizards, sorcerers, alchemists, seers, enchanters), with robes, hats, wands, staffs, potions, runes and glowing sparkles; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no grid lines, no frames, no cards, no borders, no labels; magic sparkles and glows stay close around each character.

Each one full of personality and humour (expressive face, clear pose), compact enough to fit inside a circle. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant magical presence. No text and no letters anywhere. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. MINUS as a wandering hedge mage with a patched robe and a single glowing coin.
2. TIMES as a sorcerer king on a floating throne with a crystal sceptre.
3. DIVIDE as a storm mage surfing a wild magical wave.
4. TIMES as a curator mage beside a shelf of glowing magic relics.
5. TIMES as a rune archaeologist uncovering a glowing stone tablet.
6. MINUS as a water mage pouring a stream of glowing liquid from its gloves.
7. DIVIDE as a composer mage conducting floating glowing notes.
8. PLUS as a tiny brave knight-mage with a glowing toothpick sword.
9. MINUS as a mage erasing a glowing rune with a sponge.
```

Cut it:

```
python3 tools/slice-sheet.py --fine relics_15.png godot/art/relic_scenes 3x3 - 104x112 poverty_line nine_held variance collection ancient_operator liquidity composition smallest_prime seventh
```

## Sheet 16 of 19: Duality, Trinity, Tetrad, Order, Uniformity, Leverage, Invariant, Recursion, Qualification

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷: exactly two dots, one above its bar as its head and one below it, never three) and TIMES (the red ×). Every illustration below is one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. The whole set has a MAGIC theme: each illustration shows the mascot as a different kind of magic user or magical guise (wizards, sorcerers, alchemists, seers, enchanters), with robes, hats, wands, staffs, potions, runes and glowing sparkles; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no grid lines, no frames, no cards, no borders, no labels; magic sparkles and glows stay close around each character.

Each one full of personality and humour (expressive face, clear pose), compact enough to fit inside a circle. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant magical presence. No text and no letters anywhere. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. DIVIDE as a light-and-shadow mage, half glowing and half dark.
2. TIMES as a mage with three glowing orbs circling its head.
3. TIMES as four nested magic boxes, the smallest holding TIMES.
4. TIMES as a commanding battle mage leading glowing spirit soldiers.
5. MINUS as a mage in a uniform robe marching with an identical staff.
6. MINUS as a mage levitating a huge boulder with one glove.
7. DIVIDE as a meditating stone-statue mage, unmoving, a bird on its head.
8. DIVIDE as a mage holding a magic mirror that shows itself holding a mirror.
9. TIMES as a magic-school examiner with a glowing seal and a scroll.
```

Cut it:

```
python3 tools/slice-sheet.py --fine relics_16.png godot/art/relic_scenes 3x3 - 104x112 duality trinity tetrad order uniformity leverage invariant recursion qualification
```

## Sheet 17 of 19: Proof by Contradiction, Eratosthenes, Gauss, Euler, Hilbert, Cantor, The Calculator, The Multiplier, The Repeater

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷: exactly two dots, one above its bar as its head and one below it, never three) and TIMES (the red ×). Every illustration below is one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. The whole set has a MAGIC theme: each illustration shows the mascot as a different kind of magic user or magical guise (wizards, sorcerers, alchemists, seers, enchanters), with robes, hats, wands, staffs, potions, runes and glowing sparkles; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no grid lines, no frames, no cards, no borders, no labels; magic sparkles and glows stay close around each character.

Each one full of personality and humour (expressive face, clear pose), compact enough to fit inside a circle. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant magical presence. No text and no letters anywhere. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. MINUS as a lightning mage casting a bolt that splits a glowing rune.
2. LEGENDARY: DIVIDE as an ancient archmage in a gold-trimmed toga and laurel crown, holding a glowing sieve of stars.
3. LEGENDARY: TIMES as a regal archmage prince in a gold-trimmed robe and crown, a golden curve of light above it.
4. LEGENDARY: MINUS as a grand candlelit archmage in a gold-trimmed robe, a glowing spiral rune in its gloves.
5. LEGENDARY: MINUS as a grand gatekeeper archmage in a gold-trimmed coat, an endless row of glowing doors behind it.
6. LEGENDARY: DIVIDE as a grand archmage in a gold-trimmed gown, a glowing infinity sigil above it.
7. PLUS as an artificer mage with a glowing clockwork counting device.
8. TIMES as a mage multiplying glowing orbs from one to many.
9. TIMES as a parrot-familiar mage, a glowing parrot on its shoulder.
```

Cut it:

```
python3 tools/slice-sheet.py --fine relics_17.png godot/art/relic_scenes 3x3 - 104x112 contradiction eratosthenes gauss euler hilbert cantor calculator multiplier repeater
```

## Sheet 18 of 19: The Purist, The Mathematician, Prime Hunter, Cross Product, Exact Change, Large Target, Small Target, Ladder, Arithmetician

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷: exactly two dots, one above its bar as its head and one below it, never three) and TIMES (the red ×). Every illustration below is one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. The whole set has a MAGIC theme: each illustration shows the mascot as a different kind of magic user or magical guise (wizards, sorcerers, alchemists, seers, enchanters), with robes, hats, wands, staffs, potions, runes and glowing sparkles; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no grid lines, no frames, no cards, no borders, no labels; magic sparkles and glows stay close around each character.

Each one full of personality and humour (expressive face, clear pose), compact enough to fit inside a circle. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant magical presence. No text and no letters anywhere. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. PLUS as a white-robed high priest with a glowing holy staff.
2. DIVIDE as a scholar mage with a glowing abacus.
3. DIVIDE as a monster-hunter mage with a glowing lantern and net.
4. TIMES as a crossroads mage at a glowing X-shaped rune.
5. PLUS as a coin-counting mage stacking glowing coins.
6. PLUS as a giant-slayer mage aiming at a huge glowing target.
7. TIMES as a sharpshooter mage squinting through a magic monocle.
8. PLUS as a mage climbing a glowing ladder of light.
9. PLUS as a merchant mage counting on a glowing abacus.
```

Cut it:

```
python3 tools/slice-sheet.py --fine relics_18.png godot/art/relic_scenes 3x3 - 104x112 purist mathematician prime_hunter cross_product exact_change large_target small_target palindromist arithmetician
```

## Sheet 19 of 19: Geometer, Parity Bit, Factorial, Completionist, Floor Function, Paradox

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷: exactly two dots, one above its bar as its head and one below it, never three) and TIMES (the red ×). Every illustration below is one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. The whole set has a MAGIC theme: each illustration shows the mascot as a different kind of magic user or magical guise (wizards, sorcerers, alchemists, seers, enchanters), with robes, hats, wands, staffs, potions, runes and glowing sparkles; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 6 separate character illustrations in a grid of 3 columns and 3 rows; the last 3 cells stay empty and transparent. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no grid lines, no frames, no cards, no borders, no labels; magic sparkles and glows stay close around each character.

Each one full of personality and humour (expressive face, clear pose), compact enough to fit inside a circle. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant magical presence. No text and no letters anywhere. Do not number the illustrations.

The 6 illustrations, in reading order (left to right, top row first):
1. TIMES as an architect mage drawing glowing circles with a compass.
2. PLUS as an artificer flipping a glowing rune switch.
3. TIMES as an excited mage casting a burst of exploding sparks.
4. PLUS as a mage placing the last glowing gem into a crown.
5. DIVIDE as a clumsy mage slipping on a puddle of spilled potion.
6. TIMES as a time wizard tangled in glowing clock hands.
```

Cut it:

```
python3 tools/slice-sheet.py --fine relics_19.png godot/art/relic_scenes 3x3 - 104x112 geometer parity_bit factorial completionist floor_function paradox
```

## Redo sheets

The 23 Relics that came out wrong or duplicated are regenerated with the full prompts in `docs/relic-redo-prompts.txt` (sheets A and B are 3×3, sheet C is one row of 5).
