"""The picture menu shown to the user before every new video: one picture per style, numbered as in SKILL.md, phase 0.

    python style_menu.py [out.jpg]            # default: examples/style_menu.jpg

A new style: put its picture in examples/menu/ and add its line to STYLES, then to phase 0 of SKILL.md.
"""
import os, sys
from PIL import Image, ImageDraw, ImageFont, ImageOps
HERE = os.path.dirname(os.path.abspath(__file__)); EX = os.path.join(HERE, '..', 'examples'); F = os.path.join(HERE, '..', 'assets', 'fonts')
STYLES = [('charcoal', 'Charcoal and chalk'), ('woodcut', 'Woodcut print'), ('engraving', 'Hand-coloured engraving'), ('aquarelle', 'Blue watercolour'), ('board', 'Infinite canvas'), ('storybook', 'Red storybook'), ('collage', 'Paper collage'), (None, 'Another style')]
W, H, G, L, M, TOP = 620, 349, 36, 74, 56, 128
def main(out):
    im = Image.new('RGB', (2 * M + 3 * W + 2 * G, TOP + 3 * (H + L) + 10), (246, 243, 236)); d = ImageDraw.Draw(im)
    big, num, small = [ImageFont.truetype(os.path.join(F, f), s) for f, s in (('Fraunces700.ttf', 52), ('Fraunces700.ttf', 32), ('Inter400.ttf', 26))]
    d.text((M, 34), 'Which style for this video?', font=big, fill=(28, 27, 26))
    for i, (key, name) in enumerate(STYLES):
        x, y = M + i % 3 * (W + G), TOP + i // 3 * (H + L)
        if key: im.paste(ImageOps.fit(Image.open(os.path.join(EX, 'menu', key + '.jpg')).convert('RGB'), (W, H), Image.LANCZOS), (x, y))
        else:
            d.rectangle((x, y, x + W - 1, y + H - 1), fill=(235, 230, 219)); d.text((x + W / 2, y + H / 2), 'Describe it,\nor send a picture', font=small, fill=(80, 76, 70), anchor='mm', align='center', spacing=10)
        d.text((x, y + H + 14), f'{i + 1}. {name}', font=num, fill=(28, 27, 26))
    im.save(out, quality=90)
if __name__ == '__main__': main(sys.argv[1] if len(sys.argv) > 1 else os.path.join(EX, 'style_menu.jpg'))
