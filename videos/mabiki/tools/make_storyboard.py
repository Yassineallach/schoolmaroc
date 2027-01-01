"""STORYBOARD.md from the scenes below and the narration's own files (texts and lengths are read, never retyped)."""
import os, wave
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '')
V = lambda n: open(D + f'audio/{n}.txt', encoding='utf-8').read().strip()
def L(n): w = wave.open(D + f'audio/{n}.wav'); return w.getnframes() / w.getframerate()
# (code, clips, title, what we see, how it moves, words). Code '=' : no new picture. '*' after the title: a living picture.
ACTS = [
('Éclaircir les semis', 'What the practice was, and the farming word that explains it.', [
 ('M01', [1], 'The circle', 'A farmhouse at night. A newborn wrapped in cream cloth lies on a quilt; a whole family kneels around it and nobody touches it.', 'Only the white bundle shows in the black. On « Au Japon », the light widens and finds the silent faces one after another.', 'Japon'),
 ('M02', [2], 'The age of Edo', 'A bright dawn over a plain of fields, thatched farms, a road with travellers, a small castle far away.', 'The sun rises over the plain. On « diffusée », smoke rises from one roof, then the next, then all of them.', 'Edo'),
 ('M03', [3], 'One in three', 'Three identical straw baby baskets in a row, each lit by its own small lamp.', 'The three lamps burn. On « une vie sur trois », the third one goes out in a thread of smoke. Its basket stays in full view, without its warm colour.', '—'),
 ('=', [4], 'The map', 'Japan drawn in chalk on black paper. I draw this one: no image needed.', 'Embers light up in the north-east, then in the south-west, each on its word. The centre glows very faintly.', '—'),
 ('M05', [5], 'They loved their children', 'The family in daylight on the veranda: the father carries his small daughter on his back, the mother ties her son\'s hair.', 'Sunlight and moving leaves. On « une autre logique », the field behind them turns green. The family stays in full light.', '—'),
 ('M06', [6], 'The word', 'A large blank sheet on a low desk, a brush, and a clay pot of seedlings.', 'The brush writes 間引 stroke by stroke on « mabiki ». The seedlings turn green on « semis ».', 'Mabiki'),
 ('M07', [7], 'Too close together', 'Very close to the ground: crowded seedlings, and a hand that pulls one out.', 'The hand comes in from the corner and lifts one seedling on « arracher », and its green goes out between the fingers.', '—'),
 ('M07b', [7], 'The whole field prospers', 'The same field in full sun, the plants large and well spaced.', 'Green runs along the rows to the horizon on « prospère ».', '—'),
 ('M08', [8], 'The bowls', 'Seven wooden bowls in a row by the hearth, the mother\'s ladle above them.', 'Four empty bowls are wiped away like chalk, one by one. The three that are left steam in the firelight.', '—'),
 ('M09', [9], 'The parents', 'The faces of the father and the mother, very close, lit from below by the hearth.', 'The firelight wavers on their faces and in their eyes, then sinks.', '—'),
 ('M10', [10], 'Behind every window', 'A village street at night: one woman alone with a lantern, and a row of dark paper windows.', 'Her lantern is the only light. On « le reste de la population », the windows light up one by one, a family behind each.', '—'),
 ('M11', [11], 'Two bundles', 'Through a half-open sliding door, two identical bundles side by side.', 'The lamp shows only one. On « les jumeaux », the light reaches the second, exactly the same.', '—')]),
('La décision', 'Who chose, who weighed in, and what happened that night.', [
 ('M12', [12], 'Keep or return', 'The midwife kneels, the bundle in her arms, and looks at the family. Behind them, a closed paper door.', 'The flame trembles during her question. On « renvoyer », the door behind them slides open on white mist and the flame leans towards it.', '—'),
 ('M12b', [12], 'The world of spirits', 'The door of the house open on white mist and black trees.', 'A small warm light leaves the lamp, crosses the doorway and fades in the mist.', '—'),
 ('M13', [13], 'Everyone has a say', 'The parents in front, the grandparents behind them, then relatives, then the villagers at the open door.', 'The firelight widens from the parents to the grandparents, then to the relatives, then to the village, each on its word.', '—'),
 ('M14', [14], 'The neighbours', 'In grey daylight, two neighbours talk to the couple at their gate. The mother holds her round belly.', 'The neighbours lean closer to each other over the gate, and dry leaves blow between them and the couple.', '—'),
 ('M15', [15], 'A load for the village', 'Six villagers carry a long pole loaded with rice bales up a path. At the top, a couple waits with their many children.', 'The pole bends lower and lower with each step. On « charge », it bends the most and dust falls from the bales.', '—'),
 ('M16', [16], 'The gifts', 'Villagers kneel with presents (rice, cloth, dried fish, a string of coins) around a sick child.', 'The gifts draw themselves in chalk on the floor, one after another, on « des présents de valeur ».', '—'),
 ('M17', [17], 'The tenth child *', 'The same room, the same visitors, years later: ten children, smaller gifts, tired faces.', 'M16 turns into this picture on « dixième enfant ».', '—'),
 ('M18', [18], 'The knot', 'Two hands tie a cloth band around the bundle.', 'The picture starts in black and grey. On « accepté », the warm colour comes into the cloth and the hands, and stays.', '—'),
 ('M19', [19], 'Two hands', 'The midwife faces us and holds out her two open hands.', 'A small flame stands in one palm for « mettre au monde ». It leans across to the other palm, and only smoke is left on « ôter la vie ».', '—'),
 ('M20', [20], 'Alone', 'A woman in labour, seen from behind, dressed, holding a rope that hangs from a beam. Her mother tends the fire at the back of the room.', 'The rope tightens and loosens like a breath. On « leur mère », the fire flares up and shows her mother.', '—'),
 ('M21', [21], 'Her own hands', 'The same woman alone at the end of the night, seen from behind, head bowed.', 'The first light of day slowly comes through the paper window onto her back. Nothing else moves.', '—'),
 ('M22', [22], 'What was withheld', 'An empty room: a folded blanket, a bowl, a water jug, a lamp.', 'The lamp goes out in a thread of smoke on the first sentence. Then the blanket, the bowl and the jug are wiped away like chalk, one by one, on their words. The act itself is never shown.', '—'),
 ('M23', [23], 'The rich man\'s gate', 'Snow at night, a basket in front of a great gate; a woman with a lantern in the opening.', 'Snow falls in front of the closed gate. On « l\'adopte », it opens: warm light reaches the basket, and a woman stands there.', '—')]),
('Rendre l\'enfant', 'No funeral, the river, the floor of the house.', [
 ('M24', [24], 'The empty place', 'A small village cemetery at dusk, a lamp and incense before each stone, and one bare patch of ground.', 'The lamps light up one after another. No lamp comes to the bare patch.', '—'),
 ('M25', [25], 'The river', 'Seen from behind, a couple on a misty bank at dawn. A small closed straw parcel drifts away.', 'The parcel leaves with the current and the mist closes over it.', '—'),
 ('M26', [26], 'The souls', 'A very wide river under the moon, going into the distance.', 'Small lights rise from the water. On « plus simplement », they go out: only dark water is left.', '—'),
 ('M27', [27], 'Under the floor', 'The house cut open from the side: the family asleep, and the earth under the floorboards.', 'A small light glows under the planks. On « revenir », it climbs and settles beside the mother.', '—'),
 ('M28', [28], 'Out of reach', 'In daylight, a medicine shop with a wall of small drawers, and a farmer who opens his hand on three coins.', 'The drawers slide open one after another, higher and higher, on « remèdes » and « instruments ». Then they all shut, and only the three coins shine.', '—'),
 ('M29', [29], 'The refused packet', 'Husband and wife sit apart. She turns her face away and pushes a small folded paper packet back to him.', 'Her hand and the packet slide across the floor towards him on « déshonorants ».', '—')]),
('Devenir une personne', 'When does a human life begin? Each society answers differently.', [
 ('M30', [30, 31], 'Three thresholds', 'Three doorways in the dark: a pregnant woman, a mother with a newborn, a child of seven.', 'Only the outlines at first. On clip 31, each door lights up on its word: « conception », « naissance », « plus tard ».', '—'),
 ('M31', [31], 'A place among others', 'Villagers in a circle around a sunken hearth, with one empty mat facing us.', 'The firelight goes round the faces and stops on the empty mat.', '—'),
 ('M32', [32], 'The first face *', 'The same circle: the mat is taken, the mother sits there with her baby.', 'The cloth opens on « garder l\'enfant ». We see a baby\'s face for the first time in the film, and the villagers\' faces warm up one after another.', '—'),
 ('M34', [33, 34], 'A stone for silkworms', 'A small stone under a mulberry tree. A woman puts incense in front of it; cocoons on trays behind her.', 'Smoke rises, and white moths come out of the dark on « vers à soie ».', '—'),
 ('M34b', [34], 'Even for insects', 'In daylight, a farmer kneels at the edge of a ploughed field, in front of a small stone with rice cakes and incense.', 'Dragonflies, crickets and beetles draw themselves in charcoal above the turned earth and fly away.', '—'),
 ('M35', [35], 'No stone', 'On a misty morning, the stone of the silkworms, the stone of the insects, then a bare place in the grass.', 'The mist lifts from left to right: a stone, a stone, nothing. In the bare place, the chalk outline of a small bundle begins to draw itself, stays unfinished, and blows away.', '—'),
 ('M36', [36], 'Between two worlds', 'A child of five on a small bridge: village on one side, mist on the other.', 'The child is only a chalk outline at first and fills in little by little. On « esprits », the side near the mist turns back to chalk dust.', '—'),
 ('M37', [37], 'The first bath', 'The grandmother bathes the baby in a wooden tub.', 'Water moves in the light. A little warmth stays on the child.', '—'),
 ('M37b', [37], 'The first haircut', 'In the morning, the father cuts the hair of a one-year-old on the mother\'s knees.', 'A lock falls onto the white paper. Sunlight comes in across the floor and reaches the child.', '—'),
 ('M38', [38], 'The straw hat', 'A father and a mother kneel before their grown son\'s straw hat on the wall, his hoe and his sandals.', 'On « adolescent », the incense smoke and a few chalk lines draw the young man under his hat, then he fades.', '—')]),
('Deux ou trois enfants', 'The small family as the good family.', [
 ('M39', [39], 'Behind the doors', 'Dusk: two small farms with a little plot each, and a large one with wide fields. A family stands in each open door.', 'The doors light up on their words: two children on « deux », three on « trois ». On « plus de terres » the light runs over the wide furrows, then the large door opens its light on five children.', '—'),
 ('M40', [40], 'Like dogs *', 'A couple walks past a long pale wall with seven children in a line. Two neighbours look down on them from a raised veranda.', 'Their shadows walk along the wall behind them. On « chiens », the shadows turn into two dogs and seven puppies.', '—'),
 ('M40b', [40], 'The shadows', 'Two dogs and seven puppies in a line, as plain black silhouettes.', 'Used only for the shadows on the wall of M40, never shown alone.', '—'),
 ('M41', [41], 'One or two', 'The grandmother raises two fingers. Behind her, two children sleep under one quilt, with an empty place beside them.', 'The light touches the first finger and the first child on « un », the second finger and the second child on « deux ». The empty place stays empty.', '—'),
 ('M42', [42], 'One parent, one child', 'The father teaches his son to plait straw rope; the mother gives her daughter a bowl of rice. Between them, one oil lamp and a rice box that is almost empty.', 'The rope glows on « temps », the last rice in the box on « ressources ». The flame sinks on « limités », then the light gathers on the two children on « chaque enfant ».', '—'),
 ('=', [43], 'The field again', 'M07 returns. No new image.', 'The pulled seedlings lie grey in the furrow. The row that stays is green.', '—'),
 ('M44', [44], 'Small hands', 'Spring: the parents and their two small children stand in a flooded rice field, with seedlings in their hands.', 'Ripples run over the water and the young rice moves in the wind.', '—'),
 ('M44b', [44], 'Strong hands *', 'Autumn, some years later: the same field, the same four people in the same places, the children tall and strong.', 'On « grandissent vite », the children grow where they stand and the field turns to gold around them. On « prospérité », the sheaves by the house light up.', '—'),
 ('M45', [45], 'The frail one', 'At night the mother rocks a very small closed bundle. Around her the loom has stopped, the hearth is nearly out and her daughter waits with an empty bowl.', 'The night passes while she rocks: the embers go out one by one, the lamp burns down, and the paper window turns from black to pale dawn.', '—'),
 ('M46', [46], 'The small sandals', 'Five pairs of children\'s straw sandals on a wooden step, from the largest to the smallest. Beside them, a sixth, tiny one is still being plaited.', 'The two smallest pairs are wiped away like chalk. On « perdre des ressources », the unfinished sandal comes undone and its straw blows away.', '—')]),
('Les signes', 'What the family looked for in a newborn.', [
 ('M47', [47], 'Seen from the cradle', 'We lie where the baby lies: a ring of four faces leans over us.', 'The faces come out of the dark one by one, then their eyes catch the light together on « les mêmes critères ».', '—'),
 ('M48', [48], 'Too early', 'A very small bundle fits in the grandmother\'s two palms. The straw basket beside her is much too large for it. Snow lies at the window.', 'Snow falls in the window. The flame trembles and nearly goes out on « faibles », then holds on.', '—'),
 ('M49', [49], 'The look', 'The midwife lifts a fold of the cloth. We see only the faces of the family.', 'The chalk uncovers the bundle, then the four faces that look at it.', '—'),
 ('M49b', [49], 'They look away *', 'The same scene a moment later: nobody looks at the bundle any more.', 'On « très peu de chances d\'être gardé », one face after another turns away. The mother is the last.', '—'),
 ('M50', [50], 'The omen *', 'Through the open door, a bare tree on a hill under the moon. Inside, a closed bundle and a loose cord on a cloth.', 'On « cordon », the cord glows. On « l\'annonce », it leaves the cloth like a chalk line, goes out through the door and hangs on the branch, where its loose end swings in the wind. On the last sentence a cloud covers the moon.', '—'),
 ('M51', [51], 'The demon child *', 'A closed bundle by a lamp, in front of a large, empty, lit wall.', 'Its shadow grows on the wall. Two tiny teeth shine in it on « dents », and two small horns grow on « démons »: a wink to your film on the oni.', '—'),
 ('M52', [52], 'Twins', 'The mother holds a bundle in each arm. Her husband stands in the open doorway.', 'The chalk uncovers the first bundle, then the second. On « trompé son mari », the paper door slides shut in front of the husband.', '—'),
 ('M53', [53], 'Animal births', 'A cat and six kittens in the straw, in full sun. Behind them, on the paper screen, the shadow of a pregnant woman.', 'The kittens appear one after another on « autant de petits à la fois », and the straw moves around them.', '—'),
 ('M54', [54], 'The woman by the pond', 'A woman kneels by a pond in the moonlight, with four bundles in a basket. The water shows her reflection.', 'Small ripples cross the water.', '—'),
 ('M54b', [54], 'The fox in the water *', 'The same picture, but the reflection is a fox in the same kimono.', 'On « déguisés en femmes », a ripple crosses the reflection, and when the water is still again it shows the fox.', '—'),
 ('M55', [55], 'The balance', 'A wooden balance: a toy horse in one pan, a cloth doll in the other.', 'It leans to the horse on « préféraient les garçons », then slowly comes back level on « équilibre ».', '—'),
 ('M56', [56], 'The third son', 'Two brothers sleep under one quilt. A third small pillow lies beside them, empty.', 'Moonlight touches the first son, then the second on « déjà deux fils ». On « de trop », the third pillow is wiped away like chalk.', '—'),
 ('M57', [57], 'The unlucky day', 'A fortune-teller\'s round board with the twelve animals of the calendar, seen from above.', 'The light runs around the ring from animal to animal, slows down, and stops on the horse on « année néfaste ». The sticks tremble in the hand.', '—')]),
('La maisonnée avant tout', 'The women who were paid, and a reason that was not only poverty.', [
 ('M58', [58], 'The ledger', 'An old account book open on a table, seen from above. Its two pages are blank. A magnifying glass lies beside it.', 'Columns of brush marks fill the pages, one after another, as historians read them.', '—'),
 ('M58b', [58], 'The trace *', 'The same book: the faded ink figure of a woman who walks away is on the left page.', 'On « la trace de femmes », the brush marks on the page gather and become the woman.', '—'),
 ('M59', [59], 'The string of coins', 'In a doorway at night, a string of coins goes from a farmer\'s hand to a woman\'s open palm. She holds the closed bundle. No faces.', 'The coins swing and catch the light. On « payaient » they come down into her palm.', '—'),
 ('M60', [60], 'Outside in the rain', 'The parents wait outside under the eaves, one on each side of the glowing paper door, backs to it.', 'Rain falls from the roof. On « de leurs propres mains », the light behind the door goes out.', '—'),
 ('M61', [61], 'Washing the hands', 'A pale morning: two hands under the thin stream of a stone basin, a shrine gate in the mist.', 'On « souillure », a dark cloud like ink leaves the hands and spreads in the water. On « éloigné », the water runs clear again.', '—'),
 ('M62', [62], 'A trade', 'The paid woman alone at night counts her coins. Notches cover the post beside her.', 'The notches are cut into the post one after another, from the floor up, faster and faster.', '—'),
 ('M63', [63], 'Famine', 'A field of dead rice under an empty sky, a thin family and an empty pot.', 'Cold mist crosses the field and the empty ears tremble. On « plus facile à comprendre », the whole picture is wiped away like chalk.', '—'),
 ('M64', [64], 'The rich circle', 'The circle of M01, but in a wealthy house: golden screen, silk, sacks of rice, an abacus.', 'It opens exactly like the first picture of the film: the light finds the bundle, then the faces, then the wealth. On « planification », the beads of the abacus slide.', '—'),
 ('M65', [65], 'The house', 'A great thatched house at night, all dark, and the six people of the family in a row before it, seen from behind.', 'Moonlight runs along the row, one person after another, then climbs the roof on « la maison ».', '—'),
 ('M65b', [66], 'One household *', 'The same house: nobody is outside. Every paper door glows with the shadow of one person.', 'One person after another is wiped away on « l\'individu », and becomes a shadow inside. On « maisonnée », all six doors shine together.', '—')]),
('Gouo Djou et les ancêtres', 'The Chinese tale, then the duty to the dead.', [
 ('M67', [67], 'The scroll', 'Two hands unroll an old painted scroll by lamplight.', 'The scroll opens and the light runs along the paper.', 'Guo Ju'),
 ('M68', [68], 'The grandmother\'s bowl', 'A poor house in ancient China: an old woman gives her bowl to her grandson while the couple watches.', 'The steam goes from her bowl to the child\'s.', '—'),
 ('M69', [69], 'The decision', 'Guo Ju stands at the door with a spade. His wife weeps, her sleeve over her face, the sleeping boy beside her.', 'The flame leans away from the door, as if the night came in.', '—'),
 ('M70', [70], 'Gold', 'Guo Ju digs in a dark wood, alone, a jar of gold in the hole.', 'Black, then a blow. On « l\'or », golden light bursts from the ground and climbs his face.', '—'),
 ('M71', [71], 'Heaven\'s reward', 'Bright morning: Guo Ju kneels and holds his son, his wife and mother beside them.', 'Sunlight comes down through the trees.', '—'),
 ('M72', [72], 'The tale retold', 'A Japanese teacher shows the scroll to villagers.', 'The scroll\'s light shines on their faces, row after row.', '—'),
 ('M73', [73], 'The difference', 'On the left the boy of the tale, standing; on the right a newborn bundle; between them the household altar.', 'Light on the boy, then on the bundle, then on the altar on « la famille ».', '—'),
 ('M74', [74], 'The ancestors', 'A family kneels. Behind them, row after row, their pale ancestors.', 'The rows appear one behind the other, deeper and deeper in the dark.', '—'),
 ('M75', [75], 'The rite', 'A Buddhist priest chants before an altar; an offering of coins wrapped in paper lies on a tray.', 'Candle flames move and incense rises.', '—'),
 ('M76', [76], 'Leaving the wheel', 'A huge wheel in the dark, small lights turning on it, a calm seated figure above.', 'The wheel turns. One light leaves it and climbs on « ancêtre divin ».', '—'),
 ('M77', [77], 'From hand to hand', 'Three generations of women pass a small lamp to one another in front of the altar.', 'The flame goes from the old hand to the youngest.', '—'),
 ('=', [78], 'The ancestors fade', 'M74 returns. No new image.', 'The rows of ancestors are wiped away like chalk, the farthest first.', '—'),
 ('M79', [79], 'The great ceremony', 'A rich ceremony with many priests. In a dark corner, an empty baby basket.', 'The candles light up the hall. The basket comes last.', '—'),
 ('M80', [80], 'Many dead, few children', 'A long shelf of memorial tablets, and three pairs of small sandals below it.', 'The light runs along the tablets, then comes down to the sandals.', '—')]),
('Le retournement', 'The children who were kept, the campaigns, and what is left of the word.', [
 ('M81', [81], 'Kept', 'Bright morning: a mother walks with her laughing baby on her back, a brother beside them.', 'Sun, wind in the grass. The widest and warmest picture of the film.', '—'),
 ('M82', [82], 'The night watch', 'Two parents at the bedside of a feverish child, a diary and a brush next to them.', 'The candle burns down and dawn comes through the paper door.', '—'),
 ('=', [83], 'The plain again', 'M02 returns in evening light. No new image.', 'The smoke stops above the roofs, one after another.', 'Edo'),
 ('M84', [84], 'The empty houses', 'An official and a priest bend over a register. Through the door, a farm falls into ruin.', 'Lines of the register disappear like wiped chalk.', '—'),
 ('M85', [85], 'The painted tablet *', 'A priest shows villagers a painted wooden tablet: a young mother by a paper screen, with her shadow on it.', 'The painted shadow grows horns. Real temple tablets of the time used this very image.', '—'),
 ('M86', [86], 'The circle by day', 'The circle of M01 once more, in daylight: four children sit with their parents, and in the middle lies a fifth, a baby whose face is uncovered.', 'It opens like the first picture of the film. The light finds the children one after another on « quatre ou cinq enfants ».', '1850'),
 ('M87', [87], 'The word stays', 'Today: a grandmother and a child kneel in a vegetable garden and thin out seedlings. The child has put one pulled seedling in a small pot.'  , 'The picture starts in black and grey. The green comes back into the leaves, and last of all into the seedling in the pot.', '—')])]
