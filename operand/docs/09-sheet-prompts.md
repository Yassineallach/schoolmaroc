# Sheet prompts: many assets in one generated image

Generate a whole category in a few images instead of one image per asset, then cut each image into
one game file per asset with `tools/slice-sheet.py`.
After cutting, `tools/fix-cuts.py` adds what the sheets got wrong: the star on the 18 stronger
Theorems, the Relic in Construct and the cell on the Tile Lemma.

## How it works

1. Paste a sheet prompt below into the image generator, unchanged. Ask for a **square (1:1)** image
   and the largest size it offers.
2. Save the image (PNG if offered) as, for example, `tools_a.png`.
3. Cut it (run from the `operand` folder):

   ```
   python3 tools/slice-sheet.py --fine tools_a.png godot/art/tools 4x4 - 128x128 recall probability ...
   ```

   `4x4` is the sheet's columns × rows, `64x64` the pixel grid each picture is drawn on, `128x128`
   the file size. The names go in reading order (left to right, top to bottom); `-` skips a cell.
   Each sheet below lists its exact command.
4. Open `godot/art/tools/_contact.png`. It shows every result with its name. If a picture landed
   under the wrong name (the generator swapped two), rename the two files. If one came out wrong,
   regenerate only that asset with a one-picture prompt, or regenerate the sheet.

What the cutter does: it finds the magenta gaps between the cells and cuts along them, so a
picture made of separate pieces (sparks, coins) stays together. It uses one drawn-pixel size for
the whole sheet (the size at which the largest picture fills its grid), so every picture keeps
the scale it has on the sheet: generators such as ChatGPT don't keep a true pixel grid, and
measuring each picture separately made some come out large and others small. It then removes the
magenta, snaps each picture to clean pixels and scales it up by a whole number. `_contact.png`
is for checking only and is not committed. Tested on a sheet with
uneven gaps, misaligned cells, blur and colour noise: every cell landed under the right name,
99.96% of pixel shapes matched, and colours were within about 2%.

## Rules that make sheets come out clean

- **One category per sheet, at most 16 pictures** (4 × 4). Generators lose count past about 16.
- **Number the cells in the prompt but forbid drawing numbers**, so the order is clear and the
  art stays clean.
- **A transparent background** (or flat magenta in the older prompts), with wide gaps between
  pictures. The cutter cuts along the empty gaps.
- **No frames, cards or borders**: the game draws its own frame (card, hexagon, coin) around each
  picture.
- **Every picture shows its effect**, not just its name, in the game's own visual language (below).

## Background: transparent (from Theorems on)

