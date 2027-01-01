"""PROMPTS_ACTE8.md. The style block and the people come from the prompts of act 1."""
from make_prompts_act1 import *
from make_prompts_act7 import OLD, ST
MOVE = {r[0]: (r[1], r[2], r[4]) for r in ACTS[7][2] if r[0] != '='}
TALE = ST + 'and the second attached image only for the faces, hair and clothes of the people of the tale: keep those the same.'
SAME = ST + 'and the second attached image for everything else: keep the same scene, the same places, the same sizes and the same point of view.'
SECOND = {None: OLD, 'M68': TALE, 'M70': SAME, 'M73': SAME, 'M05': ST + 'and the second attached image only for the faces, hair and clothes of the family: keep those the same.',
 'M67': ST + 'and the second attached image only for the scroll: keep it the same.', 'M03': ST + 'and the second attached image only for the straw baby basket: keep it the same.'}
GJ = 'Guo Ju, a thin Chinese farmer of about thirty, with a narrow face, a thin moustache and black hair gathered in a knot on top of his head and wrapped in a plain dark cloth, wearing a plain, worn, dark hemp tunic crossed over the chest, with a cloth belt, and loose trousers'
WI = 'his wife, about twenty-five, with an oval face, black hair in a high knot held by one wooden pin, and a long, pale grey hemp robe with wide sleeves, crossed over the chest'
OM = 'his mother, about sixty-five, very thin, with white hair in a small knot and a long, plain, dark robe with wide sleeves'
BO = 'his son, about four, with two small tufts of black hair, one on each side of his head, and a short pale tunic'
P8 = [
('M67', None, False, """Scene: an old painted Chinese scroll, lying open on a dark wooden table at night, seen exactly from directly above, without any perspective.

The scroll is long and lies straight across the centre of the picture, from left to right. Between its two wooden rollers we see one wide strip of old cream paper, about half as high as the picture. Its upper and lower edges are perfectly straight and horizontal. One hand holds each roller: a left hand on the left roller, a right hand on the right roller. Both hands come straight up from the bottom edge of the picture, out of plain dark sleeves, and lie only on the rollers, not on the paper.

On the right half of the paper is a small old Chinese ink painting: one poor thatched house under a bare willow tree, and in front of it four tiny people, a man, a woman, an old woman and a little boy. The left half of the paper is completely bare: nothing at all is drawn there. There is no writing and no red seal anywhere.

The table around the scroll is plain, dark and empty. Warm lamplight comes from above and lights the paper evenly. The lamp is not in the picture.

The open scroll is the focal point. The hands are natural, with five fingers each. The mood is that of an old story that begins."""),
('M68', None, False, f"""Scene: the inside of a very poor farmhouse in ancient China, about two thousand years ago, in the evening, seen from the front. The walls are bare earth, the floor is beaten earth with one straw mat on it. There is nothing Japanese in the room.

In the centre, on the mat, kneels {OM.replace('his mother', 'an old woman')}. We see her from the side, turned to the right. In front of her, close to her and facing her, sits her grandson, a boy of about four, with two small tufts of black hair, one on each side of his head, and a short pale tunic. He holds up a small, round clay bowl with both hands and looks at it. The old woman holds her own clay bowl above his bowl and tips it: one thin stream of pale millet porridge falls from her bowl into his. Between the two bowls and behind them there is only plain, dark background. She smiles at him. Her cheeks are hollow.

Behind them on the left, in the half light, kneel two people who watch in silence: {GJ.replace('Guo Ju, ', '')}; and beside him {WI}. Each of them has one empty bowl in front of the knees. They look worried.

On the right, on the floor, stands {LAMP}. Its light falls on the two bowls, the old woman's hands and the boy's face.

The two bowls are the focal point. Do not draw any steam. The hands are natural, with five fingers each. The mood is tender and poor."""),
('M69', 'M68', False, f"""Scene: the inside of the same very poor farmhouse in ancient China, late at night, seen from the front. Bare earth walls, a floor of beaten earth.

In the back, exactly in the centre, is one open doorway without a door. Outside we see only a clear night with one large, pale full moon, low in the sky, directly behind the doorway. In the doorway stands {GJ}. He faces us, seen from head to feet, as a dark figure against the moonlight, and we can hardly see his face. In one hand he holds a spade with a long wooden handle, upright beside him, its blade on the ground.

In the foreground, in the centre, exactly in front of him, his little son, about four, with two small tufts of black hair, sleeps on a straw mat under a thin cover, lying across the picture from left to right. His face is calm. Between the father's feet and the sleeping boy there is a wide, empty stretch of pale floor, lit by the moon, with no shadow on it.

On the left, against the wall, kneels {WI}. She hides her face in her wide sleeve and weeps. Beside her, on her left, stands {LAMP}.

The father in the doorway and the sleeping boy below him are the focal point. Nobody touches anybody. The mood is silent and tragic."""),
('M70', 'M68', False, f"""Scene: a dark wood in ancient China, in the middle of the night, seen from the front.

In the centre stands {GJ}. He is alone. He stands behind a hole that he has just dug in the earth, turned towards us, and bends over it. With both hands he holds a spade with a long wooden handle, and its blade is pushed down into the hole. We see his whole body. He looks down into the hole, and his face is tense and sad.

The hole is in the foreground, in the centre, wide and shallow, open towards us so that we can see into it. It is dark and empty: there is only earth. On the left of the hole lies a heap of loose dug earth.

Around him stand the black trunks of large old trees. On the ground on the right, far from the hole, stands one small, open clay oil lamp with one weak flame: it is the only light in the picture. The upper part of the picture is almost completely black.

There is no child and no other person anywhere.

The man bent over the dark hole is the focal point. The hands are natural, with five fingers each. The mood is silent and heavy."""),
('M70b', 'M70', False, """Scene: exactly the same picture. The man, his face, his hands, the spade, the hole, the heap of earth, the trees and the little lamp do not change place or size at all.

Only the light and one object are different. In the hole, half buried in the dark earth at the tip of the spade, there is now one round iron pot, full to the edge of pieces of gold. A strong, warm golden light rises from it. It lights the inside of the hole, the spade, the man's hands, his chest and his astonished face from below, and then the trunks of the trees around him, more and more softly towards the top.

The pot of gold that shines in the hole is the focal point. The mood is that of a miracle in the night."""),
('M71', 'M68', True, f"""Scene: a clearing in a wood in ancient China, on a clear, bright morning, seen from the front.

In the centre kneels {GJ}. Tightly in his arms he holds {BO}. The father's eyes are closed. The boy has his arms around his father's neck and smiles. On the left, close to them, kneels {WI}. She laughs and cries at the same time, with one hand on the boy's back. On the right stands {OM}, leaning on a plain wooden stick, and looks up at the sky with a grateful face.

On the grass in front of them, a little to the right, stands one round iron pot, full of pieces of gold.

Behind them are tall trees with light leaves. In the centre, between the trees, there is one wide opening with a plain, pale, bright sky. Do not draw any sunbeams.

The father who holds his son is the focal point. The hands are natural, with five fingers each. The mood is warm and relieved. It is the brightest picture of the tale."""),
('M72', 'M67', False, f"""Scene: a large room in a village house in Japan in the eighteenth century, in the evening.

In the foreground, in the centre, seen from behind, kneels a village teacher, a Japanese man of about fifty with a small grey topknot and a plain dark kimono. With both arms stretched out to the sides he holds an old painted scroll open in front of him. The scroll is turned towards his listeners, so that we see only its plain back: a wide strip of pale paper without any drawing, which glows softly because a lamp shines behind it.

Behind the scroll, facing us, about twelve Japanese villagers kneel in three clear rows, one behind the other, each row a little higher than the one in front: men with topknots, women with their hair in low knots, a few old people, two children in the first row. They wear plain, dark cotton kimonos. All of them look at the scroll, moved and silent. Every face is clearly visible above the scroll, and no face hides another. The light of the scroll falls on them, strongest on the first row, weakest on the last one.

The wall behind them is dark and bare.

The faces that look at the scroll are the focal point. The mood is attentive and quiet."""),
('M73', 'M68', False, f"""Scene: a dark, empty room with a plain wooden floor, seen exactly from the front. It is a symbolic picture with only three things, side by side, clearly separate, with wide empty spaces between them.

In the centre, against the back wall, stands one tall, dark wooden household altar from a Japanese farmhouse of the eighteenth century: a simple upright cabinet with two closed doors of the same size, on a low base. It is seen exactly from the front, without any perspective. Its doors are plain, without any pattern.

On the left stands {BO.replace('his son, about four', 'the little boy of the tale, about four')}. He is seen from the front, from head to feet, straight and serious, with his arms at his sides. He looks at us.

On the right, on the floor, on a thin folded quilt, lies one newborn completely wrapped in cream cloth: a small closed bundle, no face.

A soft warm light falls from above on the boy, and the same light falls on the bundle. The altar between them is darker, but its shape and its two doors are clearly visible. There is no lamp in the picture.

The mood is calm and serious."""),
('M73b', 'M73', False, """Scene: exactly the same picture. The boy, the bundle, the quilt, the floor, the wall and the altar do not change place or size at all.

Only one thing is different: the two doors of the altar are now wide open, one to the left and one to the right, flat against the wall on each side. Inside, on three narrow steps, stand small upright memorial tablets of dark wood, each on its own little foot, with completely blank fronts. Two small candles burn in front of them, and the inside of the altar shines with a strong, warm, golden light, which falls on the floor in front of the altar and softly reaches the boy on the left and the bundle on the right.

There is no statue, no flower and no writing.

The open, shining altar is the focal point. The mood is solemn and warm."""),
('M74', 'M05', False, f"""Scene: a symbolic picture in a deep, completely black space, seen from the front.

In the foreground, at the bottom of the picture, a living Japanese farming family of the eighteenth century kneels side by side on a straw mat, facing us, with their hands on their knees: {GF}; {GM}; {FA}; {MO}; a boy of eight; a girl of five. They are drawn clearly, in warm light, and are entirely visible. They take up the lower third of the picture.

Behind them, above their heads, their dead ancestors kneel in four long, straight rows, one behind the other, like the steps of a stair. Each row is a little higher, a little smaller and a little paler than the one in front. They are old Japanese men and women in plain, old-fashioned kimonos, with calm faces and closed eyes, drawn only with a few pale grey chalk lines, half transparent, like smoke. Between one row and the next there is a clear, narrow band of black. The last row almost disappears in the dark.

Nothing frightening: the ancestors are peaceful and watch over the family. There are no other objects.

The living family, with the rows of pale ancestors behind it, is the focal point. The mood is solemn and quiet."""),
('M75', None, False, """Scene: the inside of a small Buddhist temple in the Japanese countryside in the eighteenth century, in the evening, seen from the side.

On the left kneels one Buddhist priest of about sixty, with a completely shaved head, in a plain dark robe with a lighter cloth across one shoulder. We see him from the side, turned to the right, with his hands joined and his mouth a little open, because he is chanting. In front of his knees, on the floor, stands one small, round, bronze bell bowl on a cushion.

On the right stands a low, dark altar table with two burning candles, one at each end. Between them, in the middle of the table, stands one small, round, bronze incense burner with one single upright incense stick, whose tip glows. Above the table, from the incense stick to the top of the picture, there is only plain, black background. Do not draw any smoke.

On the floor in front of the table lies one small, plain wooden tray with one little packet on it: coins wrapped in folded white paper, whose top is open, so that we see the edges of a few round coins with square holes.

There is nobody else, no statue, no flower and no writing.

The incense burner between the two candles is the focal point, and then the little packet of coins. The hands are natural, with five fingers each. The mood is silent and sacred."""),
('M76', None, False, """Scene: a symbolic picture in a deep, completely black space, seen from the front.

On the left, one huge, old wooden wheel stands upright, seen exactly from the front, so that it is a perfect circle, without any perspective. It is almost as high as the picture and is entirely visible. It has one thick, round rim, one small, round hub exactly in the centre and exactly six straight spokes of the same size, with equal gaps between them. It is drawn with rough, dark grey chalk strokes. It touches nothing and stands on nothing: around it and between its spokes there is only black.

In the upper right part of the picture, clearly separate from the wheel, sits one calm old Japanese ancestor, with a white topknot and a short white beard, in a simple, pale, old-fashioned kimono. He kneels on a small, soft cloud of pale chalk, seen from the front, with his eyes closed and his hands on his knees. He is drawn with soft cream chalk, full of light, and a gentle glow surrounds him. He is not a Buddha and not a god with a crown: he is an ordinary grandfather at peace.

Between the wheel and the old man there is a wide, empty, black space.

There are no flames, no monsters, no other people and no writing.

The huge dark wheel and the small bright old man are the two focal points. The mood is vast and peaceful."""),
('M77', 'M05', False, f"""Scene: the main room of a farmhouse in Japan in the eighteenth century, at night, seen from the front.

Three women of the same family kneel side by side on a straw mat, in one row, facing us, with the same gap between them. From left to right: {GM}; {MO}; and a girl of five, with short bobbed black hair and a small kimono. Each of them holds one small, round, open clay oil lamp in the palms of both hands, in front of her chest. Each lamp has one flame of the same size, and each flame lights the hands and the face behind it. The three look down at their own flame, gentle and serious.

The three lamps are at the same distance from each other, and between them there is only plain, dark background.

Behind them, in the centre, in the half light, stands an open, dark wooden household altar with a few small upright memorial tablets with completely blank fronts. The rest of the room is almost black.

The three flames in a row are the focal point. The hands are natural, with five fingers each. The mood is tender and quiet."""),
('M79', 'M03', False, f"""Scene: the large main hall of a rich Buddhist temple in Japan in the eighteenth century, at night, seen from the front.

The left two thirds of the picture show a great ceremony. In the back stands a wide, rich altar with golden cloth and lacquered steps. On it stand exactly ten tall, white candles in one long, straight row, with equal gaps, all burning. In front of the altar, seven Buddhist priests with completely shaved heads, in rich robes with patterned cloths across one shoulder, kneel in one row with their backs to us. Behind them, closer to us and smaller in number, kneel a wealthy couple in fine silk kimonos, also with their backs to us.

The right third of the picture is separate, quiet and almost bare. There, in the foreground, on the plain wooden floor, stands one round, deep baby basket woven from thick rice straw, with a folded cream blanket inside. It is empty: no baby, no doll. Just beside it stands {LAMP}. This little lamp lights only the basket and the floor around it. Between the basket and the ceremony there is a clear band of darkness. Nobody looks at the basket.

There is no statue and no writing.

The long row of candles and the lonely basket are the two focal points. The mood is splendid on the left and empty on the right."""),
('M80', None, False, """Scene: a wall in the entrance of a large farmhouse in Japan in the eighteenth century, seen exactly from the front, without any perspective. There are only two things in the picture, one above the other.

In the upper half, one long, straight, dark wooden shelf crosses the whole width of the picture. On it stand about twenty upright memorial tablets of dark lacquered wood, side by side in one tight row, each on its own small foot, almost all of the same height. Their fronts are completely blank, and their edges shine a little in the light.

In the lower half, far below the shelf, on a plain, low wooden step, stand exactly five pairs of small straw sandals for children, in one straight row, seen from the front. All pairs have the same size. They are clearly separate from each other, with the same wide gap between them, and there is only plain wood around each pair.

The wall between the shelf and the sandals is plain, dark and empty. Warm lamplight comes from the left. The lamp is not in the picture.

The crowded row of tablets above the five pairs of little sandals is the focal point. There is no person, no writing and no other object. The mood is silent.""")]
def full8(c):
    _, ref, b, s = next(p for p in P8 if p[0] == c); t = style(False, b); assert OLD in t; t = t.replace(OLD, SECOND[ref])
    if c in ('M70b', 'M73b'): t = t.replace(' Make a new composition.', '')
    return t + '\n\n' + s + '\n\n' + END
if __name__ == '__main__':
    o = ['# Mabiki in charcoal: prompts, act 8', '', 'Order: M67 and M68 first; M70 before M70b, M73 before M73b.', '']
    for c, ref, *_ in P8:
        clips, t, mv = MOVE[c]
        o += [f'## {c}. {t}', '', *[f'Voice: « {V(k)} »' for k in clips], '', f'Animation: {mv}', '', 'Attach: reference_fusain.png' + ('' if not ref else f', {ref}.png' if ref in ('M05', 'M03') else f', your finished {ref}'), '', '```', full8(c), '```', '']
    open(D + 'PROMPTS_ACTE8.md', 'w', encoding='utf-8').write('\n'.join(o)); print(len(P8), 'prompts', set(MOVE) ^ {p[0] for p in P8})
