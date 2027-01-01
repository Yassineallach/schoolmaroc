# Glazaria: design direction

Reading this as: a landscape phone puzzle game for people who like calm logic, in the
visual language of a leaded-glass workshop, dial ENERGY 2 / RHYTHM 2 / MOTION 3.

The mood and rules come from the design analysis supplied for the project. Names, panes,
sound, wording and the art of the bench are original. The island models are CC0 kits, listed in
`assets/models/CREDITS.md`, drawn with this game's own materials.

| Decision | Reason |
|---|---|
| One pale board under the pane, with the island in soft shade round it, or the dark bench in the workshop | Coloured glass stands out on pale wood, and the eye goes to the brightest thing on the screen. |
| Painted surfaces in plain sunlight: soft over round things, deep shadows, worn bright edges, visible brushwork and no ink lines on the islands | It looks like a page of a storybook, gives stone, wood and glass their own feel, and costs less to draw than an outline round everything. |
| Coloured glass has straight chips, curved waves with a dark ridge and fine hairs, more of them on finished panes. Clear glass has only a trace | It reads as handmade glass, and it stays calm because the tones lie close together. |
| Each island keeps its own season of ground, rock, leaves and blossom | You can tell where you are before reading the name. |
| All forty islands are drawn by hand, each around one idea: a village, a rose garden, a fort on a cliff, a harvest between two towers, an observatory, a cathedral, then a harbour, a hill farm, a wood with toadstool houses, a moor of windmills, a stone circle in a moat, a stepped orchard, a formal garden, then a street of barrel makers, a market, a locksmith's yard, a building site, a street of candles, a house of mirrors, a fair, then a heron lake, a moor of odd stones, a walled watch, a broken aqueduct, a marsh with great scales, a ferry, houses under grassy mounds, then a snowball war, frozen falls, hot springs, igloos under northern lights, a ship in the ice, a frost fair, then an hourglass among dunes, a tree of blown glass, a street of lead lanterns, a drawing office of giant tools, a kiln by a stream of molten glass, a rose window in its scaffold, and a garden of glass trees before the last window. Snow lies on whatever points up | They are what everybody sees first, and one idea to an island is easy to remember. |
| Every island is a thin, broken plate of land: large grey slabs with worn, pale edges along its rim, which hang down in tall columns and end in a few points, with the turf of the ground growing over their tops and hanging down in ragged strands (`turf.gdshaderinc`, blue in the vertex colours of `rocks.glb`), crags, islets and rubble beside it, with a painted sky all round. Woods stand close together, with bushes and stones at their feet and along every edge; `tools/sow.gd` sows them where they block no way and hide no pane or landmark. Soft shade under everything, and the light of lamps, are painted into the ground. Turf is a sunlit yellow green, and bushes are heaps of round lobes in the same green, so that the darker trees stand out. A carpet of small leaves with dots of flowers grows over the turf in patches and creeps over the edges of the paths (painted in `ground.gdshader`); slabs lie in the earth, and chiselled stones, ragged leaves and beds of flowers line it (`_edge_paths`). Snow, sand and ash keep only the stones. Leaves, turf and bushes belong to the season of the island, clouds and light to its chapter. A thin golden beam stands on each pane still to be mended | Height, depth and warm light make a place out of a board of panes. Models and paint are our own. |
| The seven islands of the Old Town are packed with white plaster houses under clay tiles, round towers with timber galleries, tiled garden walls, white gates and blue-grey flagstones. Houses lean against each other, hang over the rim and stand on rocks beside it; a few windows are small leadlights. `src/world/town.gd` builds them and `tools/settle.gd` finds their places where they block no way, no bridge and no view of a pane | A town reads as one only when its roofs crowd together. The landmark of each island still stands in the open. |
| Night falls on The Long Night and the seven islands of the last chapter: open indigo sky full of small stars, blue-violet shade, and lamps whose warm light falls on walls, trees and rock as well as on the ground (`lamp.gdshaderinc` reads it from the painted map, so no real lights are needed). Pale gothic ruins stand along their edges: pointed arches, broken arcades, spires, and chapels whose windows are lit leadlights (`src/world/gothic.gd`, placed by `tools/settle.gd`) | Cold shade makes warm light glow, and old windows shining in the dark are what this game is about. |
| Bridges to and from the towns and the night islands are of stone (`src/world/stone_bridge.gd`): round arches and a mosaic in the deck there, pointed arches, pierced rails, lanterns and a lit rose in the deck here. Long ones have a pier with bays, which stands on a floating rock. They are laid stone by stone when an island opens; one walks on the same strip as before | A bridge is the reward for an island, so it should look built, and by the people one is about to visit. |
| Masons' Terrace is a hill of white terraces, 3.2 and 6.4 m high to the west of its street and 2.6 and 5.2 m to the east. `Arcade` builds their walls: round arches with doors, leadlights and lanterns, a parapet, and stairs on arches of their own. The street stays level, so the bridges at both ends do too | Height is what the town lacked. Levels rise away from the camera, so nothing hides the player. |
| The other towns and The Wren Gardens stand on hills of their own shape: water that falls between twin stairs (12), a street of stairs beside a mill hill (13), a horseshoe round the market (14), a keep climbed in a zigzag (15), a round hill climbed in a spiral (17), two mirrored wings (18), a hill in rings with the windmill on it (19) | One shape eight times would read as a pattern. Panes are numbered by how far one walks to them, so the last ones wait at the top. |
| The Landing is a green hill, not a town: raw rock under turf in levels of 2.2 to 4.8 m, worn slabs between boulders for stairs (`face: "cliff"`, `wild` stairs in `Mason`), and a stream that falls twice on its way to the rim. A balloon boat is moored where the player arrives | The first island should promise height at once, and stay soft and wild where the towns are white and built. |
| The next five islands rise on the same raw rock, each in a shape of its own: curved rose terraces with a double fall (2), a fort climbed in three steps to its lookout (3), harvest fields in steps below the towers (4), a mountain with the dome on its peak (5), twin stairs round a fountain and one great stair to the cathedral (6) | The first chapter is one landscape, and each island in it still has one idea. |
| Islands 7 to 12 follow: a cliff town over the quay with the lighthouse on a rock of its own (7), a round pasture hill climbed in rings (8), ledges in the wood where the stream falls (9), a windmill on each of three hills (10), the stone circle on the crown of a hill below the window (11), three steps of fruit trees and a fourth across the road (12) | The landmark stands where the climb leads, so one sees the goal from the bridge. |
| Islands 21 to 27 follow: a lake in the crook of a hill, fed by a fall (21), the ring of stones on a spur below the window (22), a fort whose court lies on the hill behind its wall, the outer gate below (23), a river that leaps twice down to the broken aqueduct (24), ponds as a stair of water (25), the ferry's river out of a tall cliff (26), the hollow tree on the crown of a round hill with doors in its slopes (27) | Each keeps its landmark, now where the climb or the water leads. |
| The winter islands, 28 to 33, follow: two hill forts with a scowling pine each, facing over the ice (28), a cliff frozen in two steps over its pond (29), warm water that falls from basin to basin below the bath house (30), the observatory on a round summit (31), a village up the slope and a lighthouse on the cliff over the ice (32), the ice castle on its own hill beside the fair (33) | Each keeps its landmark. The Long Night keeps its towers, chapel and broken walls. |
| The night islands, 34 to 40, follow: a spring that falls from the mesa to the oasis (34), the glass cone on a hill over the market (35), rows of houses on two ledges with the street between them (36), the great drawing on the hill above the drawing office (37), molten glass that leaps twice down the hill (38), the round window in a yard under the scaffold (39), two rivers that fall on either side of one great stair (40) | Each keeps its landmark. The ruins were set again by tools/settle.gd to fit the new shapes. The last island is the only one that is its own mirror image. |
| The Green Shallows (7 to 13), the Old Town (14 to 20), the Wild Reach (21 to 27) and the Winter Shelf (28 to 33) have had the second pass, with Ringstone Isle (11) as its sample: the great window has its own place on each island (quay, field, clearing, compass, orchard ledge, water garden, waterside, market square, yard, street, terrace, lake shore, fort court, river bank, ferry landing, end of a battlefield on ice, harbour) instead of the top, one landmark has the summit to itself, lawns stay open (`greens` in the drawing), and far islands with ruins (`vistas`) and the next real island fade into haze (`near`, `far`, `curve` and `veil` of its sky) | One thing to look at in each place, a window that is not always at the back, and a world that goes on beyond the island. |
| Paving, turf, rock and brick have depth (`relief.gdshaderinc`): the view ray walks into a height picture, so slabs stand above their joints and throw small shadows. Phones cannot split triangles, so nothing moves in the outline | Painted joints look flat as soon as the camera moves. |
| Shapes are of medium detail: stone, wood and steps have rubbed edges (`MeshKit.fine`), round things have enough sides to look round, and rocks near the player are sculpted (`melt` in `tools/models/rocks.py`): stacked blocks melted into one body, large flat faces with worn edges, and the light of a far denser shape. Rocks of other islands, shadows and Battery use light shapes; a phone that falls behind gives the sculpted ones up first | One sees the hero and what stands near them from close by, so that is where detail pays. |
| A tuft of leaves takes the sun and shadow of one point just outside the crown (`crown.gdshader`) | Real shadows cut the flat leaves into hard stripes; this way a treetop reads as soft round clumps. Light and dark leaves are painted into the tuft (`story_tuft.png`), the core behind the tufts wears the same leaves so that no gap shows, and leaves on the sunny side turn warm. Bushes wear the same tuft. A fir is a dark core under folded branches that hang and lift at the tip (`story_fir.png`, whose blue channel is the wood). |
| Lamps, lit windows, fire, lava, crystals, beams and stars are brighter than white and bloom; snow and white walls stay below that limit. `flare()` lifts the strongest channel most, so amber stays amber | What shines should be what matters: glass and light. |
| On Battery both are off. On Balanced a phone that falls behind gives up depth and sculpted rocks, then picture size, then bloom, then shadows | Smooth walking matters more than any effect. |
| No crag and no wood stands between a pane and the resting camera. A test looks along the line | Height must never hide what there is to do. |
| The story is a letter, one note for each great window, one line for each chapter and a name for each hidden pane. A note lies at the foot of the islands and stops nothing; only the letter and the ending take the whole screen, and a tap goes on. The journal keeps every one (`story.gd`) | Whoever only wants puzzles loses no time to it, and whoever wants the story can read it again. The names give a reason to look for the hidden panes. |
| Things on the islands move by themselves: wheels, windmills, a carousel, boats, a ferry, herons, steam, flames, flags and northern lights. All of it is slow and small, and Reduce motion stops it. The northern lights show only under a sky with stars and thin out near the camera (`aurora.gdshader`) | An island feels lived in, and nothing pulls the eye from the panes. |
| The hero is a young glazier of folded paper: flat facets, pale lines along the folds, a cape that runs from red to amber (`art/glazier`). `hero.gdshader` lights it softly, because its light and shade are painted | Facets and lines look like a leaded window, and the bright cape is easy to find on a green island. |
| Nothing stands between the player and the hero. Trees in the way dissolve as a whole and keep their trunks, houses and windows open around him, and whatever is right before the camera goes (`see.gdshaderinc`). Behind a terrace the camera rises by itself. Low things stay, so that it is clear where nobody can walk | The hero is always seen, from every side |
| Every island from the seventh on has one landmark, and every chapter a sky | With forty islands, a tower or a windmill is remembered better than a name. |
| The islands hang inside one painted sky without a horizon: rose and gold heaps with pale rims on the side of the sun, a pale middle, open blue on the other side. Closed islands stand in the haze like shadows, with a few clouds over them | A sea of cloud below, flat or with real heaps, always ended in a line that looked like a wall round the world. A painted sky has no edge, and the walk ahead can be guessed at through the haze. |
| Islands are bright before their great window is mended, and only a little cooler | At half their colour, new islands looked dull, which is most of what a new player sees. |
| Light from the upper left, everywhere | Lead, solder, jewels, paper and props share one light, so they lie on one bench. |
| Lead turns to brass when a pane is solved, and a whole window to silver, then gold | The reward is a change of material, seen at once and without words. |
| Paper, wax and slate for every panel and button | Paper holds words, wax is the main action or the active tool, slate holds tools. Edges wander by a unit or two, as if cut by hand. |
| Ivory panels with dark ink | The rules are the thing you reread most, so they get the strongest contrast. |
| One accent, amber | It marks the active tool, the main action and the next pane. Nothing else. |
| Eight colours of glass in four palettes | They are content: the player's glass. Clear keeps its colours at least 12 apart (OKLab x 100) for every kind of colour blindness; Jewel falls to 2.4. The interface never uses them. |
| Grenze Gotisch for titles | A blackletter hybrid, the lettering of old window inscriptions. |
| Alegreya Sans for text | Drawn for long reading, warm, and clear at small sizes. |
| The app icon is one flower of leaded glass in a Gothic quatrefoil with a pale rim, on night blue | It shows what the game is about, a finished window, as one jewel. A bird or the hero would promise another game. The pale rim keeps its shape at 48 pixels. |
| Lead line as the motif | Dark came with a thin highlight frames the board, the samples and the window art. |
| Small cut corners | Cut material, not plastic. Rules and the name of a pane are written on scrolls, so they never look like tools. |
| Mistakes wait 0.45 s and leave with the next touch | A half-done stroke is never scolded. Only work that no further lead can repair is marked. |
| Check answers in steps | First yes or no, then the earliest wrong step, then an offer to go back to before it. The player chooses how much help to take. |
| Glass lights up when a piece fits | Feedback without a scolding red mark. Dull glass also carries a scratch texture, so it never relies on colour. |
| One table for every duration and curve | `src/ui/motion.gd`. What happens often is short and small, and solving is the brightest moment. See Motion below. |

