"""PROMPTS_ACTE5.md. The style block, the people and the lamp come from act 1's prompts."""
from make_prompts_act1 import *
MOVE = {r[0]: (r[1], r[2], r[4]) for r in ACTS[4][2] if r[0] != '='}
OLD = 'Use the attached image only as the reference for the drawing technique and the colours.'
ST = 'Use the first attached image only as the reference for the drawing technique and the colours, '
SECOND = {(): OLD, ('M05',): ST + 'and the second attached image only for the faces, hair and clothes of the people: keep those the same.',
 ('M14',): ST + 'and the second attached image only for the two neighbours, the man with crossed arms and the old woman with a cream headcloth: keep their faces, hair and clothes the same.',
 ('M44',): ST + 'and the second attached image for the place, the point of view, the farmhouse, and the faces and positions of the four people: keep those the same.'}
SIL = 'Wide landscape picture, 16:9: flat, solid black silhouettes on plain, empty cream paper. The edges are slightly rough, like charcoal. No grey, no shading, no detail inside the shapes, no ground line, no background, no border, no text.'
P5 = [
('M39', (), False, False, """Scene: a farming village in Japan in the eighteenth century, at nightfall, seen straight from the front. Three thatched farmhouses stand side by side, clearly separate, with dark empty space between them. Each one has a single wide open doorway in the middle of its front, filled with warm orange light, and a family stands in the doorway, facing us, entirely visible from head to feet.

On the left, a small, low farmhouse: in its doorway stand a father, a mother and exactly two children.
In the centre, a second small farmhouse of the same size: in its doorway stand a father, a mother and exactly three children.
On the right, a farmhouse twice as wide, with a higher roof and a wider doorway: in it stand a father, a mother and exactly five children of different heights.
All wear simple cotton kimonos. Nobody hides anybody else.

In front of each small house lies a small vegetable plot of three short furrows. In front of the large house, a wide field with many long furrows takes up the whole lower right part of the picture. The earth is bare and dark, without any plant. The sky is plain and almost black.

The three lit doorways are the focal point. The mood is calm."""),
('M40', ('M14',), False, True, """Scene: a village street in Japan in the eighteenth century, on a clear late afternoon, seen from the side. A long, high, completely plain pale plaster wall of a storehouse runs across the picture from the left third to the right edge. It has no window, no door, no crack and no plant. It fills the whole upper part of the picture behind the family.

In front of this wall, in the lower half of the picture, a poor couple and their seven children walk in one line from left to right, all seen from the side, entirely visible, with a clear gap between one person and the next. The father walks first: about thirty-five, thin, with a small topknot and a patched dark jacket. Behind him walks the mother: about thirty, tired, with a low knot of black hair and a patched plain kimono. After her come exactly seven children, from the tallest, about twelve, to the smallest, about three, in short patched kimonos and with bare feet. The family is small in the picture: the father's head does not go above the middle of the picture.

On the left, higher than the family, on the raised wooden veranda of a house, stand the two neighbours: the man with crossed arms and the old woman with a cream headcloth. They look down at the family with cold, disapproving faces.

The light comes evenly from the front. The family casts no shadow on the wall: the wall behind them stays completely clean and pale. No animal is in the picture.

The line of nine people in front of the pale wall is the focal point."""),
('M40b', None, False, True, """Two adult dogs walk from left to right, followed by exactly seven puppies in one line, all seen exactly from the side. They are Japanese village dogs, with pointed upright ears and a tail curled over the back. The first dog is the largest, the second a little smaller. The seven puppies go from the largest to the smallest, and the smallest is last, on the left.

Each animal is a separate shape with a clear gap around it. All of them stand on the same invisible horizontal line, across the whole width of the picture, with their legs in a walking position."""),
('M41', ('M05',), False, False, f"""Scene: a farmhouse room in Japan in the eighteenth century, at night. In the left half of the picture, close to us, sits {GM}. We see her from the waist up, turned a little towards the right. She raises her right hand in front of her, at the height of her face, near the centre of the picture, with the back of the hand towards herself. Exactly two fingers point straight up, the index and the middle finger, clearly apart from each other. The thumb holds the two other fingers folded. Her face is firm and sure of itself, with one eyebrow raised, like someone who gives advice. Behind the raised hand there is only plain dark wall.

In the right half, further back and lower, two children sleep side by side on their backs under one wide dark quilt on the floor: the boy of eight and the girl of five from the second image. Only their two calm faces show above the edge of the quilt, side by side, clearly separate. To the right of the girl, the rest of the quilt is flat and empty, wide enough for one more child.

{LAMP[0].upper() + LAMP[1:]}, stands on the floor between the grandmother and the children. It lights her hand, her face and the faces of the children.

The hand with two raised fingers is the focal point. The hand is natural, with five fingers."""),
('M42', ('M05',), False, False, f"""Scene: the main room of a farmhouse in Japan in the eighteenth century, at night, seen from the front. Two pairs of people sit on the wooden floor, one on each side, and turn towards the centre.

On the left sits {FA}. Close beside him sits his son of eight, with a small tuft of black hair on top of his head. The father teaches him to plait a straw rope: both hold the same thick rope in their hands, and its finished end lies in a curve on the floor. The boy looks at his father's hands and concentrates.

On the right kneels {MO}. She gives a small wooden bowl full of white rice, with both hands, to her daughter of five, who has short bobbed black hair. The girl holds out her two hands and looks up at her mother.

In the centre, between the two pairs, stands {LAMP}. Its flame is small. In front of it, near the lower part of the picture, stands one open square wooden box, seen a little from above: only a thin layer of white rice is left on its bottom.

The background is a plain dark wooden wall. There is nobody else and no other object on the floor.

The small flame and the nearly empty box, between the two pairs, are the focal point. The mood is warm and careful. The hands are natural, with five fingers each."""),
('M44', ('M05',), True, True, f"""Scene: a rice field in Japan in the eighteenth century, on a bright morning in early summer, seen straight from the front. The field is flooded with shallow, still, pale water. The family stands in it in one line, facing us, with clear spaces between them, all entirely visible down to their ankles in the water.

From left to right: {FA}, with his trousers rolled up to the knees; his son, eight, with a small tuft of black hair on top of his head, who only reaches up to his father's waist; his daughter, five, with short bobbed black hair, even smaller; and {MO}, with her sleeves tied back and the hem of her kimono tucked up. The father and the mother each hold a bundle of young rice seedlings. Each child holds one small handful of seedlings in both hands and smiles proudly.

Around them, straight rows of tiny, freshly planted green rice seedlings stand in the water, well spaced, and go back into the distance.

Far behind, on the right, stands one small thatched farmhouse, with a completely empty yard in front of it. Low hills lie behind it. The sky is large, plain and pale.

The two small children between their parents are the focal point. The mood is bright and hopeful."""),
('M44b', ('M44',), False, True, """Scene: exactly the same place, seen from the same point of view, some years later, on a bright autumn day at harvest time. The same four people stand in the same places in the same order, with the same spaces between them, facing us, entirely visible.

The field has no water any more. The ground under their feet is dry earth with short straw stubble. Behind them stands tall, ripe rice, golden and heavy, in the same straight rows.

From left to right: the father, now with a few grey hairs, holds a sickle at his side. His son is now fifteen, strong and almost as tall as his father, with his black hair tied in a small topknot. He carries a large sheaf of rice on his shoulder and laughs. The daughter is now twelve, tall and healthy, with longer black hair tied behind her neck. She holds a sheaf in her two arms and smiles. The mother, a little older, holds a small sheaf at her side and looks at her children with pride.

Far behind, on the right, stands the same thatched farmhouse. In its yard, sheaves now hang on a long wooden drying rack, and full straw rice bales are piled up beside the door. The same low hills and the same plain pale sky are behind it.

The colours are black, grey, cream and warm orange gold, without any green. The two tall, strong children between their parents are the focal point."""),
('M45', ('M05',), False, False, f"""Scene: the main room of a farmhouse in Japan in the eighteenth century, in the middle of the night, seen from the front.

In the centre kneels {MO}. She is exhausted, with dark rings under her eyes and some loose hair on her face. In her two arms, close to her chest, she holds one very small newborn completely wrapped in cream cloth: a tiny closed bundle, no face. She bends her head over it.

Around her, three things wait.
On the left stands a low wooden loom, with a piece of grey cloth half finished on it and a few threads that hang loose. Nobody sits at it.
On the right is a square sunken hearth. Its fire is almost out: only a few small orange embers are left in the grey ash. A black iron pot hangs over it, without any steam.
Beside the hearth sits the daughter, five, with short bobbed black hair. She holds an empty wooden bowl on her knees and looks at her mother.

{LAMP[0].upper() + LAMP[1:]}, stands on the floor near the mother and lights her face and the cream bundle. In the back wall, above and to the left of her, is one square paper window with a wooden grid. It is night, and its paper is dark grey.

The small cream bundle in the mother's arms is the focal point. The mood is quiet and heavy. The hands are natural, with five fingers each."""),
('M46', (), False, False, """Scene: the long wooden step in front of the entrance of a farmhouse in Japan in the eighteenth century, in the evening, seen from the front and a little from above. The step runs straight across the whole picture.

On the step, exactly five pairs of children's sandals, plaited from rice straw, stand in one neat row, side by side, with their toes towards us. They go from the largest pair on the left, for a child of about twelve, to the smallest pair, for a child of about two. Each pair is clearly smaller than the one before. There is a clear, equal space of empty wood between the pairs. The row takes up the left three quarters of the picture.

On the right end of the step, apart from the row, lies one single sandal that is not finished: it is tiny, for a baby, only half plaited, and its long loose straws spread out on the wood. A small handful of unused straw lies beside it.

Behind the step, the open doorway is plain and empty, filled with soft warm light. This light falls between the pairs and gives each sandal a soft shadow towards us. The walls on both sides are dark. There is nobody, and no other object.

The row of sandals that become smaller and smaller is the focal point. The mood is silent.""")]
def full5(c):
    _, ref, g, b, s = next(p for p in P5 if p[0] == c); t = SIL if ref is None else style(g, b).replace(OLD, SECOND[ref]); t = t.replace(' Make a new composition.', '') if c == 'M44b' else t; return t + '\n\n' + s + '\n\n' + (END if ref is not None else 'Keep every animal well inside the picture, with a clear band of plain paper along the top and the bottom.')
if __name__ == '__main__':
    o = ['# Mabiki in charcoal: prompts, act 5', '', 'Order: M44 before M44b.', '']
    for c, ref, *_ in P5:
        clips, t, mv = MOVE[c]
        att = 'nothing' if ref is None else 'reference_fusain.png' + ''.join(f', your finished {q}' for q in ref)
        o += [f'## {c}. {t}', '', *[f'Voice: « {V(k)} »' for k in clips], '', f'Animation: {mv}', '', f'Attach: {att}', '', '```', full5(c), '```', '']
    open(D + 'PROMPTS_ACTE5.md', 'w', encoding='utf-8').write('\n'.join(o)); print(len(P5), 'prompts', set(MOVE) ^ {p[0] for p in P5})
