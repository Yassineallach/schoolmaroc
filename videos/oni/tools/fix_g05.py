"""G05 (second version): the fifth oni has three fingers. Takes out the thumb-like crease left on the raised palm
and joins two fingers of the hanging hand, so each hand counts three. Reads src/G05.orig.png, writes src/G05.png."""
import os
import cv2, numpy as np
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'aquarelle', 'src')
a = cv2.imread(f'{D}/G05.orig.png'); m = np.zeros(a.shape[:2], np.uint8)
cv2.polylines(m, [np.array([(1460, 676), (1458, 685), (1456, 696)])], False, 255, 5)   # between the last two fingers
f = cv2.inpaint(a, m, 5, cv2.INPAINT_TELEA).astype(np.float32); b = a.astype(np.float32)
hp = b - cv2.GaussianBlur(b, (0, 0), 2.5); g = np.roll(hp, (110, 90), (0, 1))          # the wash's grain, from his chest
w = cv2.GaussianBlur(m, (0, 0), 1).astype(np.float32)[..., None] / 255
cv2.imwrite(f'{D}/G05.png', np.clip(b * (1 - w) + (f + g * .7) * w, 0, 255).astype(np.uint8))
# the palm's crease: covered with the forearm's own brushwork, just below it
a = cv2.imread(f'{D}/G05.png').astype(np.float32); c, src, r = (1231, 517), (1227, 550), (15, 12)
m = np.zeros(a.shape[:2], np.uint8); cv2.ellipse(m, c, r, 0, 0, 360, 255, -1)
w = cv2.GaussianBlur(m, (0, 0), 1.6).astype(np.float32)[..., None] / 255
sh = np.roll(a, (c[1] - src[1], c[0] - src[0]), (0, 1))
cv2.imwrite(f'{D}/G05.png', np.clip(a * (1 - w) + sh * w, 0, 255).astype(np.uint8))