def main():
    pics = [r for a in ACTS for r in a[2] if r[0] != '=']; tot = sum(L(n) for n in range(1, 88))
    seen = sorted({c for a in ACTS for r in a[2] for c in r[1]}); assert seen == list(range(1, 88)), set(range(1, 88)) - set(seen)
    m = lambda s: f'{int(s // 60)} min {int(s % 60):02d}'
    o = ['# Mabiki: storyboard', '', f'**Narration:** 87 clips, {m(tot)}. **Style:** charcoal and chalk. **Pictures:** {len(pics)}, in {len(ACTS)} acts; 4 more scenes need no new picture.', '',
     '## The rules of this film', '',
     '- **Nothing violent is ever shown.** A newborn is always a closed bundle of cream cloth. The act itself is a lamp that goes out, black, and silence.',
     '- **The first face.** We see a baby\'s face for the first time in clip 32, when the family has decided to keep the child.',
     '- **No dark patch laid over a picture.** Things change because something real happens: a lamp goes out, a door opens, a hand comes in, chalk is wiped away. The rest of the picture stays in full view.',
     '- **One colour, green, for the seedlings only.** A seedling stands for a child. When one is pulled up, its green goes out.',
     '- **The circle around the bundle** opens the film (M01), returns in a rich house (M64) and comes back by day (M86).',
     '- **Bright pictures** between the night ones: M02, M05, M07b, M14, M15, M28, M34b, M35, M37b, M40, M44, M44b, M49, M53, M55, M61, M63, M71, M81.',
     '- **Words on screen:** Japon, Edo, Mabiki, Guo Ju, 1850. Nothing else.', '- A star (*) marks the living pictures, where something changes into something else.', '',
     '## The people', '', '- **The mother:** about 25, round face, black hair in a low knot, plain grey striped cotton kimono.', '- **The father:** about 30, lean, shaved crown and small topknot, short dark work jacket, rope belt.',
     '- **The grandmother:** about 70, small, wrinkled, white hair in a small bun, dark kimono.', '- **The grandfather:** about 70, thin white topknot, short white beard.', '- **The son**, 8, and **the daughter**, 5.', '- **The midwife:** about 50, strong, square face, cream headcloth, sleeves tied back with a cord.', '']
    for i, (t, idea, rows) in enumerate(ACTS, 1):
        cl = sorted({c for r in rows for c in r[1]}); n = sum(r[0] != '=' for r in rows)
        o += [f'## Act {i}. {t} (clips {cl[0]} to {cl[-1]}, {m(sum(L(c) for c in cl))}, {n} pictures)', '', idea, '']
        for code, c, title, see, move, w in rows:
            o += [f'### {code if code != "=" else "No new picture"}. {title}', '']
            o += [f'- **Voice** (clip {k}, {L(k):.1f} s): « {V(k)} »' for k in c] + [f'- **We see:** {see}', f'- **It moves:** {move}'] + ([f'- **Word on screen:** *{w}*'] if w != '—' else []) + ['']
        print(f'{i}|{t}|{cl[0]}-{cl[-1]}|{m(sum(L(c) for c in cl))}|{n}')
    open(D + 'STORYBOARD.md', 'w', encoding='utf-8').write('\n'.join(o)); print(len(pics), m(tot))
if __name__ == '__main__': main()
