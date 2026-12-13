# Relic prompts: the four mascots in many guises (19 sheets of 9)

Every Relic is one of the game's four mascots, PLUS, MINUS, DIVIDE and TIMES
(`docs/art-reference/sign-folk.png`), in a different costume or theme suggested by its name, the way
a joker deck shows the same jester in many guises. The pictures don't show effects.

**Attach `docs/art-reference/sign-folk.png` to every prompt** so ChatGPT keeps the mascots exactly as
drawn. Paste the sheet prompt unchanged, then cut the image with the command under it. The cut
files go to `godot/art/relic_scenes/`.

## Sheet 1 of 19: Unit Vector, Factor, Summand, Subtrahend, Divisor, Doublet, Runner, Stepper, Successor

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷, whose top dot is its head) and TIMES (the red ×). Every illustration below is one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. Like a deck of collectible cards that always shows the same character in a different guise, each illustration dresses the mascot in a new costume and theme; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

Each one full of personality and humour (expressive face, clear pose), compact enough to fit inside a circle. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence. No text and no letters anywhere. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. PLUS as a superhero in a tiny cape with an arrow emblem, striking a heroic pose.
2. TIMES as a burly blacksmith in a leather apron, hammer over its shoulder.
3. PLUS as a construction worker in a yellow hard hat, holding a trowel.
4. MINUS as a sneaky cat burglar in a black eye mask, tiptoeing with a sack.
5. DIVIDE as a samurai in armour with a headband, katana drawn.
6. PLUS as a circus juggler in a striped vest, juggling two balls.
7. PLUS as a marathon runner in a sweatband and running vest, mid-stride.
8. PLUS as a mountain hiker with a backpack and walking stick.
9. PLUS as a royal heir in a small crown and velvet robe, waving.
```

Cut it:

```
python3 tools/slice-sheet.py relics_01.png godot/art/relic_scenes 3x3 64x64 128x128 unit factor summand subtrahend divisor doublet triplet double_doublet successor
```

## Sheet 2 of 19: Monotone, Mirror, Sprinter, Strider, Induction, Homogeneous, Half-Line, Negative Balance, Reserve

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷, whose top dot is its head) and TIMES (the red ×). Every illustration below is one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. Like a deck of collectible cards that always shows the same character in a different guise, each illustration dresses the mascot in a new costume and theme; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

Each one full of personality and humour (expressive face, clear pose), compact enough to fit inside a circle. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence. No text and no letters anywhere. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. PLUS as a bored opera singer in a tuxedo, singing one long note.
2. MINUS as a vain movie star in sunglasses, admiring itself in a hand mirror.
3. MINUS as a sea king with a crown and a three-pronged trident.
4. DIVIDE as a stilt-walking street performer in a striped costume.
5. MINUS as an electrician with a tool belt and a coil of wire.
6. TIMES as a milkman with a crate of identical milk bottles.
7. DIVIDE as a carpenter with a pencil behind its ear and a folding ruler.
8. MINUS as a broke gambler with empty pockets turned out and a patched hat.
9. PLUS as a park ranger in a wide-brimmed hat with binoculars.
```

Cut it:

```
python3 tools/slice-sheet.py relics_02.png godot/art/relic_scenes 3x3 64x64 128x128 monotone mirror trident bipartite induction homogeneous half_line negative_balance reserve
```

## Sheet 3 of 19: Limit, Octave, Random Variable, Minimum, Entropy, Prime Chip, Set Theory, Patience, Half-Life

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷, whose top dot is its head) and TIMES (the red ×). Every illustration below is one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. Like a deck of collectible cards that always shows the same character in a different guise, each illustration dresses the mascot in a new costume and theme; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