## Layout

The game is landscape only and turns with the phone either way up. A pane has three columns.
Left: Back in the corner, the tools as loose paper tiles, the colours in a ring round "a new colour for
each piece" with the eraser below, then Undo and Redo. On pages of 1500 units or more the tools stand
in one column beside the ring, otherwise two by two above it. Middle: the pane on its board. Right:
Check progress in the corner, one scroll for each rule, what the game has to say, and a small scroll
with the difficulty and the name of the pane, which opens everything else.
A rule's scroll shows a small glass picture, its name and its sentence. The picture of a size rule is
exact: full colour for cells a piece must have, pale for those it may have. When the scrolls do
not fit, all of them drop the name and shrink the picture.
If a small screen cannot fit every rule, the rule list scrolls. Lists stop growing at 1240
units and stay centred. Every page keeps clear of the camera cutout.
From 150% text, Undo, Redo and Check share one row at the lower right, the rest of that column
scrolls as one, and
settings and rule cards use one column. Left-handed swaps the sides of every screen with thumb controls.

## States without colour

| What | How it differs |
|---|---|
| Rule | Plain, a tick when the board obeys it, a red pen frame and an exclamation mark when broken |
| Difficulty | Clear is a disc, amber a diamond, ruby a hexagon, each with its number |
| Pane in the journal | Blank when open, half filled when started, full glass when restored |
| Mistake on the pane | A pen line round the piece and a cross beside the clue, or on the piece when no clue is to blame |
| Colour of glass | With patterns on: bars, stripes, dots, slants, a grid, rings, zigzags or crosses |
| Neighbouring pieces | Lead between them, and never the same shade |

