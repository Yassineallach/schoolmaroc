"""Act 1 of Les oni in charcoal (the trial of the style, skill section 29): six new pictures. Writes PROMPTS.md."""
TOP = ("Wide landscape illustration, 16:9, the scene fills the whole frame from edge to edge, with no border, no margin and no vignette. "
       "Use the attached image only as the reference for the drawing technique and for the look of the oni, not for the composition. "
       "Hand-drawn charcoal and chalk on rough black paper: smudged edges, visible paper grain, broken chalk strokes, large areas left black. "
       "Only black, soft grey, cream chalk, a little warm orange chalk, and brick red for the oni's skin. No shine, no photographic detail, no text.")
END = "Keep every head, horn and hand well inside the picture, with a clear band of plain background, one tenth of the height, along the top and the bottom."
ONI = "brick-red skin, two short horns, wild black hair, thick black eyebrows, broad nose, two tusks rising from the lower jaw"
P = [
('C01', 'The story by the fire', "Clip 1: « Parmi les figures les plus célèbres du folklore japonais se trouve l'oni… »",
 "The hearth glows from the first second. On « l'oni », two eyes open in the dark doorway. On « démon », the face comes out of the black.",
 f"""Scene: inside a farmhouse in old Japan, at night. On the left half, an old woman kneels beside a square sunken hearth cut into the wooden floor, and tells a story with one hand raised. Three children sit close together facing her, wide-eyed, wrapped in simple padded robes. The small fire in the hearth is the only light: strong orange on their faces and hands, weaker on the floorboards, almost nothing on the walls.

On the right third, behind the children, a wide sliding wooden door stands open on the black night. In this doorway, bending down to look inside, is the huge face of an oni, as tall as the door: {ONI}. The firelight only just touches his eyes, his tusks and the edge of his nose. The rest of him disappears into black. The children have not seen him.

The face in the doorway is the focal point."""),
('C02', 'The ogre up close', "Clip 3: « …deux cornes et de longues dents semblables à des crocs. Il ressemble beaucoup à un ogre. »",
 "The horns grow on « cornes », the tusks on « dents », and the skin goes from blue back to red on « ogre ».",
 f"""Scene: a very close view of one oni's head and shoulders, turned three-quarters to the left, in total darkness. He has {ONI}. His mouth is slightly open and shows a row of strong teeth. His eyes look straight at the viewer.

The only light is a flame out of sight, below him on the left: strong orange under his chin, nose and eyebrows, on his tusks and on one side of his horns. The other side of his face falls into black. His hair melts into the dark background, which is completely empty.

The head is in the centre and takes up two thirds of the height. The two tusks are the focal point."""),
('C03', 'Never the same oni', "Clip 4: « Le nombre de cornes, d'yeux et de doigts, tout comme la couleur de la peau, change sans cesse d'une histoire à l'autre. »",
 "A light passes from one oni to the next as you speak, and each one takes a different skin colour.",
 """Scene: five different oni stand side by side in the dark, facing the viewer, seen from the waist up, the same size, evenly spaced across the whole width with a little black between them. All have wild black hair, tusks, bare chests and light grey skin with no colour.

From left to right:
1. one single long horn in the middle of the forehead, two eyes;
2. three short horns, two eyes;
3. two horns and three eyes, the third eye upright in the middle of the forehead;
4. two horns and one single large round eye in the middle of the face;
5. two horns, two eyes, holding up one open hand with only three thick clawed fingers.

A soft cream light comes from the front, the same on each of them. The background is empty black. The differences between the five are the focal point."""),
('C04', 'Dressed in his kills', "Clip 5: « Ses vêtements sont rudimentaires. Il ne porte que les peaux et les fourrures des bêtes qu'il a tuées. »",
 "First the oni by his fire. Then the light climbs the wall and shows the hides, one after the other.",
 f"""Scene: inside a cave in the mountains, at night. On the left third, an oni sits on a rock beside a small wood fire, turned to the right: {ONI}, bare chest, a tiger skin around his waist. With both hands he ties a thick bear fur around his shoulders.

On the right, three animal skins hang from a rough rope along the rock wall: a deer skin with pale spots, a dark wild boar skin and a wolf skin with its tail. They hang flat and empty, with no blood and no heads.

The fire is the only light: strong orange on the oni's hands, face and furs, weaker on the three skins, and black at the back of the cave. The oni's hands tying the fur are the focal point."""),
('C05', 'An immense strength', "Clip 6: « Sa taille laisse deviner une force immense. Les oni sont des démons extrêmement dangereux. »",
 "The bright picture of the act, after so much night. The mist moves and earth falls from the roots.",
 f"""Scene: a mountain forest in old Japan at sunrise. This picture is brighter than the attached one: the sky behind the trees is covered with broad strokes of cream chalk, with a large pale orange sun low in the centre.

In front of the sun, seen from the side and facing right, a giant oni tears a tall cedar tree out of the ground with both arms: {ONI}, bare chest, tiger-skin loincloth. His back is bent, his knees are bent, his teeth are clenched. The tree leans to the right, its roots come out of the earth, and clods of soil fall from them.

At the bottom right, two woodcutters in short work jackets run away, no taller than the oni's knee. Dark tree trunks stand at the far left and far right. The roots leaving the ground are the focal point."""),
('C06', 'What he leaves behind', "Clip 6: « Partout où ils passent, la maladie et le malheur se répandent. »",
 "The oni goes away into the dark. On « malheur », the little lamp goes out, and the act ends in black.",
 """Scene: a poor village in old Japan at nightfall. In the foreground on the left, a thatched house is open at the front. Inside, a sick man lies on a straw mat under a thin blanket, his eyes closed. A woman kneels beside him and holds a wet cloth to his forehead. A small oil lamp on the floor beside them is the only light: warm orange on their faces and hands, weak on the wooden posts.

On the right, a dirt road goes away between two flooded rice fields where the plants are dead, bent and dry. Far down this road, seen from behind, a giant oni walks away: only a black shape with two short horns, wild hair and wide shoulders, against a slightly paler grey sky.

No blood. The lit faces of the couple are the focal point, and the dark shape on the road is what we see next."""),
]
if __name__ == '__main__':
    o = "# Les oni, act 1 in charcoal: prompts\n\nThe trial of the charcoal style (skill, section 29). The published film stays as it is. Attach the charcoal picture of the giant and the traveller (`videos/styles/prints/img/fusain.png`) to every prompt; the user later made it again in full screen (img/C02_geant.png), used for clips 2 and 3.\n"
    FIX = {'C03': (", cream chalk, a little warm orange chalk, and brick red for the oni's skin.", " and cream chalk."), 'C05': (', large areas left black', '')}
    for c, n, v, m, s in P:
        top = TOP.replace(*FIX[c]) if c in FIX else TOP
        o += f"\n## {c}. {n}\n{v}\n\nMovement: {m}\n\n```\n{top}\n\n{s}\n\n{END}\n```\n"
    open('PROMPTS.md', 'w').write(o)