Each one full of personality and humour (expressive face, clear pose), compact enough to fit inside a circle. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence. No text and no letters anywhere. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. MINUS as a traffic police officer holding up a stop paddle.
2. TIMES as a concert pianist in tails, playing a tiny piano.
3. DIVIDE as a fortune-wheel game show host in a sparkly jacket.
4. MINUS as a coal miner with a headlamp helmet and a pickaxe.
5. DIVIDE as a mad scientist with wild white hair and a bubbling flask.
6. PLUS as a casino dealer in a waistcoat and visor, flipping a poker chip.
7. PLUS as a ringmaster in a red coat and top hat, cracking a whip.
8. MINUS as a meditating monk in orange robes, sitting cross-legged.
9. DIVIDE as a scientist in a hazmat suit with a glowing green vial.
```

Cut it:

```
python3 tools/slice-sheet.py relics_03.png godot/art/relic_scenes 3x3 64x64 128x128 limit octave random_variable minimum entropy prime_chip set_theory patience half_life
```

## Sheet 4 of 19: Even Function, Odd Function, Identity, Dividend, Recurrence, Composite Streak, Accrual, Monotonic, Decay

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷, whose top dot is its head) and TIMES (the red ×). Every illustration below is one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. Like a deck of collectible cards that always shows the same character in a different guise, each illustration dresses the mascot in a new costume and theme; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

Each one full of personality and humour (expressive face, clear pose), compact enough to fit inside a circle. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence. No text and no letters anywhere. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. PLUS as a ballet dancer in a tutu, perfectly balanced on one foot.
2. MINUS as a mime with a painted face and striped shirt, trapped in an invisible box.
3. PLUS as a secret agent in a trench coat flashing an ID badge.
4. DIVIDE as a rich tycoon in a top hat and monocle, holding a money bag.
5. TIMES as a hamster-wheel runner in a tracksuit, endlessly jogging.
6. TIMES as a skateboarder in a cap, doing a kickflip with a flame trail.
7. PLUS as a farmer in overalls and a straw hat, holding a watering can.
8. PLUS as a mountain climber with ropes and a flag, reaching a summit.
9. MINUS as a spooky zombie with ragged clothes and arms out.
```

Cut it:

```
python3 tools/slice-sheet.py relics_04.png godot/art/relic_scenes 3x3 64x64 128x128 even_function odd_function identity dividend recurrence composite_streak accrual monotonic decay
```

## Sheet 5 of 19: Adjacency, Remainder, Sieve, Gradient, Base Case, Assignment, Isotope, Abstention, Perfect Square

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷, whose top dot is its head) and TIMES (the red ×). Every illustration below is one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. Like a deck of collectible cards that always shows the same character in a different guise, each illustration dresses the mascot in a new costume and theme; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

Each one full of personality and humour (expressive face, clear pose), compact enough to fit inside a circle. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence. No text and no letters anywhere. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. PLUS as a friendly neighbour in a cardigan, waving over a picket fence.
2. DIVIDE as a leftovers chef in a white hat, holding a doggy bag.
3. DIVIDE as a gold prospector with a beard, panning in a river.
4. PLUS as a skier in goggles and a bobble hat, zooming downhill.
5. PLUS as a sumo wrestler in a belt, stomping firmly.
6. DIVIDE as a strict teacher with glasses and a pointer stick.
7. TIMES as a glowing radioactive superhero in a green suit.
8. MINUS as a polite butler in white gloves, bowing and declining.
9. TIMES as a square dancer in a cowboy hat and checked shirt.
```

Cut it:

```
python3 tools/slice-sheet.py relics_05.png godot/art/relic_scenes 3x3 64x64 128x128 adjacency remainder sieve gradient base_case assignment isotope abstention perfect_square
```

## Sheet 6 of 19: Population, First Prime, Pending Primes, Rebate, Conjecture, Practitioner, Capacity, Scratchpad, Annuity

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷, whose top dot is its head) and TIMES (the red ×). Every illustration below is one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. Like a deck of collectible cards that always shows the same character in a different guise, each illustration dresses the mascot in a new costume and theme; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

Each one full of personality and humour (expressive face, clear pose), compact enough to fit inside a circle. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence. No text and no letters anywhere. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. PLUS as a mayor with a sash, cutting a ribbon with big scissors.
2. TIMES as a gold-medal champion on a podium, arms raised.
3. DIVIDE as a stage magician in a cape, a rabbit peeking from its hat.
4. MINUS as a shop cashier with a name tag, handing back change.
5. DIVIDE as a philosopher in a toga, chin on its glove, thinking.
6. PLUS as a mechanic in greasy overalls with a wrench.
7. PLUS as a delivery driver in a cap, carrying a stack of boxes.
8. PLUS as a student with a backpack and a pencil behind its ear.
9. PLUS as a postman in a blue uniform with a mail bag.
```

Cut it:

```
python3 tools/slice-sheet.py relics_06.png godot/art/relic_scenes 3x3 64x64 128x128 population first_prime held_primes rebate conjecture practitioner capacity scratchpad annuity
```

## Sheet 7 of 19: Depreciation, Squares, Prime Mult, Gilt Edge, Valuation, Leading Digit, Eight Pending, Null Set, Tolerance

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷, whose top dot is its head) and TIMES (the red ×). Every illustration below is one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. Like a deck of collectible cards that always shows the same character in a different guise, each illustration dresses the mascot in a new costume and theme; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