## Motion

- No effect holds up a touch. What a touch changes is changed in the same frame, and the picture
  follows. A touch during a celebration ends it at once, tells all its news and still does what it
  would have done. On the way down to an altar there is nothing to touch yet, so a touch opens the
  pane straight away and lays nothing.
- Marks are strokes of a red pen: a frame round the broken rule, a line round the piece, a cross beside
  the clue. They come one after another, 0.4 s apart, so that the eye can follow, then stay until the
  next touch. The glass shows through them. A rule that is broken, and Check when something is wrong, shake
  their heads once. Nothing flashes, and nothing is taken away. Fixed lead glints and the pane gives by 4 pixels,
  as anything that is nailed down does when it is pushed.
- Everything on the bench behaves like its material. Lead is laid hot, throws a few sparks and cools.
  Colour runs through a piece as one front from the finger on, and glass that is wiped away breaks
  into slivers. A pane comes to lie on the bench, then its clues are put on from the upper left.
- A piece that has come to fit gets one gleam, and one note of a scale that climbs with every piece
  that fits. Undo and redo earn none. It says that the piece obeys its rules,
  not that it is where the answer has it.
- Pieces that come to fit one after another make a run. The lead round each lights up and chips of its light
  rise, more of them the longer the run. From the second on a paper tag counts it, and at 3, 6, 10, 15 and 21
  every piece that fits answers. A mistake or an undo ends the run without a word.
