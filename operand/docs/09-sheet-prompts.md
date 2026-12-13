# Sheet prompts: many assets in one generated image

Generate a whole category in a few images instead of one image per asset, then cut each image into
one game file per asset with `tools/slice-sheet.py`.

## How it works

1. Paste a sheet prompt below into the image generator, unchanged. Ask for a **square (1:1)** image
   and the largest size it offers.
2. Save the image (PNG if offered) as, for example, `tools_a.png`.
3. Cut it (run from the `operand` folder):

   ```
   python3 tools/slice-sheet.py tools_a.png godot/art/tools 4x4 64x64 128x128 recall probability ...
   ```

   `4x4` is the sheet's columns × rows, `64x64` the pixel grid each picture is drawn on, `128x128`
   the file size. The names go in reading order (left to right, top to bottom); `-` skips a cell.
   Each sheet below lists its exact command.
4. Open `godot/art/tools/_contact.png`. It shows every result with its name. If a picture landed
   under the wrong name (the generator swapped two), rename the two files. If one came out wrong,
   regenerate only that asset with a one-picture prompt, or regenerate the sheet.

What the cutter does: it finds the magenta gaps between the cells and cuts along them, so a
picture made of separate pieces (sparks, coins) stays together. It then removes the magenta,
snaps each picture to clean pixels and scales it up by a whole number. Tested on a sheet with
uneven gaps, misaligned cells, blur and colour noise: every cell landed under the right name,
99.96% of pixel shapes matched, and colours were within about 2%.

## Rules that make sheets come out clean

- **One category per sheet, at most 16 pictures** (4 × 4). Generators lose count past about 16.
- **Number the cells in the prompt but forbid drawing numbers**, so the order is clear and the
  art stays clean.
- **Flat magenta everywhere outside the pictures**, with wide gaps. The cutter relies on it, and
  no game art uses magenta.
- **No frames, cards or borders**: the game draws its own frame (card, hexagon, coin) around each
  picture.
- **Every picture shows its effect**, not just its name, in the game's own visual language (below).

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
python3 tools/slice-sheet.py tools_a.png godot/art/tools 4x4 64x64 128x128 recall probability star_chart charge toolbox weight variable iron crystal doubling_time coin_flip increment_tool erase copy liquidate gild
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
python3 tools/slice-sheet.py tools_b.png godot/art/tools 4x3 64x64 128x128 nullify double halve complement decrement construct retarget swap_targets lift parenthesis rounding
```

---

The other categories (Anomalies 19, Theorems 36, Bosses 36, Lemmas 24, Upgrades 12, Packs 5,
Rule Variants 20) follow the same template, in sheets of up to 16. They will be added here once
the Tools sheets have been tried.