Each one full of personality and humour (expressive face, clear pose), compact enough to fit inside a circle. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence. No text and no letters anywhere. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. MINUS as a used-car salesman in a loud checked suit.
2. TIMES as a chess player in a sweater vest, moving a knight.
3. PLUS as a jeweller with a loupe, holding up a sparkling gem.
4. PLUS as a librarian in a cardigan holding a gold-edged book.
5. DIVIDE as an art auctioneer with a gavel at a podium.
6. TIMES as an orchestra conductor in tails, baton raised.
7. PLUS as a fortune teller in a headscarf with a crystal ball.
8. TIMES as a ghost under a white bedsheet, only its sneakers showing.
9. DIVIDE as a relaxed beach lifeguard in shades with a whistle.
```

Cut it:

```
python3 tools/slice-sheet.py relics_07.png godot/art/relic_scenes 3x3 64x64 128x128 depreciation squares prime_mult gilt_edge valuation leading_digit eight_held null_set tolerance_mod
```

## Sheet 8 of 19: Echo, Absorption, Zero Generator, Modulo Six, Final Term, Fibonacci, Alloy, Small Numbers, Pseudoprime

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷, whose top dot is its head) and TIMES (the red ×). Every illustration below is one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. Like a deck of collectible cards that always shows the same character in a different guise, each illustration dresses the mascot in a new costume and theme; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

Each one full of personality and humour (expressive face, clear pose), compact enough to fit inside a circle. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence. No text and no letters anywhere. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. TIMES as a yodeller in lederhosen, shouting from a mountain.
2. MINUS as a sponge-costumed cleaner with a mop and bucket.
3. MINUS as a factory worker in a hard hat pulling a big lever.
4. TIMES as a clockmaker with magnifying spectacles holding a pocket watch.
5. TIMES as a race car driver in a helmet waving a chequered flag.
6. PLUS as an Italian renaissance scholar in a velvet cap with a scroll.
7. TIMES as a welder in a welding mask, sparks flying.
8. TIMES as a kindergarten teacher holding a box of crayons.
9. DIVIDE as a spy in a fake moustache and glasses.
```

Cut it:

```
python3 tools/slice-sheet.py relics_08.png godot/art/relic_scenes 3x3 64x64 128x128 echo absorption zero_generator modulo_six final_term fibonacci alloy small_numbers pseudoprime
```

## Sheet 9 of 19: Orbit, Trade-off, Chalkboard, Perfect Number, Astrolabe, Increment, Recurrence Relation, Divergence, Spectrum Reading

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷, whose top dot is its head) and TIMES (the red ×). Every illustration below is one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. Like a deck of collectible cards that always shows the same character in a different guise, each illustration dresses the mascot in a new costume and theme; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

Each one full of personality and humour (expressive face, clear pose), compact enough to fit inside a circle. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence. No text and no letters anywhere. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. PLUS as an astronaut in a space suit with a fishbowl helmet.
2. MINUS as a market trader at a fruit stall with a scale.
3. TIMES as a professor in a tweed jacket with chalk dust on its gloves.
4. PLUS as a pageant winner with a tiara and sash.
5. TIMES as an old sea navigator in a tricorn hat with a brass sextant.
6. PLUS as a gym bodybuilder lifting a small dumbbell.
7. TIMES as a DJ with headphones spinning a record on loop.
8. DIVIDE as a hiker at a crossroads signpost, scratching its head.
9. DIVIDE as a painter with a beret and a rainbow palette.
```

Cut it:

```
python3 tools/slice-sheet.py relics_09.png godot/art/relic_scenes 3x3 64x64 128x128 orbit trade_off chalkboard perfect_number astrolabe increment recurrence_relation divergence spectrum_reading
```

## Sheet 10 of 19: Step Skip, Replication, Nines, Escape Velocity, Gilding, Counterexample, Appreciation, Shrinking Bound, Deficit

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷, whose top dot is its head) and TIMES (the red ×). Every illustration below is one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. Like a deck of collectible cards that always shows the same character in a different guise, each illustration dresses the mascot in a new costume and theme; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

Each one full of personality and humour (expressive face, clear pose), compact enough to fit inside a circle. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence. No text and no letters anywhere. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. MINUS as a hopscotch kid in a cap, mid-hop.
2. TIMES as a scientist cloning itself in a glass tube.
3. MINUS as a prison guard in a peaked cap with a ring of keys.
4. PLUS as a rocket pilot in goggles and a scarf, riding a small rocket.
5. PLUS as a royal painter in a smock with a gold paint brush.
6. MINUS as a defence lawyer in a suit, pointing an objecting finger.
7. PLUS as an art lover in a museum, admiring a painting with a monocle.
8. MINUS as a nervous inventor holding a shrink-ray gun.
9. MINUS as a worried accountant with a calculator and a red ledger.
```