- A lead that closes a piece snaps shut, with a sound and a few sparks of its own.
- A solved pane gets a wax seal, then its glass drops into a strip with a place for every pane of the
  island. A wedge on the strip marks how many the next bridge takes. From 150% text the strip is left out.
- Buttons are pressed flat and spring back, swell a little under a mouse, and shake their heads when they are
  off. Icons nod, and pages and notes come in with some weight. All of it is short: under half a second, and at
  most 170 bits in the air. Bits and bursts are used again rather than made anew.
- Only the button that leads on breathes, once in six seconds, and only while nobody is at it. It has a warmer
  sound than the others.
- Blows are felt: the seal knocks the pane down by 6 pixels, and the camera gives once when the hero lands, a
  hidden pane is found, or a window lights up. It gives downwards and comes back. It never rattles.
- Solving: in the frame of the last touch every glass is whole, the lead is brass and all of the pane
  flares. As that dies down, solder runs along the seams from the last touch, the pieces light up from
  top to bottom, and each rings a bell, the largest the lowest.
  The colours of the pane fall on the wood to its lower right, away from the light.
- On the islands a ring shows where a tap sends the hero, and signs grow out of their altars. Each boot that
  comes down has its sound and its dust, for grass, stone, wood and snow. The camera looks a little ahead of a run. A bridge is laid plank by plank, and the hero jumps for joy when a pane lands.
