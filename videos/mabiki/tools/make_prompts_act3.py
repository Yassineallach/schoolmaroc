"""PROMPTS_ACTE3.md. The style block, the people and the lamp come from act 1's prompts."""
from make_prompts_act1 import *
MOVE = {r[0]: (r[1], r[2], r[4]) for r in ACTS[2][2]}
OLD = 'Use the attached image only as the reference for the drawing technique and the colours.'
SECOND = {None: OLD,
 'M05': 'Use the first attached image only as the reference for the drawing technique and the colours, and the second attached image only for the faces, hair and clothes of the people: keep those the same.',
 'M25': 'Use the first attached image only as the reference for the drawing technique and the colours, and the second attached image only for the river, its banks and its mist: keep those the same.'}
P3 = [
('M24', None, False, """Scene: a small village cemetery in Japan in the eighteenth century, at nightfall, seen straight from the front. Six simple upright gravestones, rough and grey, about knee high, stand in one row across the picture, three on the left and three on the right, with a clear space around each one. The stones are plain, with nothing carved on them.

On the ground in front of each stone stand one small open oil dish with one flame (no glass), and one thin stick of incense. The six flames light the stones softly.

Between the third and the fourth stone, exactly in the centre of the picture, there is a wide gap in the row, as wide as two graves. Here the ground is bare, flat, dark earth: no stone, no lamp, no incense, no flowers, no hole and no mound.

Behind the row is a low earth bank with a few thin bare trees, and a plain, dark grey evening sky. There is nobody.

The empty ground in the centre, between the lit graves, is the focal point. The mood is silent."""),
('M25', None, False, """Scene: the bank of a wide, calm river in the countryside of Japan in the eighteenth century, at dawn. In the foreground on the left, seen from behind, a young farmer and his wife kneel side by side on the low grassy bank, close to the water. He is lean, with a shaved crown, a small black topknot and a short dark work jacket. She has black hair in a low simple knot and a plain grey striped kimono. Their heads are bowed, and we do not see their faces. Their hands are empty and rest on their knees.

On the river, to the right of the centre, a small parcel of rice straw floats away from them. It is as long as a forearm, completely closed, and tied with straw cord at three places. Nothing shows out of it. Around it is a wide empty surface of water with a few soft ripples; no reed, branch or rock touches it.

The river goes back towards the upper right and disappears into thick, pale mist. The far bank is only a faint line. The sky is plain and pale grey, with a little warm orange light low on the horizon that touches the water.

The grass and the reeds are black and grey, without any green or blue. The small straw parcel, alone on the water, is the focal point. The mood is quiet and sad."""),
('M26', 'M25', False, """Scene: the same river, now at night, seen from the middle of the water, straight from the front. The river is very wide. It starts across the whole bottom of the picture and goes straight away from us, narrower and narrower, to a point in the centre of the horizon, where a low, thin mist lies on the water.

On the left and on the right, the two banks are low and black, with a few reeds and far, bare trees. They stay near the edges of the picture.

Above the point where the river disappears hangs one full moon, cream white, in a plain dark sky. Its light makes one long, broken path of pale chalk strokes on the water, from the horizon to the foreground. The rest of the water is dark and smooth.

There is nobody, no boat, no parcel, no lantern, no spirit and no floating light. Everything is black, grey and cream, without any blue.

The place where the shining river meets the horizon is the focal point. The mood is vast and calm."""),
('M27', 'M05', False, f"""Scene: a farmhouse room in Japan in the eighteenth century, at night, cut open from the side like a model, so that we see the room and also what is under its floor.

The wooden floor is one straight horizontal line across the whole picture, a little below the middle. It is made of thick planks, seen from their cut edge, held up by short wooden posts that stand on flat stones.

Above the floor, the family sleeps on thin quilts under padded covers, all lying flat, their heads on small pillows. From left to right: {FA}; his son of eight and his daughter of five, close together under one cover; and {MO}. She sleeps on her side, a little apart from the others, with her calm face turned to the right. On her right, the floor is empty for a width of one sleeping place. On the far left, a sunken hearth holds a few orange embers, which light the sleepers softly.

Under the floor, between the posts, is a low, dark, empty space, then plain dark earth that fills the bottom quarter of the picture. The earth is smooth and undisturbed: no object, no hole, no bones, no bundle and no animal. Under the empty place beside the mother, the space is completely clear, without a post.

The sleeping mother with the empty place beside her is the focal point. The mood is peaceful."""),
('M28', 'M05', True, f"""Scene: a medicine shop in a small Japanese town in the eighteenth century, in daylight, seen straight from the front.

The whole back wall is one large wooden medicine cabinet: small square drawers, all closed and all the same size, in six straight rows that go up almost to the ceiling. Each drawer has one small round metal pull and nothing written on it. The left two thirds of the cabinet are completely visible, with nothing in front of them except the shopkeeper's head and shoulders.

In front of the cabinet, left of the centre, the shopkeeper kneels on a raised wooden floor behind a low counter. He is a well-fed man of about fifty with grey hair in a topknot and a fine dark kimono. On the counter stand a small pair of hand-held scales and three little packets of folded paper. He looks at the customer politely, without a smile, with one hand flat in front of the packets.

On the right, on the lower earth floor of the entrance, stands {FA}. His clothes are patched and dusty. He looks down at his own open hand, held out in front of him: in the palm lie three small copper coins with square holes. His face is worried.

Sunlight comes from the street on the right. The wood is brown grey, without any green or blue. The open hand with only three coins, lower than the counter, is the focal point."""),
('M29', 'M05', False, f"""Scene: a farmhouse room in Japan in the eighteenth century, at night, seen from the front. A husband and his wife kneel on the bare wooden floor, face to face but far apart: he on the left, she on the right, with a wide empty floor between them.

On the left, {FA}. He sits with his hands on his knees and lowers his eyes, embarrassed.

On the right, {MO}. She stretches one arm straight out in front of her, low, just above the floor. Her fingertips touch one small flat packet of folded cream paper that lies on the floor, a little to the right of the centre, and she pushes it back towards him. She turns her face away from it, to the right, hurt and serious. Her other hand holds the collar of her kimono closed.

The floor between the packet and the husband is completely empty. In the background, exactly in the centre and well behind the couple, stands {LAMP}. It lights both faces, the arm and the packet clearly. The back wall is plain dark wood.

The small paper packet under the wife's fingertips is the focal point. The hands are natural, with five fingers each.""")]
def full3(c):
    _, ref, b, s = next(p for p in P3 if p[0] == c); return style(False, b).replace(OLD, SECOND[ref]) + '\n\n' + s + '\n\n' + END
if __name__ == '__main__':
    o = ['# Mabiki in charcoal: prompts, act 3', '', 'Order: M25 before M26.', '']
    for c, ref, *_ in P3:
        clips, t, mv = MOVE[c]
        o += [f'## {c}. {t}', '', f'Voice: « {V(clips[0])} »', '', f'Movement: {mv}', '', 'Attach: reference_fusain.png' + (f' and your finished {ref}' if ref else ''), '', '```', full3(c), '```', '']
    open(D + 'PROMPTS_ACTE3.md', 'w', encoding='utf-8').write('\n'.join(o)); print(len(P3), 'prompts', set(MOVE) ^ {p[0] for p in P3})