Cut it:

```
python3 tools/slice-sheet.py relics_10.png godot/art/relic_scenes 3x3 64x64 128x128 step_skip replication nines escape_velocity gilding counterexample appreciation shrinking_bound deficit
```

## Sheet 11 of 19: Exponential Growth, Zero Sum, Law of Large Numbers, Capital Rules, Doubling, Exchange, Iteration, Second Step, Diminishing Returns

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷, whose top dot is its head) and TIMES (the red ×). Every illustration below is one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. Like a deck of collectible cards that always shows the same character in a different guise, each illustration dresses the mascot in a new costume and theme; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

Each one full of personality and humour (expressive face, clear pose), compact enough to fit inside a circle. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence. No text and no letters anywhere. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. TIMES as a gardener beside a giant beanstalk, watering can in hand.
2. MINUS as a tightrope walker holding a balancing pole.
3. DIVIDE as a crowd surveyor with a clipboard and a megaphone.
4. PLUS as a banker in a pinstripe suit standing by a vault door.
5. TIMES as a stage magician pulling a twin out of a hat.
6. DIVIDE as a currency trader in a green visor with two phones.
7. PLUS as a looping roller-skater in knee pads and a helmet.
8. PLUS as a cobbler holding up a second pair of shoes.
9. TIMES as a tired office worker slumped over a coffee mug.
```

Cut it:

```
python3 tools/slice-sheet.py relics_11.png godot/art/relic_scenes 3x3 64x64 128x128 exponential_growth zero_sum law_large_numbers capital doubling exchange iteration second_pair diminishing_returns
```

## Sheet 12 of 19: Fizz, Residue Class, Approximation, Last Term, Prime Echo, Breadth, Proof Certificate, Smear, Retrospect

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷, whose top dot is its head) and TIMES (the red ×). Every illustration below is one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. Like a deck of collectible cards that always shows the same character in a different guise, each illustration dresses the mascot in a new costume and theme; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

Each one full of personality and humour (expressive face, clear pose), compact enough to fit inside a circle. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence. No text and no letters anywhere. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. TIMES as a soda jerk in a paper hat, serving a fizzing drink.
2. DIVIDE as a recycling worker sorting bins in a high-vis vest.
3. MINUS as a lifeguard throwing a life ring.
4. TIMES as a graduate in a cap and gown, holding a diploma.
5. TIMES as a cave explorer with a lantern, shouting into the dark.
6. MINUS as a scarecrow in a straw hat with arms stretched wide.
7. DIVIDE as a notary in a robe, pressing a wax seal stamp.
8. PLUS and TIMES as two messy finger painters covered in paint.
9. MINUS as an old historian with a magnifying glass and a dusty book.
```

Cut it:

```
python3 tools/slice-sheet.py relics_12.png godot/art/relic_scenes 3x3 64x64 128x128 fizz residue_class approximation last_term prime_echo breadth proof_certificate smear retrospect
```

## Sheet 13 of 19: Rough Product, Plus Stone, Minus Arrow, Obelus, Shard Count, Duplicate, Polynomial, Draft Paper, Loaded Die

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷, whose top dot is its head) and TIMES (the red ×). Every illustration below is one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. Like a deck of collectible cards that always shows the same character in a different guise, each illustration dresses the mascot in a new costume and theme; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

