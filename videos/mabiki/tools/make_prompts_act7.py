"""PROMPTS_ACTE7.md. The style block and the people come from the prompts of act 1."""
from make_prompts_act1 import *
MOVE = {r[0]: (r[1], r[2], r[4]) for r in ACTS[6][2] if r[0] != '='}
OLD = 'Use the attached image only as the reference for the drawing technique and the colours.'
ST = 'Use the first attached image only as the reference for the drawing technique and the colours, '
SECOND = {(): OLD, ('M05',): ST + 'and the second attached image only for the faces, hair and clothes of the family: keep those the same.',
 ('M01',): ST + 'and the second attached image only for the point of view and the places of the four people around the bundle: keep those the same, but the people, the clothes and the house are different.',
 ('M58',): ST + 'and the second attached image for everything else: keep the same book, the same table, the same magnifying glass, the same point of view and the same light.',
 ('M65',): ST + 'and the second attached image for the house, the point of view and the sky: keep those exactly the same.'}
W = 'a woman of about sixty, thin and upright, with a tired, serious face, grey hair tied under a plain dark cloth, and a plain dark kimono without any pattern'
P7 = [
('M58', (), False, """Scene: an old Japanese account book from the eighteenth century, lying open on a dark wooden table at night, seen exactly from directly above, without any perspective. It is what a historian studies today.

The open book is large and lies straight in the centre, a little wider than half of the picture. We see two pages side by side, with the fold exactly in the middle. The paper is old, cream and soft, with worn edges, a few small worm holes and a faint stain in one corner. Both pages are completely blank: no writing, no lines, no drawing. The thread of the binding shows along the outer edge of the book.

On the table, on the right of the book, lies one round magnifying glass with a dark wooden handle. It does not touch the book. On the left of the book stands a small oil lamp with one flame, seen from above, which lights the two pages evenly with warm light. Around them the table is plain, dark and empty.

There is no hand, no person, no brush and no other object.

The two blank pages are the focal point. The mood is silent, like the start of a discovery."""),
('M58b', ('M58',), False, f"""Scene: exactly the same picture. The book, its pages, the table, the lamp and the magnifying glass do not change at all: same places, same sizes.

Only one thing is new. On the left page, drawn in old, faded black ink directly on the paper, stands the figure of one woman, seen from behind. She is walking away from us. She is about sixty, thin and upright, with a cloth tied over her hair and a plain kimono, and she carries nothing. She is as tall as three quarters of the page, and stands in its centre with plain paper all around her. She is drawn with a few dry brush strokes, pale and incomplete, like a trace that almost disappeared.

The right page stays completely blank. There is no writing anywhere.

The faded figure of the woman on the old paper is the focal point."""),
('M59', (), False, f"""Scene: the doorway of a small farmhouse in Japan in the eighteenth century, at night, seen from the side, at the height of the hands. We see two people only from the chest to the knees. Their heads are outside the picture, above the top edge: no face is visible.

On the left stands a farmer in a short dark work jacket with a rope belt. He stretches one arm out to the right. From his closed hand hangs one string of old Japanese coins: about twenty round, flat metal coins, each with a small square hole in the middle, threaded one above another on a thin straw cord with a knot at the bottom. The string hangs straight down, in the exact centre of the picture, with nothing behind it but plain black night.

On the right stands a thin woman in a plain dark kimono. In the bend of one arm she holds a newborn completely wrapped in cream cloth: a small closed bundle, no face. Her other hand is stretched out to the left, open, with the palm up, just below the string of coins. The coins do not touch her palm yet.

Warm lamplight comes from the left and lights the two hands, the coins and the bundle. Everything else is dark.

The string of coins between the two hands is the focal point. The hands are natural, with five fingers each. The mood is heavy and silent."""),
('M60', ('M05',), False, f"""Scene: outside a small thatched farmhouse in Japan in the eighteenth century, on a dark, wet night, seen exactly from the front.

In the exact centre of the wall is one wide, closed sliding door with white paper panes. A warm light burns inside and makes the whole door glow. No shadow and no person is visible on the paper.

Under the deep edge of the thatched roof, the two parents wait outside, with their backs to the house. On the left of the door stands {MO}. On the right of the door stands {FA}. They face us, and they are entirely visible from head to feet. Both look down at the ground. They do not touch each other and do not look at each other: the glowing door stands between them, and nobody covers it. Their hands hang empty at their sides.

The wall on both sides is dark wood. In front of them the ground is bare wet earth with a few flat puddles that reflect the light of the door. Do not draw any rain.

The glowing door between the two silent parents is the focal point. The mood is painful and quiet."""),
('M61', (), True, """Scene: the place where visitors wash their hands at a small Shinto shrine in the Japanese countryside, in the eighteenth century, early on a pale, misty morning.

In the lower half of the picture, in the centre, stands one wide, heavy stone basin, rough and a little mossy, seen from the front and slightly from above, so that we see a large, calm surface of clear, very pale water, filled to the edge. From a short bamboo pipe above the basin, on the right, one thin stream of water falls straight down.

Two bare hands come in from the left, out of rolled-up dark sleeves. They are held together under the thin stream, palms up, and the water runs over them into the basin. We see only the forearms and the hands: no face and no body.

Behind the basin, in the middle distance on the left, stands one plain wooden shrine gate: two upright posts and two crossbeams. Behind it are only pale mist and a few faint tall trees. There is nobody else, no rope, no paper and no writing on the gate.

The hands under the water are the focal point. The hands are natural, with five fingers each. The mood is calm, cold and serious."""),
('M62', (), False, f"""Scene: the inside of a poor one-room house in a Japanese village in the eighteenth century, late at night, seen from the front.

On the left kneels {W}. We see her whole body, turned a little to the right. She is alone. She looks down at a low wooden table in front of her, on which lie a few small, even stacks of round metal coins with square holes. With two fingers she puts one more coin on a stack. She is not cruel and not happy: she does her work, and she is tired.

On the right, clearly separate from her, one thick, square wooden post stands from the floor to the ceiling, with nothing in front of it. Its front side faces us. On this side, short horizontal notches are cut with a knife, one above another, in one straight column with equal gaps, from near the floor up to the top of the picture: about thirty notches, all of the same width.

On the floor between the table and the post stands {LAMP}. Its light falls on her hands, the coins and the lower half of the post. The wooden wall behind is dark and bare.

The column of notches in the post is the focal point. The hands are natural, with five fingers each. There are no numbers and no signs. The mood is lonely and silent."""),
('M63', (), True, """Scene: a rice field in the north-east of Japan in the eighteenth century, in a famine year, at the end of a cold, sunless summer, seen from the front. The cold has killed the harvest.

The field is wide and flat and fills the lower half of the picture up to a low, straight horizon. The rice stalks are thin, grey and dry. Their ears are empty, so they stand straight up instead of bending down. The sky is large, pale and completely empty, without sun and without clouds.

In the middle distance, in the centre, a farmer's family of three sits on a bare strip of earth between two parts of the field, seen from the front: a father, a mother and a girl of about six between them. They wear old, patched cotton clothes. They are thin, with hollow cheeks, but they are dignified, and nothing shocking is shown. They sit still, close together, and look at the ground.

In front of them stands one black iron cooking pot. It is open and turned towards us, so that we see that it is completely empty. There is no fire, no food, no animal and no other person.

The small family and its empty pot in the huge, silent field are the focal point. The mood is silent and deeply sad."""),
('M64', ('M01',), False, """Scene: the best room of a very wealthy farmer's house in Japan in the eighteenth century, at night. It looks exactly like the second attached image, from the same point of view, but everything here is rich.

Four adults kneel in a half circle on fine straw mats around a small newborn, which lies in the centre on a thick silk cushion, completely wrapped in fine white cloth: a small closed bundle, no face. From left to right: an old man with a short white beard, an old woman with white hair, a young mother with carefully combed black hair and a comb in it, and a master of the house, about forty, with the top of his head shaved and a small topknot. All four are well fed and healthy, and wear heavy silk kimonos with fine woven patterns. They look down at the bundle, calm and serious, without tears.

Behind them stands one wide folding screen with six panels, covered with pale gold, on which one old pine tree is painted across all the panels. In the back on the left, many full straw sacks of rice are neatly stacked up to the ceiling.

On the mat in front of the master of the house, on the right, lies one Japanese wooden abacus, flat, seen clearly, with its rows of small dark beads. Near the cushion stands a small open oil dish with one flame, on a fine black lacquered stand.

The white bundle in the centre is the focal point, and then the abacus. The hands are natural, with five fingers each. The mood is calm, rich and cold."""),
('M65', ('M05',), False, f"""Scene: a large, old, thatched farmhouse in Japan in the eighteenth century, at night, seen exactly from the front, without any perspective. It fills almost the whole width of the picture under one huge, heavy, dark thatched roof. The sky above it is plain and dark.

The front wall of the house is one long, straight row of exactly six tall sliding doors with white paper panes, all of the same size, all closed. Between them stand plain wooden posts. Behind the paper it is completely dark: no light is on anywhere, and the paper is only a dull dark grey.

Outside, in front of the house, the six members of the family stand in one straight row, one person in front of each door, exactly in its middle, with the same gap between them. We see them from behind, from head to feet, because they look at their house. From left to right: {GF}; {GM}; {FA}; {MO}; a boy of eight; a girl of five. They stand on bare earth, straight and still, with their arms at their sides. Nobody touches anybody.

Soft, even moonlight lights their hair, their shoulders and the front of the roof.

The row of six separate people in front of the dark house is the focal point. The mood is solemn."""),
('M65b', ('M65',), False, """Scene: exactly the same house at the same moment of the night, seen from the same point of view. The roof, the six doors, the posts, the ground and the sky do not change at all: same places, same sizes.

Two things are different.
First, nobody stands outside any more: the ground in front of the house is empty.
Second, warm golden lamplight now burns inside behind all six doors, and the white paper of every door glows. On the paper of each door we see the clear, dark shadow of one person who stands inside, exactly in the middle of the door, as tall as the person who stood there before. From left to right: an old man with a topknot and a short beard, a small old woman with a bun, a man with a topknot, a woman with her hair in a low knot, a boy, and a small girl.

The warm light of the doors falls on the bare earth in front of the house.

The six shadows together in one glowing house are the focal point. The mood is warm and solemn.""")]
def full7(c):
    _, ref, b, s = next(p for p in P7 if p[0] == c); t = style(False, b); assert OLD in t; t = t.replace(OLD, SECOND[ref])
    if c in ('M58b', 'M65b'): t = t.replace(' Make a new composition.', '')
    return t + '\n\n' + s + '\n\n' + END
if __name__ == '__main__':
    o = ['# Mabiki in charcoal: prompts, act 7', '', 'Order: M58 before M58b, M65 before M65b.', '']
    for c, ref, *_ in P7:
        clips, t, mv = MOVE[c]
        o += [f'## {c}. {t}', '', *[f'Voice: « {V(k)} »' for k in clips], '', f'Animation: {mv}', '', 'Attach: reference_fusain.png' + ''.join(f', {"your finished " if q in ("M58", "M65") else ""}{q}' + ('' if q in ('M58', 'M65') else '.png') for q in ref), '', '```', full7(c), '```', '']
    open(D + 'PROMPTS_ACTE7.md', 'w', encoding='utf-8').write('\n'.join(o)); print(len(P7), 'prompts', set(MOVE) ^ {p[0] for p in P7})
