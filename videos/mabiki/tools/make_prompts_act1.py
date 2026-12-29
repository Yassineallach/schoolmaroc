"""PROMPTS.md, act 1. The words of the narration are read from the clips."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_storyboard import ACTS, V, D
MOVE = {r[0]: (r[1], r[2], r[4]) for r in ACTS[0][2]}
def style(green=False, bright=False, two=False):
    col = 'Only black, soft grey, cream chalk and a little warm orange chalk' + (', plus one soft young green used only on the plants in the field or the pot.' if green else '.')
    return ('Wide landscape illustration, 16:9, the scene fills the whole frame from edge to edge, with no border, no margin and no vignette. ' + ('Use the first attached image only as the reference for the drawing technique and the colours, and the second attached image only for the faces, hair and clothes of the family: keep those the same.' if two else 'Use the attached image only as the reference for the drawing technique and the colours.') + ' Make a new composition. '
            'Hand-drawn charcoal and chalk on rough ' + ('cream paper, in daylight: black charcoal lines, large areas of pale paper' if bright else 'black paper: smudged edges, visible paper grain, broken chalk strokes, large areas left black') + '. ' + col + ' No shine, no photographic detail, no text, no writing.')
END = 'Keep every head, hand and important object well inside the picture, with a clear band of plain background, one tenth of the height, along the top and the bottom.'
MO = 'the mother, about twenty-five, with a round face, black hair tied in a low simple knot, and a plain grey cotton kimono with narrow stripes'
FA = 'the father, about thirty, lean, with the top of his head shaved and the rest of his black hair in a small topknot, wearing a short dark work jacket with a rope belt'
GM = 'the grandmother, about seventy, small and wrinkled, with white hair in a small bun and a plain dark kimono'
GF = 'the grandfather, about seventy, with a thin white topknot, a short white beard and a plain dark kimono'
LAMP = 'a small open oil dish with one flame, on a low wooden stand (no glass)'
REF, FAM = 'reference_fusain.png', 'reference_fusain.png and your finished M05 (for the faces and clothes)'
P = [
('M05', REF, True, True, f"""Scene: a farmhouse in eastern Japan in the eighteenth century, on a bright spring morning, seen from the garden. The family is on the raised wooden veranda, under the edge of a thick thatched roof.

In the centre, {FA}, stands and carries his daughter on his back: she is five, with short bobbed black hair, and she laughs with her cheek against his shoulder. Beside him on the right kneels {MO}. She ties the hair of her son, who sits in front of her: he is eight, with black hair gathered in a small tuft on top of his head, and a short plain kimono. On the left sit {GM}, and {GF}. They watch the children and smile.

Behind them, on the right third of the picture, a vegetable field goes back to low hills, with straight rows of small young plants in soft green.

Sunlight comes from the left, on the faces and the wooden floor. The father and his laughing daughter are the focal point."""),
('M01', FAM, False, False, f"""Scene: inside a farmhouse in eastern Japan in the eighteenth century, at night. In the centre of the picture, on a thin folded quilt on the wooden floor, lies one small newborn completely wrapped in cream cloth. The cloth is closed: we see only a small, neat bundle, no face.

Around it, in a half circle facing us, a family kneels and looks down at the bundle in silence. From left to right: {GF}; {GM}; {MO}, tired, with a plain cloth band around her forehead; {FA}. Their hands rest on their own knees. Nobody touches the bundle, and there is a clear empty space of floor around it.

The only light is {LAMP}, beside the bundle: strong warm light on the cream cloth, weaker on the four grave faces, almost nothing on the dark beams behind them. The upper left corner of the picture stays empty and black.

The cream bundle is the brightest thing in the picture and the focal point. The mood is calm and heavy, like before a decision."""),
('M02', REF, False, True, """Scene: a wide view over a farming plain in eastern Japan in the eighteenth century, at dawn, seen from a low hill. In the foreground on the left, seen from behind, two small travellers walk down a dirt road with round straw hats and walking sticks.

In the middle of the picture, a village of about ten farmhouses with thick thatched roofs, spread out among flooded rice fields and vegetable fields. The roofs are clearly separate from each other. No smoke rises from any of them.

Far away on the right, small and pale, stands a Japanese castle keep with three stepped roofs, at the foot of long soft grey mountains. A low orange sun has just risen behind the mountains. The upper third of the picture is a plain empty sky.

The village in the morning light is the focal point."""),
('M03', REF, False, False, f"""Scene: three identical baby baskets stand side by side on a dark wooden floor, seen straight from the front, the same size and evenly spaced across the whole width. Each one is a round, deep basket woven from thick rice straw, as farmers used in northern Japan, about as high as a stool, with a folded cream blanket inside whose edge shows above the rim. The baskets are empty: no baby, no doll.

Just behind each basket, a little to its right, stands its own lamp: {LAMP}. The three flames are identical. Each lamp lights only its own basket, with a pool of warm light on the floor, and there is a clear band of darkness between one basket and the next.

The wall behind is almost black. The three baskets in a row are the focal point."""),
('M06', REF, True, False, """Scene: a low wooden writing desk in a village house in eighteenth-century Japan, at night, seen exactly from directly above, without any perspective.

In the middle of the desk lies one large sheet of pale handmade paper, completely blank, its edges straight and parallel to the edges of the picture. It takes up half the width and most of the height of the picture. It is written on later, so nothing at all may be drawn on it: no signs, no stains, no shadow.