Each one full of personality and humour (expressive face, clear pose), compact enough to fit inside a circle. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence. No text and no letters anywhere. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. TIMES as a caveman in a fur tunic holding a stone club.
2. PLUS as a temple idol carved from red stone, sitting on a pedestal.
3. MINUS as an archer in a green hood, drawing a bow.
4. DIVIDE as an ancient Egyptian pharaoh with a striped headdress.
5. TIMES as a crystal miner covered in glittering shards.
6. DIVIDE as a twin detective in matching trench coats with its double.
7. PLUS, MINUS and TIMES as a trio of rock musicians with a guitar, a drum and a mic.
8. MINUS as a frustrated novelist at a typewriter, crumpled paper around it.
9. DIVIDE as a cheeky riverboat gambler in a striped waistcoat.
```

Cut it:

```
python3 tools/slice-sheet.py relics_13.png godot/art/relic_scenes 3x3 64x64 128x128 rough_product plus_stone minus_arrow obelus shard_count duplicate_mod polynomial draft_paper loaded_die
```

## Sheet 14 of 19: Target Digit, Mixed Pair, Exploit, Survey, Toolsmith, Stargazer, Bootstrap, Absorb Coating, Replicator

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷, whose top dot is its head) and TIMES (the red ×). Every illustration below is one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. Like a deck of collectible cards that always shows the same character in a different guise, each illustration dresses the mascot in a new costume and theme; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

Each one full of personality and humour (expressive face, clear pose), compact enough to fit inside a circle. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence. No text and no letters anywhere. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. TIMES as an archer in a feathered cap aiming at a target.
2. DIVIDE and PLUS as a dancing couple in ballroom outfits.
3. MINUS as a pirate with an eye patch and a crowbar.
4. DIVIDE as a surveyor with a tripod theodolite and a hard hat.
5. PLUS as a toolmaker at an anvil with sparks flying.
6. PLUS as a dreamy stargazer in pyjamas with a small telescope.
7. PLUS as a cowboy pulling on tall boots.
8. MINUS as a sponge-diver in an old brass diving helmet.
9. TIMES as a robot with a copy-machine body and blinking lights.
```

Cut it:

```
python3 tools/slice-sheet.py relics_14.png godot/art/relic_scenes 3x3 64x64 128x128 target_digit mixed_pair exploit survey toolsmith stargazer bootstrap absorb_coating replicator
```

## Sheet 15 of 19: Poverty Line, Nine Pending, Variance, Collection, Ancient Operator, Liquidity, Composition (f∘g), Smallest Prime, Seventh Erasure

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷, whose top dot is its head) and TIMES (the red ×). Every illustration below is one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. Like a deck of collectible cards that always shows the same character in a different guise, each illustration dresses the mascot in a new costume and theme; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

Each one full of personality and humour (expressive face, clear pose), compact enough to fit inside a circle. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence. No text and no letters anywhere. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. MINUS as a cheerful hobo with a bindle stick and patched clothes.
2. TIMES as a king on a throne with a crown and sceptre.
3. DIVIDE as a surfer on a big wave in board shorts.
4. TIMES as a stamp collector with a magnifying glass and an album.
5. TIMES as an archaeologist in a pith helmet with a brush.
6. MINUS as a bartender in a waistcoat shaking a cocktail.
7. DIVIDE as a composer in a powdered wig writing music.
8. PLUS as a tiny knight in oversized armour with a toothpick sword.
9. MINUS as a gloomy street sweeper in a flat cap, leaning on a broom.
```

Cut it:

```
python3 tools/slice-sheet.py relics_15.png godot/art/relic_scenes 3x3 64x64 128x128 poverty_line nine_held variance collection ancient_operator liquidity composition smallest_prime seventh
```

## Sheet 16 of 19: Duality, Trinity, Tetrad, Order, Uniformity, Leverage, Invariant, Recursion, Qualification

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷, whose top dot is its head) and TIMES (the red ×). Every illustration below is one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. Like a deck of collectible cards that always shows the same character in a different guise, each illustration dresses the mascot in a new costume and theme; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

Each one full of personality and humour (expressive face, clear pose), compact enough to fit inside a circle. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence. No text and no letters anywhere. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. DIVIDE as a two-faced theatre mask actor, half smiling half frowning.
2. TIMES as a three-headed guardian knight with a shield.
3. TIMES as a stack of four nesting dolls painted like itself.
4. TIMES as a drill sergeant in a campaign hat with a whistle.
5. MINUS as a marching soldier in a tall bearskin hat.
6. MINUS as a weightlifter straining under a huge barbell.
7. DIVIDE as a statue on a plinth, perfectly still, a pigeon on its head.
8. DIVIDE as a painter painting a portrait of itself painting.
9. TIMES as a driving examiner with a clipboard and a stopwatch.
```

Cut it:

```
python3 tools/slice-sheet.py relics_16.png godot/art/relic_scenes 3x3 64x64 128x128 duality trinity tetrad order uniformity leverage invariant recursion qualification
```

## Sheet 17 of 19: Proof by Contradiction, Eratosthenes, Gauss, Euler, Hilbert, Cantor, The Calculator, The Multiplier, The Repeater

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷, whose top dot is its head) and TIMES (the red ×). Every illustration below is one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. Like a deck of collectible cards that always shows the same character in a different guise, each illustration dresses the mascot in a new costume and theme; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