- Every altar holds its pane as it is: its outline, and the leads and colours laid so far. The
  camera goes down until that pane is as large as the one on the bench and lies in the same place,
  and only then does the bench fade in round it. The way back is the same in reverse. The pane
  grows by the same share in each frame, so the end of the way does not rush.
- Back on the island the pane flies into its window, lights fly on from there to the count, and it goes up as they
  arrive. A window
  that reaches a new stage sends a wave of its colours over the island.
- With "Reduce motion" nothing travels, grows, flies or gleams. Marks and panels fade, the seams swell once
  together, and the news of the islands comes in words.

## What makes a good pane

- A person can finish it by looking at one piece at a time. A guess ahead ("this shape would leave a
  corner over") is rare: at most one on an easy pane and five on the hardest.
- An idea shows before the first touch: clues that lie in a pattern, clues that all say the same, very few
  clues, or an answer that repeats when the board is turned. When only the places of the clues repeat,
  the answer does not, so the pattern pleases the eye and gives nothing away.
- Three rules and kinds of clue, seldom more, and never so many clues that the board is crowded.
- The difficulty is the effort of that person, not of the computer that made the pane.
- An island climbs from its first pane to its last, with an easier one after every second step.

## On the bench

A pane lies on one pale board with cut corners, as high as the screen and at least nearly square. Its
wood has another tint for each bench. Round it lies one soft, dark picture of the island. It is taken
once, at 320 by 180, so the islands need not be drawn while a pane is open. A pane opened from the
journal on an island that is not built has only the sky.

A lead knife lies at the edge of the board by the rules and a flux brush at the other one, where there
is room. Other props never lie on the pane, a button or bare words. `BenchTop` searches for free places,
lets a prop slip partly under a paper card or past the edge of the screen, and leaves it out when there
is no room.

Lead is dark metal between two ink lines, with one bright streak on the side of the light. Its corners
are square and mitred. It turns to copper when the pane is solved. Lead never bends round a crossing:
that would look as if a piece went on through the corner. Paper, wax and slate have a black ink line
of uneven width and small round corners; the board has none, only a darker edge.

Open lines are small white dashes with a dark edge; joined cells keep only a tick at each end. Numbers,
small shapes and jewels lie straight in the glass with a dark rim. Signs on the lead are square tiles,
and Delta is dark so that it is not taken for Gemini. In high contrast the lead is black with a
white edge, which shows on clear and on dark glass.

The air over the bench moves while a pane is open: the shadow of a branch sways, or on the benches with
a candle its light flickers, and dust drifts through. It is slow, low in contrast and never crosses
the glass or the paper. Pages for reading keep a still bench.

## Ads

- Rewarded ads are offers: the button names the reward, is there only while an ad is loaded, and asks first.
  Check, Show me and Go back stay free.
- Interstitials come only when the results of a pane are left, before the walk back, so nothing cuts into
  a window lighting up or mist lifting. None before the first island is restored, and none in the workshop.
- A question about an ad ignores taps outside. Back means "No thanks".

## Touch rules

- Buttons are at least 48 dp (96 units). Three things are smaller so that they fit without
  scrolling: note keys and glass swatches (at least 36 x 30 dp, usually 39 x 34 to 42 x 42) and rule rows on
  panes with many rules (at least 29 dp high).
- Both, the first tool, decides by where the touch starts. The middle half of a cell paints.
  Beside a line, a drag along it lays lead and a drag across it paints.
- Cells painted in one stroke become one piece and lose the dashes between them. Painting over
  a cell of another piece takes that cell. Lead appears where two painted pieces meet, and
  lifting it makes them one.
- A tap paints or clears one cell. Two quick taps fill whatever the lead encloses.
- The number above the finger is the size of the piece being painted.
- Two fingers move and zoom. A second finger that lands early takes the stroke back. One that
  lands 0.3 s into a stroke is a resting palm and is ignored.
- One stroke is one undo step.
- A drag that starts on a button still scrolls the list it sits in.

## Where this differs from the analysis document

- The tools, pane and rules sit where the document puts them. Undo and Redo are at the
  lower left, as in the game the document describes.
- Boards hold at most 10 x 10 cells, and the island panes at most 90. The document suggests
  going beyond, but also notes that late panes have around 60 cells.
- Rules the document marks as unclear were given one exact meaning, listed in `README.md`.
- Solitude and Mingle follow the rule cards of the game the document describes, not the document,
  which allows an empty piece in the first and joins two bank shapes in the second.
- Sharing uses a text code in place of Steam Workshop, which does not exist on Android.
- There is no language setting while English is the only language.
- A journal lists every pane found so far. The document names missing navigation as a weakness.