On the right of the sheet, a man's hand, coming from the lower right corner in a plain dark sleeve, holds a writing brush upright, its black tip just beside the edge of the paper, not touching it. Next to it is a small black ink stone. On the left of the sheet stands a shallow clay pot full of young seedlings, each with two small round leaves, soft green.

Warm lamplight falls evenly on the sheet and fades into black at the corners. The blank sheet is the focal point."""),
('M07', REF, True, False, """Scene: a vegetable field in Japan, very close to the ground, early in the morning. In the foreground, one straight furrow of dark, loose earth crosses the whole picture from left to right. In it stand about fifteen young radish seedlings, each with a thin pale stem and two small round green leaves. They are far too crowded: they touch, lean on each other and hide each other from the light.

From the upper right, a farmer's hand, strong and used to work, with a rolled dark sleeve, comes down to the centre of the row and holds one single seedling between thumb and finger. This seedling is half pulled out: its thin white root is just leaving the earth, and a few crumbs of soil fall.

Behind, soft and dark, the other furrows go back into the shade. Pale morning light comes from the left and touches the leaves, the fingers and the edge of the furrow.

The two fingers holding the single seedling are the focal point."""),
('M07b', REF, True, True, """Scene: a large vegetable field in Japan at midday in full sunlight, some weeks later. Straight furrows start at the bottom of the picture and run to the horizon, where they meet in the centre. In each furrow stand strong, healthy radish plants with large, wide-open green leaves. They are well spaced: every plant has clear dark earth all around it, and no plant touches another.

On the left, small and far away, a farmer with a round straw hat stands with a hoe on his shoulder and looks over his field. Far behind are a thatched farmhouse and low hills. The sky is plain and pale.

The large plants in the foreground and the lines of green going to the horizon are the focal point. This is a generous, peaceful picture."""),
('M08', FAM, False, False, f"""Scene: the hearth of a Japanese farmhouse at night, seen from the front at floor level. In the foreground, eight identical plain wooden bowls stand in one straight row on the floorboards, across the whole width of the picture, with the same space between them. The three bowls in the middle are full of hot millet porridge, heaped above the rim. The other five are empty.

Behind the row, in the centre, kneels {MO}. She holds a wooden ladle just above the middle bowl. Next to her, a black iron pot hangs from a hook over the sunken square hearth.

The embers of the hearth are the only light: strong orange behind the three full bowls and on her hands, weaker on her calm, careful face. The empty bowls on both sides are dim but clearly visible.

The three full bowls are the focal point."""),
('M09', FAM, False, False, f"""Scene: a very close view of two faces side by side in total darkness, seen from the front, from the shoulders up. On the left, {FA}. On the right, {MO}. Their shoulders touch.

Both look down at the same point, just below the picture, that we cannot see. They are not cruel and not crying: they are serious, tired, and sure of what they have decided. The mother's lips are closed. The father's brow is slightly tense.

The only light comes from a hearth below them, out of sight: warm orange under their chins, on their cheeks and in their eyes. The tops of their heads and the background fall into black.

Their two pairs of lowered eyes are the focal point."""),
('M10', REF, False, False, """Scene: the street of a small post town in Japan in the eighteenth century, at night, seen from the end of the street. In the foreground on the left, a poor woman of about thirty stands alone in a worn, faded kimono, a cotton cloth over her hair. She holds a small round paper lantern low in front of her and looks aside. She is dignified and tired. Her lantern is the brightest light in the picture.

On the right, a row of six wooden houses goes back down the street. Each one has one large sliding window of white paper with thin wooden bars. A soft warm light shines behind each window, and on the paper is the clear, simple shadow of an ordinary family at home: a farmer with a hoe on his shoulder, a merchant with an abacus, a carpenter with a saw, a grandmother with a cane, a couple with a child, a woman at a loom. One household for each window.

The sky and the wet street are black, with thin reflections of the lantern. The woman's face is the first focal point, and the line of lit windows is the second."""),
('M11', REF, False, False, f"""Scene: a dark corridor in a Japanese farmhouse at night. A sliding door of white paper and thin wooden bars stands half open in the centre, and we look through the opening into a small room. The two halves of the door, left and right, are large, plain and almost black.

In the room, in the middle of the opening, two newborns lie side by side on one folded quilt on the floor. Each is completely wrapped in the same cream cloth, tied with the same thin cord. The cloths are closed: two small neat bundles, exactly the same size and shape, no faces. A small space separates them.

Behind them, against the back wall of the room, stands {LAMP}. It lights both bundles equally and draws a thin warm line along the edges of the door. There is nobody else in the picture.

The two identical bundles are the focal point.""")]
def full(c): _, ref, g, b, s = next(p for p in P if p[0] == c); return style(g, b, ref == FAM) + '\n\n' + s + '\n\n' + END
if __name__ == '__main__':
    o = ['# Mabiki in charcoal: prompts, act 1', '', 'Make M05 first: it fixes the faces of the family. Then attach it wherever it is asked for. Clip 4 is a map that I draw: no picture needed.', '']
    for c, ref, *_ in P:
        clips, t, mv = MOVE[c]
        o += [f'## {c}. {t}', '', f'Voice: « {V(clips[0])} »', '', f'Movement: {mv}', '', f'Attach: {ref}', '', '```', full(c), '```', '']
    open(D + 'PROMPTS.md', 'w', encoding='utf-8').write('\n'.join(o)); print(len(P), 'prompts', len('\n'.join(o)))