Each one full of personality and humour (expressive face, clear pose), compact enough to fit inside a circle. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence. No text and no letters anywhere. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. MINUS as a debate champion at a podium, finger raised.
2. LEGENDARY: DIVIDE as an ancient Greek sage in a gold-trimmed toga and laurel wreath, holding a scroll.
3. LEGENDARY: TIMES as a regal prince of mathematics in a gold-trimmed velvet coat and crown.
4. LEGENDARY: MINUS as a grand candlelit scholar in a gold-trimmed robe and wig, quill in hand.
5. LEGENDARY: MINUS as a grand hotel owner in a gold-trimmed tailcoat with a golden key ring.
6. LEGENDARY: DIVIDE as a grand professor in a gold-trimmed gown, a glowing infinity sign above it.
7. PLUS as a 1980s office worker with a big calculator watch.
8. TIMES as a factory foreman with a clipboard and a hard hat.
9. TIMES as a pirate with a parrot on its shoulder.
```

Cut it:

```
python3 tools/slice-sheet.py relics_17.png godot/art/relic_scenes 3x3 64x64 128x128 contradiction eratosthenes gauss euler hilbert cantor calculator multiplier repeater
```

## Sheet 18 of 19: The Purist, The Mathematician, Prime Hunter, Cross Product, Exact Change, Large Target, Small Target, Ladder, Arithmetician

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷, whose top dot is its head) and TIMES (the red ×). Every illustration below is one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. Like a deck of collectible cards that always shows the same character in a different guise, each illustration dresses the mascot in a new costume and theme; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 9 separate character illustrations in a grid of 3 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

Each one full of personality and humour (expressive face, clear pose), compact enough to fit inside a circle. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence. No text and no letters anywhere. Do not number the illustrations.

The 9 illustrations, in reading order (left to right, top row first):
1. PLUS as a monk in white robes holding a candle.
2. DIVIDE as a professor with a mortarboard and a pointer.
3. DIVIDE as a big-game hunter in a safari hat with a net.
4. TIMES as a crossing guard in a high-vis vest with a stop sign.
5. PLUS as a bus conductor with a coin changer belt.
6. PLUS as a medieval archer in a big helmet with a longbow.
7. TIMES as a darts player in a polo shirt, squinting.
8. PLUS as a window cleaner climbing a ladder with a bucket.
9. PLUS as an abacus-wielding merchant in a market robe.
```

Cut it:

```
python3 tools/slice-sheet.py relics_18.png godot/art/relic_scenes 3x3 64x64 128x128 purist mathematician prime_hunter cross_product exact_change large_target small_target palindromist arithmetician
```

## Sheet 19 of 19: Geometer, Parity Bit, Factorial, Completionist, Floor Function, Paradox

```
Use the attached reference image: it shows the game's four mascots, PLUS (the orange +), MINUS (the blue −), DIVIDE (the purple ÷, whose top dot is its head) and TIMES (the red ×). Every illustration below is one of them (sometimes two), drawn EXACTLY like the reference: the same sign-shaped body, the same colour, the same face style, white gloves and sneakers, the same pixel art style. Like a deck of collectible cards that always shows the same character in a different guise, each illustration dresses the mascot in a new costume and theme; its shape and colour never change.

Create a square image: a pixel art sprite sheet with 6 separate character illustrations in a grid of 3 columns and 3 rows; the last 3 cells stay empty and transparent. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 80% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No scenery behind the characters, no shadows on the ground, no glow, no grid lines, no frames, no cards, no borders, no labels.

Each one full of personality and humour (expressive face, clear pose), compact enough to fit inside a circle. Items marked LEGENDARY are grander: gold trim, a regal pose, a radiant presence. No text and no letters anywhere. Do not number the illustrations.

The 6 illustrations, in reading order (left to right, top row first):
1. TIMES as an architect with a drafting compass and blueprints.
2. PLUS as a retro computer engineer with a punch card.
3. TIMES as an excited cheerleader with pom-poms, mid-jump.
4. PLUS as a jigsaw puzzler placing the last piece.
5. DIVIDE as a clumsy janitor slipping on a wet floor with a mop.
6. TIMES as a time traveller in goggles with a pocket watch and a top hat.
```

Cut it:

```
python3 tools/slice-sheet.py relics_19.png godot/art/relic_scenes 3x3 64x64 128x128 geometer parity_bit factorial completionist floor_function paradox
```
