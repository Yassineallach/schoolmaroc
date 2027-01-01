"""PROMPTS_ACTE9.md. The style block and the people come from the prompts of act 1."""
from make_prompts_act1 import *
from make_prompts_act7 import OLD, ST
MOVE = {r[0]: (r[1], r[2], r[4]) for r in ACTS[8][2] if r[0] != '='}
FAM9 = ST + 'and the second attached image only for the faces, hair and clothes of the father and the mother: keep those the same.'
SECOND = {None: OLD, 'M05': FAM9, 'M85': ST + 'and the second attached image for everything else: keep the same scene, the same places, the same sizes and the same point of view.',
 'M01': ST + 'and the second attached image only for the room, the point of view and the faces of the father and the mother, who are the two people on the right: keep those the same, but now it is day.',
 'M07': ST + 'and the second attached image only for the seedlings and the dark earth: keep those the same.'}
ATT = {None: '', 'M05': ', M05.png', 'M01': ', M01.png', 'M07': ', M07.png', 'M85': ', your finished M85'}
P9 = [
('M81', 'M05', False, True, f"""Scene: a wide grassy hillside in eastern Japan in the eighteenth century, on a bright, windy spring morning, seen from a little below, so that the people stand out against the sky.

In the centre stands {FA}. We see him from the side, turned to the right. He lifts his baby high above his head with both hands, held firmly under the arms, and laughs up at it. The baby is about one year old, with short black hair and a small, plain, pale kimono. It looks down at its father, laughs and stretches out both arms. Close to them on the right stands {MO}. She is turned to the two of them, laughs, and holds one hand up towards the baby's feet.

Tall, thin grass covers the whole hillside from edge to edge, in black charcoal and cream, and all of it bends to the right in the wind. Far behind, small and pale, lie soft grey hills. The upper two thirds of the picture are a plain, empty, pale sky, and the baby is clearly seen against it.

There is no house, no tree and no other person. Nothing in the picture is green.

The laughing baby against the sky is the focal point. The hands are natural, with five fingers each. The mood is light, windy and full of joy."""),
('M82', None, False, False, f"""Scene: a quiet room in a house in Japan in the eighteenth century, late at night, seen from the front. A father writes in his diary after the death of his child. The child is not in the picture.

On the left of the centre, on the straw matting, kneels a man of about forty, with a broad, gentle face, the top of his head shaved and the rest of his black hair in a small topknot, and a plain dark kimono. He sits behind a low wooden writing desk, turned a little to the right. On the desk lies one open book of thin Japanese paper. Its two pages are large, pale and completely blank. He holds a writing brush upright in his right hand, just above the page, but he does not write. His head is bowed, his eyes are almost closed, and his face is full of sorrow.

On the right, on the matting, apart from him, lies one very small, pale child's kimono, carefully folded. Just behind it stands a child's toy, a pinwheel: a thin upright bamboo stick in a small block of wood, with one round wheel of eight pale paper blades at the top, seen exactly from the front. The wheel is as large as the man's face. Behind it there is only plain, dark wall, and nothing touches it.

Between the man and the kimono stands {LAMP}. It lights the blank pages, his bowed face, the little kimono and the pinwheel. The rest of the room is plain and dark.

The man's face is the focal point, and then the little kimono with the pinwheel. The hands are natural, with five fingers each. There is no altar and no other person. The mood is silent and very sad."""),
('M82b', 'M05', False, False, f"""Scene: a room in a farmhouse in eastern Japan in the eighteenth century, in the middle of the night, seen from the front.

In the foreground, in the centre, on a small quilt on the floor, lies a sick baby, about eight months old, with short black hair, under a thin cover up to its chest. Its face is uncovered, a little flushed, and its eyes are closed. On the left, close to the baby, kneels {MO}. She lays a small, folded, damp cloth on the baby's forehead. On the right kneels {FA}. He leans forward, with both hands on his knees, and watches the baby's face. Both are tired and worried, and wide awake.

Beside the mother, on the left, stands a small wooden bowl of water. Beside the father, on the right, stands {LAMP}. It lights the baby and the two faces.

Behind them, the whole back wall is one wide row of closed sliding paper doors, with thin wooden bars, seen exactly from the front. It is night outside: the paper is almost black, and no light comes through it. The doors are clearly seen above and between the two parents.

There is no other person, and no other object.

The baby's face between its two parents is the focal point. The hands are natural, with five fingers each. The mood is tender and anxious."""),
('M84', None, False, False, f"""Scene: the office of a village headman in eastern Japan around 1790, in the late afternoon, seen from the front.

In the centre stands a low wooden table. On it lies one large open register of Japanese paper, tilted a little towards us, so that we clearly see its two wide, pale pages. They are completely blank. Two men kneel behind the table, side by side, and bend over the register. On the left is an official of about fifty, with a stern face, the top of his head shaved, a neat grey topknot, and a plain dark formal jacket with stiff, pointed shoulders over a grey kimono. He points at one of the pages with his finger. On the right is a Buddhist priest of about sixty, with a completely shaved head, a plain dark robe and a pale band of cloth over one shoulder. His hands are on his knees. Both men look worried and severe.

On the far right, a wide sliding door stands open. Through it, in grey evening light, we see one abandoned farmhouse in tall wild grass: its thatched roof has fallen in on one side, and its door is gone. There is nobody there and no smoke.

On the left end of the table stands {LAMP}. It lights the two pages and the two faces from below. The rest of the room is plain and dark.

The two blank pages with the two faces above them are the focal point. The hands are natural, with five fingers each. There is no writing anywhere. The mood is grave."""),
('M85', None, False, False, f"""Scene: the inside of a small Buddhist village temple in eastern Japan around 1800, in the evening, seen from the front.

In the centre of the picture, on a plain low wooden stand, stands one very large painted wooden tablet in a simple dark frame, wider than it is high. It faces us exactly from the front and takes up almost half the width of the picture. It is an old painting on pale, bare wood, with simple black lines. It shows a young village woman with a low knot of black hair and a plain grey kimono. She kneels on the left half of the tablet, seen from the side and turned to the left. Her head is bowed, and her empty hands lie on her knees. On the right half of the tablet, behind her back, is a plain, pale paper screen, and on this screen falls her shadow: one large, clear, flat, dark grey shape that shows her head and shoulders from the side, also turned to the left. The shadow is an ordinary human shadow. Above its head there is a wide, empty space of pale screen. There is no baby in the painting.

On the left of the tablet stands a Buddhist priest of about sixty, with a completely shaved head, a plain dark robe and a pale band of cloth over one shoulder. He points at the painted shadow with a long, thin stick, without covering the painting. He looks at the villagers with a serious face.

Along the lower edge of the picture, seen from behind and only down to the shoulders, sit about seven villagers, men and women in plain dark clothes. They look up at the tablet. Their heads stay below the painting and do not cover it.

On the right of the tablet stands {LAMP}. It lights the painting strongly, then the priest's face, and only the edges of the villagers' hair. The rest of the temple is black.

The painted tablet, and above all the shadow in it, is the focal point. The hands are natural, with five fingers each. There is no writing and no statue. The mood is that of people listening to a warning."""),
('M85b', 'M85', False, False, """Scene: exactly the same picture. The priest, his stick, the villagers, the lamp, the tablet, its frame, the painted woman and the paper screen do not change place, size or look at all.

Only the painted shadow on the paper screen of the tablet is different. It has the same place, the same size and the same dark grey colour, but it is now the shadow of a demon: two long, curved, pointed horns grow up from the top of its head, its hair stands up in wild points, and its mouth is open with one sharp tooth. It is still one flat shape without eyes. The painted woman in front of it is still an ordinary young woman with a calm, bowed face.

The horned shadow is the focal point. The mood is that of a sudden fright."""),
('M86', 'M01', False, True, f"""Scene: the inside of a farmhouse in eastern Japan around 1850, on a bright morning, seen from the front, in full daylight. The wooden floor and the plain wall at the back are pale and sunny. The sun comes from the right, through a wide open sliding door at the right edge of the picture.

In the centre, on a thin folded quilt on the floor, lies a healthy baby, about six months old, with short black hair. It is wrapped loosely in cream cloth, its face is uncovered, and it laughs and waves one small hand.

Around the baby, in a wide half circle facing us, a family kneels and looks down at it, and everybody smiles. There are exactly six people around the baby, clearly separate from each other, in this order from left to right: {FA.replace('about thirty', 'now about thirty-eight')}; a girl of about eleven, with black hair tied at the back of her neck; a boy of about nine, with a small tuft of black hair on top of his head; a boy of about six, with the same small tuft; a girl of about four, with short bobbed black hair, who leans forward on both hands to see the baby better; and {MO.replace('about twenty-five', 'now about thirty-three')}. The children wear plain, simple grey and dark kimonos. There is an empty space of floor around the quilt.

The upper left part of the picture is only plain, pale, empty wall, without beams, furniture or shadow.

There is no lamp, no grandparent and no other person. Nothing in the picture is green.

The laughing baby is the focal point, and then the row of four children. The hands are natural, with five fingers each. The mood is warm and bright: the opposite of a silent night."""),
('M87', 'M07', True, True, """Scene: a vegetable field in the Japanese countryside today, in the twenty-first century, on a clear morning, seen from the front and from low down, close to the earth.

Across the whole width of the foreground runs one long, straight row of young seedlings in dark, loose earth. Each seedling has two to four small, soft green leaves and a thin stem. They stand close together. Behind this row, two more rows run parallel to it, a little smaller.

On the left, behind the first row, kneels a Japanese grandmother of about seventy, with short grey hair under a wide cotton sun hat, a checked work shirt, plain trousers and rubber boots. With two fingers she gently pulls one small seedling out of the row, and she looks at her granddaughter with a smile. On the right, behind the same row, kneels a little Japanese girl of about six, with two short black pigtails, a plain T-shirt, short trousers and small rubber boots. With both hands she holds up one small clay pot in front of her chest. In the pot, in fresh earth, stands one single green seedling. She looks at it with a proud, tender face.

Far behind them, small and pale, stand a modern country house with a tiled roof and one small white pickup truck. Above them is a plain, pale, empty sky.

Only the seedlings are green. The people, their clothes, the hills and the house are only in black, grey, cream and a little warm orange.

The little pot with its one seedling in the girl's hands is the focal point. The hands are natural, with five fingers each. There is no one else, and no writing. The mood is peaceful.""")]
def full9(c):
    _, ref, g, b, s = next(p for p in P9 if p[0] == c); t = style(g, b); assert OLD in t; t = t.replace(OLD, SECOND[ref])
    if c == 'M85b': t = t.replace(' Make a new composition.', '')
    return t + '\n\n' + s + '\n\n' + END
if __name__ == '__main__':
    o = ['# Mabiki in charcoal: prompts, act 9', '', 'Order: M85 before M85b.', '']
    for c, ref, *_ in P9:
        clips, t, mv = MOVE[c]
        o += [f'## {c}. {t}', '', *[f'Voice: « {V(k)} »' for k in clips], '', f'Animation: {mv}', '', f'Attach: reference_fusain.png{ATT[ref]}', '', '```', full9(c), '```', '']
    open(D + 'PROMPTS_ACTE9.md', 'w', encoding='utf-8').write('\n'.join(o)); print(len(P9), 'prompts', set(MOVE) ^ {p[0] for p in P9})