Ask for a **transparent background** (a PNG with no background at all) instead of magenta.
ChatGPT can do this, or the background can be removed afterwards with any background-removal
tool. The Anomalies proved it is better: magenta keying ate purple details (Monad's and
Annihilate's swirls are close to magenta) and left a pink fringe, while the transparent versions
keep every detail and clean edges. The cutter accepts both: transparent (anything under half
opacity is background) or flat magenta. Prompts from Theorems on use this background line:

```
Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps between the illustrations. No shadows, no glow, no grid lines, no frames, no cards, no borders, no labels.
```

The Tools and Anomalies prompts below still say magenta; both work with the cutter.

## The game's visual language (used in every prompt)

- A **cell** is a cream #F3EFE4 square tile with a dark ink #343A46 outline. Odd digits are printed
  blue #2F5FC4 and even digits red #CF3F36.
- **Mult** is red #F0544A, **Chips** are blue #2F8FE8, **money** is gold #F2B544 coins.
- **Special cells (coatings):** Gilded is gold, Iron is grey steel #8F9BA6, Crystal is cyan
  #4FC3D9, Zero is dark grey #6D7378 with a white 0, Probable is green #3DBB87, Charged is red,
  Weighted is blue, Variable is teal #4AA3A0.
- A **locked digit** is a cell with a small padlock. A **line's target** is a dark slate clue cell,
  split diagonally, with the number in its top-right half.
- A **Relic** is a small hexagon token, a **Planet** a small ringed ball, a **Tool** a small cream card.

---

## Tools, sheet A (16)

```
A pixel art sprite sheet: 16 separate item illustrations arranged in a grid of 4 columns and 4 rows on one square image. Every cell is the same size, and each illustration sits alone in the middle of its cell, filling about 75% of it. Between neighbouring illustrations leave wide empty gaps, at least one tenth of a cell, so nothing touches, overlaps or crosses into another cell.

Background: one flat solid magenta #FF00FF everywhere outside the illustrations, edge to edge, including all the gaps; no gradient, no texture, no shadow, no glow, no grid lines, no frames, no cards, no borders, no labels. Never use magenta or hot pink inside an illustration.

Style, the same for all 16: detailed pixel art, each illustration on a 64×64 pixel grid shown enlarged so every pixel is a sharp square block of equal size; no anti-aliasing, no blur, no detail smaller than one pixel. A dark ink #343A46 outline around every shape, three or four shading tones per colour, light from the top left. One shared retro palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, ink #343A46, plus their lighter and darker shades. A "cell" means a cream #F3EFE4 square tile with a dark outline; odd digits on cells are blue #2F5FC4, even digits red #CF3F36. No text, no letters, no cell numbers; digits appear only where a description names them.

The illustrations, in reading order (left to right, top row first). Each shows what the item DOES:
1. A small cream card stepping back out of a curved blue return arrow, an identical copy of the card right behind it.
2. Two cream cells being painted with a green #3DBB87 coat by a brush; a small green percent sign floats above them.
3. An unrolled star map with two small planets popping out of it, one of them ringed.
4. Two cream cells struck by a red lightning bolt, each now glowing red with a small red plus spark.
5. An open toolbox with two small cream cards jumping out of it, one printed with a wrench, one with a pencil.
6. Two cream cells pressed down under blue iron weights, a small blue plus beside them.
7. One cell coated teal #4AA3A0 whose digit flickers between ghostly overlapping 1, 5 and 9.
8. A cream cell being plated with a grey steel #8F9BA6 sheet held on by four bolts, a small red × on the plate.
9. A cream cell sealed inside a faceted cyan #4FC3D9 crystal, sparkles around it.
10. An hourglass whose falling sand turns into gold coins, two stacks of coins of equal height below it.
11. A gold coin spinning in mid-air above a small blue hexagon token that is catching a rainbow shimmer.
12. Two cells showing a blue 3 and a blue 7, each pushed up by a small green up-arrow beneath it.
13. A pink eraser rubbing a padlock off a cell with a red 6, the padlock falling open.
14. Two cells side by side: a gold-coated cell pressing its gold coat onto a plain cream cell through a sheet of carbon paper.
15. A small blue hexagon token tipping over and pouring into a pile of gold coins, a price tag beside it.
16. A brush laying thin gold leaf over a cream cell with a blue 5, half the cell already gold.
```

Cut it:

```
python3 tools/slice-sheet.py --fine tools_a.png godot/art/tools 4x4 - 128x128 recall probability star_chart charge toolbox weight variable iron crystal doubling_time coin_flip increment_tool erase copy liquidate gild
```

## Tools, sheet B (11)

```
A pixel art sprite sheet: 11 separate item illustrations arranged in a grid of 4 columns and 3 rows on one square image; the last cell (bottom right) stays empty magenta. Every cell is the same size, and each illustration sits alone in the middle of its cell, filling about 75% of it. Between neighbouring illustrations leave wide empty gaps, at least one tenth of a cell, so nothing touches, overlaps or crosses into another cell.

Background: one flat solid magenta #FF00FF everywhere outside the illustrations, edge to edge, including all the gaps; no gradient, no texture, no shadow, no glow, no grid lines, no frames, no cards, no borders, no labels. Never use magenta or hot pink inside an illustration.

Style, the same for all 11: detailed pixel art, each illustration on a 64×64 pixel grid shown enlarged so every pixel is a sharp square block of equal size; no anti-aliasing, no blur, no detail smaller than one pixel. A dark ink #343A46 outline around every shape, three or four shading tones per colour, light from the top left. One shared retro palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, ink #343A46, plus their lighter and darker shades. A "cell" means a cream #F3EFE4 square tile with a dark outline; odd digits on cells are blue #2F5FC4, even digits red #CF3F36. A "clue cell" is a dark slate #33444B square split by a diagonal line, a white number in its top-right half. No text, no letters, no cell numbers; digits appear only where a description names them.

The illustrations, in reading order (left to right, top row first). Each shows what the item DOES:
1. A rubber stamp pressing down on a cell, leaving it dark grey #6D7378 with a big white 0.
2. A cell with a blue 3 splitting with a pop into a cell with a red 6, a small red ×2 beside it.
3. A kitchen knife cutting a cell with a red 8, the result a cell with a red 4.
4. Two cells, a blue 3 and a blue 7, clicking together like puzzle pieces into one block marked 10.
5. Two cells, a blue 5 and a red 8, each pulled down by a small red down-arrow beneath it.
6. A builder's hammer assembling a small purple hexagon token from loose hexagon pieces.
7. A crosshair sliding from one clue cell with 14 to another clue cell with 9.
8. Two clue cells, 12 and 20, swapping places along two crossed curved arrows.
9. A small yellow crane lifting a padlocked cell upward, the padlock springing open.
10. A pair of large ink brackets hugging a short row of three cells, a blue 3, a red 4 and a red 2.
11. A row of three cells with a soft green band around a clue cell with 10, a small green ± sign above the band.
12. (empty: flat magenta only)
```

Cut it:

```
python3 tools/slice-sheet.py --fine tools_b.png godot/art/tools 4x3 - 128x128 nullify double halve complement decrement construct retarget swap_targets lift parenthesis rounding
```

### Redo: the four weak Tools from the first run

The first ChatGPT run gave 23 good Tools. Variable read as the number 159, Construct built
cubes instead of a Relic, Liquidate poured a gem instead of a Relic, and Complement lost its 10.

```
Create a square image: a pixel art sprite sheet with 4 separate item illustrations in a grid of 2 columns and 2 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 75% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: flat solid magenta (#FF00FF) everywhere outside the illustrations, including all gaps. No gradient, no texture, no shadows, no glow, no grid lines, no frames, no cards, no borders, no labels. Never use magenta or hot pink inside an illustration.

Style, identical for all 4: crisp retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, ink #343A46 and their lighter/darker shades. A "cell" means a cream square tile with a dark outline; odd digits on cells are blue, even digits are red. A "Relic" is a small flat hexagon token, pointy top and bottom, with a lighter hexagon face in its middle, like a medal. No text and no letters anywhere; digits only where a description asks for them. Do not number the cells.

The 4 illustrations, in reading order (left to right, top row first):
1. One teal (#4AA3A0) coated cell holding a single question mark, and fanned out behind it like playing cards three small faded cells showing 1, 5 and 9: this one cell can be any digit.
2. A builder's hammer striking a small purple Relic hexagon token that is being assembled from three loose hexagon pieces, sparks flying.
3. A small blue Relic hexagon token tipped on its side, pouring a stream of gold coins into a pile, a blank price tag hanging from it.
4. Two cells, a blue 3 and a blue 7, joined like puzzle pieces, with a small gold badge above the join showing the number 10.
```

Cut it:

```
python3 tools/slice-sheet.py --fine tools_redo.png godot/art/tools 2x2 - 128x128 variable construct liquidate complement
```

## Anomalies, sheet A (16)

```
Create a square image: a pixel art sprite sheet with 16 separate item illustrations in a grid of 4 columns and 4 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 75% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: flat solid magenta (#FF00FF) everywhere outside the illustrations, including all gaps. No gradient, no texture, no shadows, no glow, no grid lines, no frames, no cards, no borders, no labels. Never use magenta or hot pink inside an illustration.

Style, identical for all 16: crisp retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, ink #343A46 and their lighter/darker shades. These are mysterious, magic items: add a few small violet (#8B64D6) four-point sparkles around each one, but no glow or haze.
A "cell" means a cream square tile with a dark outline; odd digits on cells are blue, even digits are red. A "badge" means a FLAT six-sided purple medal seen straight from the front like a coin, pointy at top and bottom, with a lighter six-sided face in its centre: never a cube or a 3D block. No text and no letters anywhere; digits only where a description asks for them. Do not number the cells.

The 16 illustrations, in reading order (left to right, top row first):
1. A cell whose digit is dissolving into violet sparkles, and beside it three empty cells lighting up with three different coats: gold, cyan and green.
2. A cell whose digit is dissolving into violet sparkles, and beside it two empty cells turning gold, each with a small red circular loop-arrow stamped in its corner.
3. A cell whose digit is dissolving into violet sparkles, and beside it four empty cells in a 2×2 square, each lighting up with a different coat: gold, cyan, steel grey and green.
4. A gold stamp pressing a small gold dollar-coin mark into the corner of a cream cell.
5. A cream cell being polished with a cloth, a rainbow shine sweeping across its face.
6. An empty open coin purse turned upside down with nothing falling out, and a red badge rising out of it in a burst of violet sparkles.
7. A vertical silver mirror line down the middle: on the left two cells showing 2 and 7, on the right their reflections as cells showing 8 and 3.
8. Three cells all showing the same digit 4, pulled together by a purple swirl, a small pink eraser with a crack in it beside them.
9. A badge in inverted negative colours (dark face, light outline, like a photo negative), a small pink eraser with a crack in it beside it.
10. A purple shockwave wiping a row of three cells blank, a red round game token with a dark slash across it, and a stack of gold coins appearing beside them.
11. One badge splitting into two identical badges side by side, while two other small badges behind them crumble into dust.
12. A cream cell with a small red circular loop-arrow mark stamped in its corner, a faint second copy of the cell echoing behind it.
13. A badge covered in a dark purple fractal snowflake pattern, two other small badges behind it crumbling into dust.
14. A cream cell with a small light-blue ringed planet mark in its corner, a tiny planet floating up out of it.
15. A cream cell with a small purple mark of a wrench in its corner, a pink eraser touching the cell and a small cream card with a wrench popping out.
16. A gold-coated cell sending its gold coat along two sparkly arrows onto two plain cream cells, which start turning gold.
```

Cut it:

```
python3 tools/slice-sheet.py --fine anomalies_a.png godot/art/anomalies 4x4 - 128x128 prime_spawn unity composites gold_mark finish ruin mirror_field monad negation annihilate clone echo_mark fractalize orbit_mark insight_mark duplicate
```

## Anomalies, sheet B (3)

```
Create a square image: a pixel art sprite sheet with 3 separate item illustrations in a grid of 2 columns and 2 rows; the bottom-right cell stays empty magenta. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 75% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: flat solid magenta (#FF00FF) everywhere outside the illustrations, including all gaps. No gradient, no texture, no shadows, no glow, no grid lines, no frames, no cards, no borders, no labels. Never use magenta or hot pink inside an illustration.

Style, identical for all 3: crisp retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, ink #343A46 and their lighter/darker shades. These are mysterious, magic items: add a few small violet (#8B64D6) four-point sparkles around each one, but no glow or haze.
A "cell" means a cream square tile with a dark outline; odd digits on cells are blue, even digits are red. A "badge" means a FLAT six-sided purple medal seen straight from the front like a coin, pointy at top and bottom, with a lighter six-sided face in its centre: never a cube or a 3D block. No text and no letters anywhere; digits only where a description asks for them. Do not number the cells.

The 3 illustrations, in reading order (left to right, top row first):
1. A shining purple badge with a gold rim rising out of a burst of violet crystals, a small gold crown floating above it.
2. A swirling dark purple vortex in the centre with a ring of small green up-arrows around it, every arrow pointing outward and up.
3. A big ÷ sign with a 0 under it cracking a small 3×3 grid of cells apart, a fresh clean grid appearing behind it, a green plus sign on one side and a gold coin flying away on the other.
```

Cut it:

```
python3 tools/slice-sheet.py --fine anomalies_b.png godot/art/anomalies 2x2 - 128x128 genius singularity divide_by_zero
```

ChatGPT tends to draw the flat Relic badge as a cube; when it does, that part is redrawn by hand
in the picture's own colours (as for Construct).

## Theorems, sheet A (12)

```
Create a square image: a pixel art sprite sheet with 12 separate item illustrations in a grid of 4 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 75% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps between the illustrations. No shadows, no glow, no grid lines, no frames, no cards, no borders, no labels.

Style, identical for all 12: crisp retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, ink #343A46 and their lighter/darker shades.
These are permanent upgrades that come in pairs: the illustrations are in pairs side by side, and the second of each pair is the stronger version of the first, so it shows the same idea bigger or doubled and has a small gold five-point star badge in its top-right corner.
A "cell" means a cream square tile with a dark outline; odd digits on cells are blue, even digits are red. A "Play" is a red round game token. A "Rewrite" is a pink eraser. A "Tool" is a small cream card printed with a wrench. A "planet" is a small ringed ball. A "Boss" is a round red wax seal. A "badge" means a FLAT six-sided purple medal seen straight from the front, pointy at top and bottom, never a cube. No text and no letters anywhere; digits only where a description asks for them. Do not number the cells.

The 12 illustrations, in reading order (left to right, top row first):
1. A small wooden shop shelf with three cubbyholes, each holding a little item, and a pigeon flying in carrying a fourth empty cubbyhole to add on, a small green plus beside it.
2. The same wooden shop shelf now with five cubbyholes, two pigeons each carrying a new empty cubbyhole, a small green plus.
3. A cream price tag with a gold coin on it, a pair of scissors snipping one corner (a quarter) off the tag.
4. The same cream price tag with a gold coin, cut cleanly in half by scissors, the two halves drifting apart.
5. A cream cell with a rainbow shine across its face, and a second rainbow-shiny cell appearing beside it, a small red ×2 above them.
6. Four cells in a 2×2 square, every one with a rainbow shine, a jeweller's loupe held over them.
7. Two curved arrows chasing each other in a circle around a gold coin, a small red minus sign and the digit 2 below the coin.
8. The same circle of two arrows around a smaller gold coin, a small red minus sign and the digit 4 below it.
9. A short row of two small slots each holding a cream card, and a third empty slot being added at the end, a small green plus.
10. An opened paper packet printed with a wrench, a glowing violet four-point star crystal peeking out of it, a small radar dish beside it.
11. An opened paper packet printed with a ringed planet, a ringed planet rising out of it above a row of three cells showing 3, 4 and 5.
12. A ringed planet kept in a circular orbit around a row of three cells showing 3, 4 and 5, a small red × beside the orbit.
```

Cut it:

```
python3 tools/slice-sheet.py --fine theorems_a.png godot/art/theorems 4x3 - 128x128 pigeonhole pigeonhole_2 discount halving refinement fine_structure recursion_base recursive_step extra_memory anomaly_detector parallax celestial_mechanics
```

## Theorems, sheet B (12)

```
Create a square image: a pixel art sprite sheet with 12 separate item illustrations in a grid of 4 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 75% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps between the illustrations. No shadows, no glow, no grid lines, no frames, no cards, no borders, no labels.

Style, identical for all 12: crisp retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, ink #343A46 and their lighter/darker shades.
These are permanent upgrades that come in pairs: the illustrations are in pairs side by side, and the second of each pair is the stronger version of the first, so it shows the same idea bigger or doubled and has a small gold five-point star badge in its top-right corner.
A "cell" means a cream square tile with a dark outline; odd digits on cells are blue, even digits are red. A "Play" is a red round game token. A "Rewrite" is a pink eraser. A "Tool" is a small cream card printed with a wrench. A "planet" is a small ringed ball. A "Boss" is a round red wax seal. A "badge" means a FLAT six-sided purple medal seen straight from the front, pointy at top and bottom, never a cube. No text and no letters anywhere; digits only where a description asks for them. Do not number the cells.

The 12 illustrations, in reading order (left to right, top row first):
1. Two red round Play tokens in a row and a third one being added at the end, a small green plus.
2. Four red round Play tokens in a row, the last one being added, a small green plus.
3. A crumpled sheet of scrap paper with a pink eraser on it and a second pink eraser being added, a small green plus.
4. A green recycling bin with two pink erasers coming out of it on curved arrows, a small green plus.
5. A small shop shelf stacked with Tool cards, a small red ×2 above it.
6. A shop shelf overflowing with Tool cards, a cream price tag hanging from it with a small red minus sign.
7. An open star atlas book with two ringed planets and a crescent moon popping out of the pages.
8. A big brass telescope aimed at a starry patch of sky full of ringed planets and moons.
9. A stack of gold coins growing up to a gold bar ceiling marked with the number 10.
10. A tall stack of gold coins smashing through a broken gold bar ceiling marked with the number 20.
11. An empty glass jar with the empty-set sign (a circle with a slash) on its label, a row of tally marks beside it.
12. A row of flat purple badge outlines, one of them a new extra slot, with a small green plus.
```

Cut it:

```
python3 tools/slice-sheet.py --fine theorems_b.png godot/art/theorems 4x3 - 128x128 induction_step strong_induction scrap_paper recycling tool_supply tool_monopoly star_catalog sky_survey interest_bound unbounded_growth empty_set power_set
```

## Theorems, sheet C (12)

```
Create a square image: a pixel art sprite sheet with 12 separate item illustrations in a grid of 4 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 75% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps between the illustrations. No shadows, no glow, no grid lines, no frames, no cards, no borders, no labels.

Style, identical for all 12: crisp retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, ink #343A46 and their lighter/darker shades.
These are permanent upgrades that come in pairs: the illustrations are in pairs side by side, and the second of each pair is the stronger version of the first, so it shows the same idea bigger or doubled and has a small gold five-point star badge in its top-right corner.
A "cell" means a cream square tile with a dark outline; odd digits on cells are blue, even digits are red. A "Play" is a red round game token. A "Rewrite" is a pink eraser. A "Tool" is a small cream card printed with a wrench. A "planet" is a small ringed ball. A "Boss" is a round red wax seal. A "badge" means a FLAT six-sided purple medal seen straight from the front, pointy at top and bottom, never a cube. No text and no letters anywhere; digits only where a description asks for them. Do not number the cells.

The 12 illustrations, in reading order (left to right, top row first):
1. A small market stall with a striped awning selling cells with coloured coats (gold, cyan and steel grey), each with a small cream price tag.
2. The same market stall now selling coated cells that also have rainbow shines and small stamped marks in their corners.
3. A short staircase of three steps with a little flag stepping down one step, a red round Play token with a dark slash across it.
4. The same staircase with the little flag stepping down two steps, a pink eraser with a dark slash across it.
5. A round red wax seal flipping over in mid-air with one curved reroll arrow around it, a small stack of gold coins below.
6. A round red wax seal spinning inside a ring of many curved reroll arrows, a bigger pile of gold coins below.
7. A small 3×3 grid of cream cells with one gold-coated special cell in it, a small green plus.
8. A small 3×3 grid of cream cells with two special cells in it, one gold and one cyan, a small green plus.
9. A row of cells showing 2 + 3 × 4, with one pair of blue round brackets around the 2 + 3.
10. A row of cells showing 2 + 3 × 4 − 1 with blue round brackets inside bigger blue round brackets.
11. A dartboard target with a dart landing just beside the bullseye, inside a thin green ring, a small green ± sign and the digit 1.
12. The same dartboard with a dart landing further from the bullseye but inside a wide green ring, a small green ± sign and the digit 2.
```

Cut it:

```
python3 tools/slice-sheet.py --fine theorems_c.png godot/art/theorems 4x3 - 128x128 tile_market coated_market regression deep_regression counterproof reformulation working_memory extended_memory brackets nested_brackets estimation error_bound
```

## Bosses, sheet A (12)

```
Create a square image: a pixel art sprite sheet with 12 separate villain portraits in a grid of 4 columns and 3 rows. All cells are the same size. Each portrait sits alone in the middle of its cell, filling about 75% of it, with wide empty gaps between portraits so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps between the portraits. No shadows, no glow, no grid lines, no frames, no coins, no rims, no borders, no labels.

Each portrait is the round face of a cartoon villain whose whole silhouette fits inside a circle (the game puts its own coin rim around it), shown from the front, mischievous rather than scary, and its look acts out the rule it imposes on the player.

Style, identical for all 12: crisp retro pixel art, each portrait drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, ink #343A46 and their lighter/darker shades.
A "cell" means a cream square tile with a dark outline; odd digits on cells are blue, even digits are red. A "clue cell" is a dark slate (#33444B) square split by a diagonal line with a white number in its top-right half. A "Play" is a red round game token. A "Rewrite" is a pink eraser. A "badge" means a FLAT six-sided purple medal seen from the front, never a cube. A "no-entry slash" is a red circle with a diagonal red bar across it. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the portraits.

The 12 portraits, in reading order (left to right, top row first):
1. A grumpy pink eraser monster with angry eyebrows, rubbing the numbers off two small clue cells beside its cheeks, a question mark left where each number was.
2. A greedy round taxman with a top hat and a monocle, hugging a sack of gold coins to its chest, one empty purse dangling from its hand.
3. A sleepy round grey cloud monster breathing fog over two small clue cells, their numbers hidden as question marks.
4. A stern round iron ball with a heavy chain wrapped around it and a scowling face, a big red ×2 painted on its forehead.
5. A round pale ghost face peeking from behind a purple veil, one small clue cell half behind the veil showing a question mark.
6. A grumpy round face with a red down-arrow on its forehead, pressing a small ringed planet down with one hand.
7. A stern round judge's face in a powdered grey wig, holding up a ÷ sign crossed by a red no-entry slash.
8. A round dark swamp-mud blob with goggly eyes, splashing murk over two crossing clue cells and hiding their numbers.
9. A long green caterpillar curled into a circle, its body segments are cells, three of them freshly lit with new digits 2, 5 and 8.
10. A round grey stone statue head with blank eyes and a stern mouth, a − sign crossed by a red no-entry slash carved on its forehead.
11. A round cracked-earth sun face, hot and dry, a pink eraser crumbling to dust in front of it.
12. A round police officer's face with a peaked cap and a whistle, holding up a × sign crossed by a red no-entry slash.
```

Cut it:

```
python3 tools/slice-sheet.py --fine bosses_a.png godot/art/bosses 4x3 - 128x128 eraser tax fog bound veil reducer integer murk long_line absolute drought prohibition
```

## Bosses, sheet B (12)

```
Create a square image: a pixel art sprite sheet with 12 separate villain portraits in a grid of 4 columns and 3 rows. All cells are the same size. Each portrait sits alone in the middle of its cell, filling about 75% of it, with wide empty gaps between portraits so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps between the portraits. No shadows, no glow, no grid lines, no frames, no coins, no rims, no borders, no labels.

Each portrait is the round face of a cartoon villain whose whole silhouette fits inside a circle (the game puts its own coin rim around it), shown from the front, mischievous rather than scary, and its look acts out the rule it imposes on the player.

Style, identical for all 12: crisp retro pixel art, each portrait drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, ink #343A46 and their lighter/darker shades.
A "cell" means a cream square tile with a dark outline; odd digits on cells are blue, even digits are red. A "clue cell" is a dark slate (#33444B) square split by a diagonal line with a white number in its top-right half. A "Play" is a red round game token. A "Rewrite" is a pink eraser. A "badge" means a FLAT six-sided purple medal seen from the front, never a cube. A "no-entry slash" is a red circle with a diagonal red bar across it. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the portraits.

The 12 portraits, in reading order (left to right, top row first):
1. A round padlock-faced monster with chains for arms, holding a cell with a blue 7 locked behind a red no-entry slash.
2. A round bouncer face with dark sunglasses, holding out a hand to stop a second row of cells 3, 4, 5 that copies the row 3, 4, 5 behind it.
3. A round robot face whose chest screen shows only one pattern, cells 2, 4, 6, with a small padlock on the screen.
4. A round face that is a metal kitchen sieve, mesh for a face and two eyes, prime cells 2, 3, 5 and 7 dropping through its holes, greyed out.
5. A round whirlwind face spinning, sucking pencilled digits off a row of cells and leaving them blank.
6. A round wise grey elephant face with a knot in its trunk, a row of cells behind it greyed out as already seen.
7. A round one-eyed cyclops face, its single big eye staring, holding up exactly one red Play token.
8. A round calm monk's face with closed eyes and a shaved head, a + sign crossed by a red no-entry slash floating above.
9. A round toll-booth guard face with a striped barrier arm across its chin, a gold coin sliding off each of two cells into its booth.
10. A round face split down the middle, the left half bright and the right half faded and transparent-looking, a small blue chip and a small red plus also cut in half beside it.
11. A round face in an ornate purple masquerade mask, holding two cells whose digits are covered by question marks.
12. A round shell-game hustler face with a thin moustache, three cups in front of it with two flat purple badges being swapped between them.
```

Cut it:

```
python3 tools/slice-sheet.py --fine bosses_b.png godot/art/bosses 4x3 - 128x128 shackle injective constant sieve_boss recurrence_boss memory singular abstainer toll halving_boss mask permutation
```

## Bosses, sheet C (12)

```
Create a square image: a pixel art sprite sheet with 12 separate villain portraits in a grid of 4 columns and 3 rows. All cells are the same size. Each portrait sits alone in the middle of its cell, filling about 75% of it, with wide empty gaps between portraits so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps between the portraits. No shadows, no glow, no grid lines, no frames, no coins, no rims, no borders, no labels.

Each portrait is the round face of a cartoon villain whose whole silhouette fits inside a circle (the game puts its own coin rim around it), shown from the front, mischievous rather than scary, and its look acts out the rule it imposes on the player.

Style, identical for all 12: crisp retro pixel art, each portrait drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, ink #343A46 and their lighter/darker shades.
A "cell" means a cream square tile with a dark outline; odd digits on cells are blue, even digits are red. A "clue cell" is a dark slate (#33444B) square split by a diagonal line with a white number in its top-right half. A "Play" is a red round game token. A "Rewrite" is a pink eraser. A "badge" means a FLAT six-sided purple medal seen from the front, never a cube. A "no-entry slash" is a red circle with a diagonal red bar across it. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the portraits.

The 12 portraits, in reading order (left to right, top row first):
1. A round hooded face lit from below, holding a flat purple badge out over a small stone altar, cells beside it greyed out.
2. A round grinning face whose two eyes are joined into a sideways figure eight (infinity), a big red ×3 on its forehead.
3. A round face holding an unplugged power cord, a flat purple badge beside it greyed out with a red no-entry slash.
4. A round face with a big red pushpin stuck in its hat, the pin pinning one cell with a red 4 in place.
5. A round samurai face with a topknot, holding a katana shaped like a ÷ sign, a cell marked + sliced in half beside it.
6. A round strict schoolteacher face with glasses and a tight bun, pointing a ruler at a messy jumble of cells it rejects.
7. A round green parrot face squawking, a speech bubble that copies a small row of cells 1, 2, 3, a red ×0.5 beside it.
8. A round face drawn upside down, curved arrows around it turning a row of + + + cells into a mixed row + × −.
9. A round old wizard face with a long grey beard and a pointed hat, holding a staff topped with a glowing cell showing a blue 7.
10. A round examiner face with half-moon glasses and a clipboard, two ticked boxes on the clipboard, one with a + and one with a ×.
11. A round face shaped like the ÷ sign itself: its two dots are the eyes and the bar is a stern flat mouth.
12. A round drill sergeant face with a flat cap shouting, cells 1, 2, 3, 4 lined up in rising order below it like soldiers.
```

Cut it:

```
python3 tools/slice-sheet.py --fine bosses_c.png godot/art/bosses 4x3 - 128x128 sacrifice infinity null_function fixed_point divider purist_boss repeater_boss inverter prime_master examiner obelus_boss ordinal
```

## Lemmas, sheet A (12)

Lemmas are small icons on a 32×32 grid (the game draws its tag around them).

```
Create a square image: a pixel art sprite sheet with 12 separate small icons in a grid of 4 columns and 3 rows. All cells are the same size. Each icon sits alone in the middle of its cell, filling about 75% of it, with wide empty gaps between icons so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps between the icons. No shadows, no glow, no grid lines, no frames, no tags around the icons, no borders, no labels.

Style, identical for all 12: bold, simple retro pixel art icons, each drawn on a small 32×32 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur, few details, readable when tiny. Thick dark ink (#343A46) outline around every shape, 2–3 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, ink #343A46 and their lighter/darker shades.
A "badge" means a FLAT six-sided medal seen straight from the front, pointy at top and bottom, with a lighter six-sided face in its centre, never a cube. A "free tag" means a small cream price tag showing the digit 0. A "packet" means a sealed paper booster packet seen from the front with crimped top and bottom edges, its contents printed on the front. A "cell" means a cream square tile with a dark outline. A "Boss" is a round red wax seal. A "Rewrite" is a pink eraser. No text and no letters anywhere; digits only where a description asks for them. Do not number the icons.

The 12 icons, in reading order (left to right, top row first):
1. A green badge with a free tag hanging from it.
2. A red badge with a free tag hanging from it.
3. A badge in inverted negative colours (dark face, light outline), with a free tag.
4. A purple badge with blue lines engraved into its face, with a free tag.
5. A purple badge with a rainbow shine across its face, with a free tag.
6. A purple badge covered in a dark purple snowflake fractal pattern, with a free tag.
7. A round red wax seal with a stack of gold coins rising behind it, the top coin showing the number 25.
8. A rolled cream parchment scroll tied with a ribbon, a small gold star on it.
9. A round red wax seal with a curved blue reroll arrow circling it.
10. A big packet printed with a cream cell, a free tag hanging from it.
11. A big packet printed with a wrench, a free tag hanging from it.
12. A big packet printed with a ringed planet, a free tag hanging from it.
```

Cut it:

```
python3 tools/slice-sheet.py --fine lemmas_a.png godot/art/lemmas 4x3 - 128x128 uncommon_l rare_l inverse_l etched_l prismatic_l fractal_l investment_l theorem_l boss_l tile_l toolkit_l orbit_l
```

## Lemmas, sheet B (12)

Lemmas are small icons on a 32×32 grid (the game draws its tag around them).

```
Create a square image: a pixel art sprite sheet with 12 separate small icons in a grid of 4 columns and 3 rows. All cells are the same size. Each icon sits alone in the middle of its cell, filling about 75% of it, with wide empty gaps between icons so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps between the icons. No shadows, no glow, no grid lines, no frames, no tags around the icons, no borders, no labels.

Style, identical for all 12: bold, simple retro pixel art icons, each drawn on a small 32×32 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur, few details, readable when tiny. Thick dark ink (#343A46) outline around every shape, 2–3 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, ink #343A46 and their lighter/darker shades.
A "badge" means a FLAT six-sided medal seen straight from the front, pointy at top and bottom, with a lighter six-sided face in its centre, never a cube. A "free tag" means a small cream price tag showing the digit 0. A "packet" means a sealed paper booster packet seen from the front with crimped top and bottom edges, its contents printed on the front. A "cell" means a cream square tile with a dark outline. A "Boss" is a round red wax seal. A "Rewrite" is a pink eraser. No text and no letters anywhere; digits only where a description asks for them. Do not number the icons.

The 12 icons, in reading order (left to right, top row first):
1. A big packet printed with a purple badge, a free tag hanging from it.
2. A short row of three cells with a gold coin floating above each one.
3. Two pink erasers, each with a gold coin floating above it.
4. A packet printed with a violet four-point star, a free tag hanging from it.
5. A cream coupon ticket with a dashed scissor-cut edge, the digit 0 printed on it.
6. Two identical small cream tags overlapping, a small red ×2 beside them.
7. Three pink erasers tossed in an arc as if juggled, a small green plus and the digit 3.
8. Two curved blue arrows chasing each other around a gold coin showing the digit 0.
9. Two blue badges popping up side by side, a small green plus.
10. A red running shoe leaping over a dark slate square, gold coins trailing behind it.
11. A ringed planet with three small green up-arrows rising beside it.
12. One pile of gold coins splitting into two equal piles, a small red ×2 above them.
```

Cut it:

```
python3 tools/slice-sheet.py --fine lemmas_b.png godot/art/lemmas 4x3 - 128x128 modifier_l handy_l garbage_l anomaly_l coupon_l double_l juggle_l d6_l topup_l speed_l orbital_l economy_l
```

## Rule Variants, sheet A (12)

```
Create a square image: a pixel art sprite sheet with 12 separate item illustrations in a grid of 4 columns and 3 rows. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 75% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps between the illustrations. No shadows, no glow, no grid lines, no frames, no cards, no borders, no labels.

Style, identical for all 12: crisp retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, ink #343A46 and their lighter/darker shades.
Every illustration is built around the same object: a plump cloth drawstring bag (the bag the player's digits come from), seen from the front, a little smaller than the cell; its colour, stitching and what sits around it show the rule it sets for a whole run.
A "cell" means a cream square tile with a dark outline; odd digits on cells are blue, even digits are red. A "Play" is a red round game token. A "Rewrite" is a pink eraser. A "Tool" is a small cream card printed with a wrench. A "badge" means a FLAT six-sided purple medal seen from the front, never a cube. A "Boss" is a round red wax seal. A "slot" is a small empty rounded frame. A "no-entry slash" is a red circle with a diagonal red bar. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 12 illustrations, in reading order (left to right, top row first):
1. A plain cream bag with a pink eraser tucked into its drawstring, a small green plus beside it.
2. A blue bag with a red Play token pinned to its front, a small green plus beside it.
3. A gold-coloured bag tipped over, spilling gold coins, the top coin showing the number 10.
4. A green bag with a red Play token and a pink eraser in front of it, a gold coin above each, and a percent sign crossed by a red no-entry slash.
5. A purple bag with an extra empty badge slot beside it and a small green plus, and a red Play token with a dark slash across it.
6. A brown leather bag with two Tool cards sticking out of its opening and an extra card slot beside it.
7. A dark blue bag with a small ringed planet orbiting it, a card slot beside it crossed by a dark slash.
8. A dark purple bag with a glowing crack in its side, violet four-point sparkles and one violet star coming out of the crack.
9. A grey bag spilling cells showing 1, 2, 4, 6, 8 and 9, and three cells showing 3, 5 and 7 crossed out with a red slash.
10. A black-and-white checked bag with four cells beside it showing 1, 2, 4 and 8, each cell twice the size of the one before.
11. A merchant's satchel with three cream price tags hanging from it, a Tool card and a small ringed planet peeking out.
12. A very wide flat bag with two pink erasers on top and a small green plus, a badge slot beside it crossed by a dark slash.
```

Cut it:

```
python3 tools/slice-sheet.py --fine variants_a.png godot/art/variants 4x3 - 128x128 draft proof capital efficiency abstract toolkit orbital anomalous composite binary merchant wide
```

## Rule Variants, sheet B (8)

```
Create a square image: a pixel art sprite sheet with 8 separate item illustrations in a grid of 3 columns and 3 rows; the bottom-right cell stays empty. All cells are the same size. Each illustration sits alone in the middle of its cell, filling about 75% of it, with wide empty gaps between illustrations so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps between the illustrations. No shadows, no glow, no grid lines, no frames, no cards, no borders, no labels.

Style, identical for all 8: crisp retro pixel art, each illustration drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Dark ink (#343A46) outline around every shape, 3–4 shading tones per colour, light from the top left. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, ink #343A46 and their lighter/darker shades.
Every illustration is built around the same object: a plump cloth drawstring bag (the bag the player's digits come from), seen from the front, a little smaller than the cell; its colour, stitching and what sits around it show the rule it sets for a whole run.
A "cell" means a cream square tile with a dark outline; odd digits on cells are blue, even digits are red. A "Play" is a red round game token. A "Rewrite" is a pink eraser. A "Tool" is a small cream card printed with a wrench. A "badge" means a FLAT six-sided purple medal seen from the front, never a cube. A "Boss" is a round red wax seal. A "slot" is a small empty rounded frame. A "no-entry slash" is a red circle with a diagonal red bar. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the illustrations.

The 8 illustrations, in reading order (left to right, top row first):
1. A bag with two identical cream tags hanging from either side, a round red wax seal sitting in front of it.
2. A bag balanced on top of a level scale, a blue chip on one pan and a red plus sign on the other, a small red ×2 above it.
3. A bag with a white die rolling out of its opening, three cells with different digits tumbling around it.
4. A bag stitched all over with plus signs, three small green up-arrows rising beside it.
5. A bag stitched all over with × signs, three small green up-arrows beside it, a ÷ sign crossed by a red no-entry slash.
6. A bag spinning in a whirlwind of digits, a small round red wax seal caught in the swirl.
7. A blue bag spilling only odd cells showing 1, 3, 5, 7 and 9 in blue, a small stair step beside them.
8. A spotless white bag with a single + sign embroidered on its front, a small red ×1.5 above it.
9. (empty: leave this cell fully transparent)
```

Cut it:

```
python3 tools/slice-sheet.py --fine variants_b.png godot/art/variants 3x3 - 128x128 stereo equilibrium random addition multiplication chaos repetition purist
```

## Upgrades (12): Planets and Moons

```
Create a square image: a pixel art sprite sheet with 12 separate round worlds in a grid of 4 columns and 3 rows. All cells are the same size. Each world sits alone in the middle of its cell, filling about 75% of it, with wide empty gaps between worlds so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No stars, no space backdrop, no shadows, no glow, no halo, no orbit rings, no grid lines, no frames, no borders, no labels.

Style, identical for all 12: crisp retro pixel art, each world drawn on a 64×64 pixel grid and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Each world is a perfect round ball filling a circle, a dark ink (#343A46) outline around it, 3–4 shading tones, lit from the top left with a darker crescent shadow on the lower right. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, orange #F5971C, cream #F3EFE4, ink #343A46 and their lighter/darker shades.
The first 6 are PLANETS: colourful striped gas giants, each a different colour, with digits drawn on their surface like continents or bands; odd digits are blue and even digits are red, on cream patches. The last 6 are MOONS: pale grey rocky moons, each with craters shaped like maths operator signs. No text and no letters anywhere; digits and maths signs only where a description asks for them. Do not number the worlds.

The 12 worlds, in reading order (left to right, top row first):
1. A dusty orange planet with a few random digits (7, 2, 9) scattered unevenly across its surface like stray rocks.
2. A red planet whose bands carry only even digits 2, 4, 6 and 8.
3. A blue planet with a band of digits 3, 4, 5, 6 running in order around its middle like a road.
4. A gold planet with the prime digits 2, 3, 5 and 7 set into its surface like gems.
5. A green planet carved into rising terraces like stairs, each terrace showing a digit 1, 3, 5, 7 (equal steps).
6. A purple planet with digits 1, 2, 4 and 8 on its surface, each one twice the size of the one before.
7. A grey moon with two craters, one shaped like a + and one shaped like a −.
8. A grey moon with three different craters, shaped like +, × and ÷.
9. A grey moon covered in craters all shaped like + signs.
10. A grey moon covered in craters all shaped like × signs.
11. A grey moon covered in craters all shaped like − signs.
12. A grey moon covered in craters all shaped like ÷ signs.
```

Cut it:

```
python3 tools/slice-sheet.py --fine upgrades.png godot/art/upgrades 4x3 - 128x128 planet_scatter planet_parity planet_sequence planet_prime_set planet_progression planet_geometric moon_simple moon_mixed moon_sum moon_product moon_difference moon_quotient
```

## Packs (5)

Packs are taller than wide (64×80 grid, saved 128×160).

```
Create a wide landscape image (3:2): a pixel art sprite sheet with 5 separate tall booster packets in one row of 5 columns. All cells are the same size. Each packet stands alone in the middle of its cell, filling about 80% of its height, with wide empty gaps between packets so nothing touches or overlaps.

Background: fully transparent (a PNG with a transparent background, no background colour at all), including all gaps. No shadows, no glow, no grid lines, no frames, no borders, no labels.

Style, identical for all 5: crisp retro pixel art, each packet drawn on a 64×80 pixel grid (taller than wide) and shown enlarged so every pixel is a sharp square block; no anti-aliasing, no blur. Each is a sealed paper booster packet seen straight from the front, slightly puffy, with crimped zig-zag top and bottom edges and a tear notch at the top, its contents printed big on the front. Dark ink (#343A46) outline, 3–4 shading tones, light from the top left, a soft paper sheen. Palette: blue #2F8FE8, red #F0544A, gold #F2B544, green #3DBB87, purple #8B64D6, cream #F3EFE4, ink #343A46 and their lighter/darker shades.
A "cell" means a cream square tile with a dark outline; odd digits on cells are blue, even digits are red. A "badge" means a FLAT six-sided medal seen from the front, pointy at top and bottom, never a cube. No text and no letters anywhere; digits only where a description asks for them. Do not number the packets.

The 5 packets, in order from left to right:
1. An orange packet printed with a fan of three small cream cards, each showing a wrench.
2. A dark blue packet printed with a ringed planet and a small grey moon beside it.
3. A deep purple packet printed with a glowing violet four-point star and small violet sparkles.
4. A cream-and-green packet printed with three cells showing 3, 5 and 8, one of them gold-coated and one cyan-coated.
5. A red packet printed with a big flat purple badge.
```

Cut it:

```
python3 tools/slice-sheet.py --fine packs.png godot/art/packs 5x1 - 128x160 toolkit_p orbit_p anomaly_p tile_p modifier_p
```

---

Every category now has a sheet prompt.
