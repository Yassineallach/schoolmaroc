"""PROMPTS_ACTE2.md. The style block, the people and the lamp come from act 1's prompts."""
from make_prompts_act1 import *
MOVE = {r[0]: (r[1], r[2], r[4]) for r in ACTS[1][2]}
MW = 'the midwife, about fifty, strong, with a square kind face, a cream cotton cloth tied over her hair, and a plain grey kimono whose sleeves are tied back with a cord'
OLD = 'Use the attached image only as the reference for the drawing technique and the colours.'
SECOND = {None: OLD,
 'M05': 'Use the first attached image only as the reference for the drawing technique and the colours, and the second attached image only for the faces, hair and clothes of the family: keep those the same.',
 'M12': 'Use the first attached image only as the reference for the drawing technique and the colours, and the second attached image only for the face, hair and clothes of the midwife: keep those the same.',
 'M16': 'Use the first attached image only as the reference for the drawing technique and the colours, and the second attached image for the room, the point of view and the faces and clothes of the people: keep those the same.',
 'M20': 'Use the first attached image only as the reference for the drawing technique and the colours, and the second attached image for the room and for the woman\'s hair and clothes: keep those the same.'}
P2 = [
('M12', 'M05', False, f"""Scene: the main room of a farmhouse in eastern Japan in the eighteenth century, at night. On the left, seen from the side, kneels {MW}. She holds one small newborn in her arms, completely wrapped in cream cloth. The cloth is closed: a small neat bundle, no face. She raises her eyes and asks the family a question.

On the right, facing her, the family kneels close together: {FA}; {MO}, tired, with a cloth band around her forehead; behind them, {GM}, and {GF}. All of them look at the bundle and have not answered yet.

Between the midwife and the family is a clear empty space. In this space, on the floor, stands {LAMP}. Exactly behind it, in the centre of the back wall, is a closed sliding door of plain pale paper with thin wooden bars, seen straight from the front.

The lamp lights all the faces and the bundle clearly. The bundle in the midwife's arms is the focal point."""),
('M12b', None, False, f"""Scene: the inside of a farmhouse in Japan in the eighteenth century, at the end of the night. We look straight out through one wide open doorway in the centre of the picture. Around it are plain dark wooden walls.

In the foreground, on the wooden floor, a little to the left of the doorway, stands {LAMP}.

Outside, thick white mist covers the ground. A narrow path starts at the doorstep and goes straight into the mist, between a few tall, thin bare trees, black at first, then paler and paler until they disappear. There is nobody, no animal, no ghost and no face.

The mist is the palest and largest part of the picture, soft and silent. The place where the path disappears into the white is the focal point. The mood is calm, not frightening."""),
('M13', 'M05', False, f"""Scene: a large farmhouse room in Japan in the eighteenth century, at night, seen from the front. Four groups of people sit or stand one behind the other, facing us, each group a little higher than the one in front of it. Every face is clearly visible, and no face hides another.

First group, in the centre foreground, kneeling and larger than the others: {FA}, and {MO}. They look down at the floor in front of them.
Second group, just behind them, kneeling: {GM}, and {GF}, who has raised one hand to speak.
Third group, behind them: five relatives, men and women of different ages, who lean towards each other and talk.
Fourth group, at the back, standing outside the wide open door: about eight villagers, men and women in work clothes, who look in.

The light comes from a hearth in front of the parents, out of sight: strong and warm on them, softer on each group further back, but still clear on the villagers.

The silent couple, with everyone else at their backs, is the focal point."""),
('M14', 'M05', True, f"""Scene: the gate of a small farm in Japan in the eighteenth century, on a grey, windy autumn day. On the right, just inside a low bamboo fence, stand {FA}, and {MO}. She is expecting a child: her kimono is rounded over her belly, and she rests one hand on it. He looks at the ground.

On the left, on the other side of the fence, stand their two neighbours: a heavy man of about fifty with grey hair in a topknot and his arms crossed, and a thin woman of about fifty with a cotton cloth over her hair, who leans forward, speaks, and points one finger at the couple.

Between the neighbours and the couple is a wide empty space of bare ground and plain pale sky, with only the low fence crossing it. Behind them are a thatched farmhouse, a bare persimmon tree and a harvested field.

The light is flat and grey, without sun. The pointing hand, facing the mother's lowered eyes, is the focal point."""),
('M15', None, True, """Scene: a dirt path that climbs from the lower left to the upper right, in the farmland of eastern Japan in the eighteenth century, in daylight, seen from the side.

In the foreground, six village men in short work clothes and straw sandals climb the path in single file. Together they carry one very long, thick bamboo pole on their shoulders. Four large straw rice bales, round like barrels and tied with rope, hang from the pole between the men. They are so heavy that the pole bends in the middle. The men lean forward, their knees bent and their faces strained.

At the top of the path on the right, smaller, a thin father and mother stand in front of a poor thatched house with their eight children, from a tall boy to a toddler. They wait for the rice.

The sky is plain and pale. The bending pole with its hanging bales is the focal point. The whole pole, all four bales and all six men are entirely visible."""),
('M16', 'M05', False, f"""Scene: the main room of a farmhouse in Japan in the eighteenth century, in the evening, seen from the front. On the left, a sick girl of five with short bobbed black hair lies on a thin quilt under a padded cover, with a folded damp cloth on her forehead. Beside her kneel {MO}, and {FA}. They bow to their visitors in thanks.

On the right kneel four villagers in clean, simple kimonos: an old man, a woman, and a younger couple. They bow politely, with kind faces.

On the floor between the two groups, in one straight row with a clear space around each one, stand four gifts: a small straw bale of rice, a folded roll of striped cloth, three dried fish tied together with straw, and a string of old copper coins with square holes. The rest of the floor is empty.

{LAMP[0].upper() + LAMP[1:]}, behind the gifts, lights the whole room warmly. The row of gifts is the focal point."""),
('M17', 'M16', False, f"""Scene: exactly the same farmhouse room, from the same point of view, some years later. The sick girl and her quilt are gone. On the left kneel the same mother and the same father, now about forty, thinner and very tired. The mother holds a newborn completely wrapped in cream cloth: a small closed bundle, no face.

Behind the parents, their nine other children stand in one line, side by side, from the tallest to the smallest: the eldest is a boy of about sixteen, the youngest a toddler of two. They wear patched kimonos, and every child is clearly visible.

On the right kneel the same four villagers, older. They are still polite, but they do not smile any more: the old man looks into his small, nearly empty cloth purse, and the woman lowers her eyes.

On the floor between the two groups there is now only one gift: one very small cloth bag of rice. The rest of the floor is empty.

The same lamp lights the whole room. The very small bag, facing the long line of children, is the focal point."""),
('M18', None, False, f"""Scene: a very close view, from slightly above, of one newborn completely wrapped in cream cotton cloth, lying on a folded quilt. The cloth is closed: a neat bundle, no face.

A mother's two hands, coming from the bottom of the picture in plain grey striped sleeves, tie a flat cotton band around the middle of the bundle. The knot is half made, and each hand holds one end of the band. The gesture is careful and tender. The hands are natural, with five fingers each.

In the upper right, a little behind, stands {LAMP}. It gives a generous, warm light on the cloth, the hands and the quilt.

The knot between the two hands is the focal point. The mood is gentle: this child is staying."""),
('M19', 'M12', False, f"""Scene: a portrait seen straight from the front, in a dark farmhouse room in Japan in the eighteenth century. In the centre kneels {MW}. She looks straight at us, serious and calm, neither good nor bad.

She holds out her two open hands towards us, palms up, at the height of her waist, one on the left and one on the right, far apart from each other. Both hands are completely empty, the same size, in the same position, like the two pans of a scale. They are natural working hands, with five fingers each. Above each palm there is an empty dark space.

A soft warm light comes from the front and falls equally on her face and on both hands. The background is plain and almost black, without any object.

The two empty hands are the focal point, with her face between them, a little above."""),
('M20', None, False, f"""Scene: a poor farmhouse room in Japan in the eighteenth century, at night. In the centre, a young woman gives birth without a midwife. We see her only from behind. She is fully dressed in a plain grey striped cotton kimono, and her black hair in a low knot has come partly loose. She crouches low on a thick straw mat, and with both raised hands she pulls on a strong straw rope that hangs straight down from a roof beam. Her shoulders and her head, bent forward, show the effort. Nothing of the birth itself is visible: no blood, no baby, no bare skin except her hands and neck.

At the back of the room on the right, smaller, her old mother with white hair in a small bun kneels beside a sunken hearth, heats water in an iron pot, and looks towards her daughter with worry.

On the left, the back wall has one window of pale paper with thin wooden bars. The orange light of the hearth reaches both women.

The hands holding the tight rope are the focal point. The scene is respectful and quiet."""),
('M21', 'M20', False, f"""Scene: the same poor farmhouse room, at the very end of the same night. The old mother is gone and the hearth is only embers. The same young woman is alone.

She kneels on the straw mat in the centre, seen from behind, still, in the same grey striped kimono, her loose black hair falling on her back. Her head is deeply bowed and her shoulders are low. Her arms are in front of her, so we see neither her hands nor what is before her. There is no baby and no bundle anywhere in the picture.

The straw rope hangs from the beam above her, loose and still. On the left, the window of pale paper shows the first grey light of the day, which touches her back and the floor beside her. A large part of the room around her is empty.

Her bowed back is the focal point. The mood is silent: grief, without any gesture."""),
('M22', None, False, f"""Scene: a bare farmhouse room in Japan in the eighteenth century, before dawn, seen straight from the front. There is nobody in it.

On the plain wooden floor, three simple objects stand in one straight row across the picture, very far apart from each other, each with a wide empty space around it. On the left, a small cream blanket, neatly folded. In the centre, one plain wooden bowl, empty. On the right, one brown clay water jug.

Behind the row, exactly in the centre and against the back wall, stands {LAMP}. It lights the three objects and the floor clearly and evenly. The back wall is plain dark wood, without any other object, door or window.

The three separate objects are the focal point. The room is clean, cold and silent."""),
('M23', None, False, """Scene: a street in a Japanese town in the eighteenth century, on a winter night, seen straight from the front. The street and the roofs are covered with snow. No snowflakes are falling.

In the centre stands the great wooden gate of a rich merchant's house, with a heavy tiled roof covered in snow, between two long pale walls. The gate is open. Its two large doors of plain vertical planks are folded back flat against the front wall, one on the left and one on the right of the opening. Each door is as tall as the opening and half as wide.

In the opening stands a woman of about forty in a fine, dark, padded kimono, with her hair well dressed. She holds a round paper lantern and has just seen what lies before the gate: her face is surprised and gentle. Warm light shines from the courtyard behind her.

In the foreground, in the middle of the snow, stands a round, deep straw basket. In it lies one newborn completely wrapped in cream cloth: a small closed bundle, no face. A line of warm light goes from the gate to the basket. One single line of footprints leaves the basket towards the left edge of the picture.

The basket in the warm light is the focal point.""")]
def full2(c):
    _, ref, b, s = next(p for p in P2 if p[0] == c); return style(False, b).replace(OLD, SECOND[ref]) + '\n\n' + s + '\n\n' + END
if __name__ == '__main__':
    o = ['# Mabiki in charcoal: prompts, act 2', '', 'Order: M12 before M19, M16 before M17, M20 before M21.', '']
    for c, ref, *_ in P2:
        clips, t, mv = MOVE[c]
        o += [f'## {c}. {t}', '', f'Voice: « {V(clips[0])} »', '', f'Movement: {mv}', '', 'Attach: reference_fusain.png' + (f' and your finished {ref}' if ref else ''), '', '```', full2(c), '```', '']
    open(D + 'PROMPTS_ACTE2.md', 'w', encoding='utf-8').write('\n'.join(o)); print(len(P2), 'prompts', set(MOVE) ^ {p[0] for p in P2})
