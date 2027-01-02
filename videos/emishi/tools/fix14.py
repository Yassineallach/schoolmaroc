"""Picture 14: topknots were given up in the 1870s; the two scholars of 1900 lose theirs. Background cloned from beside, the line of the head drawn again."""
import sys, cv2, numpy as np
from scipy.interpolate import PchipInterpolator as P
a = cv2.imread(sys.argv[1]).astype(np.float32); Z = 4; h, w = a.shape[:2]; yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
def bun(a, curve, box, shift):
    c = P(*zip(*curve)); x0, y0, x1, y1 = box; m = np.clip((c(np.clip(xx, x0, x1)) - yy) * .9 + .3, 0, 1) * np.clip((xx - x0) / 3, 0, 1) * np.clip((x1 - xx) / 3, 0, 1) * np.clip((yy - y0) / 3, 0, 1); src = np.roll(a, -shift, 1); a = a * (1 - m[..., None]) + src * m[..., None]
    l = np.zeros((h * Z, w * Z), np.uint8); u = np.linspace(curve[0][0], curve[-1][0], 200); cv2.polylines(l, [np.stack([u * Z, (c(u) + .4 * np.sin(u * .5)) * Z], 1).astype(np.int32)], False, 255, int(2.3 * Z), cv2.LINE_AA); k = (cv2.resize(l, (w, h), interpolation=cv2.INTER_AREA) / 255.)[..., None]; return a * (1 - k) + np.array([34, 36, 38]) * k
a = bun(a, [(202, 78), (211, 68), (224, 58.5), (240, 52), (256, 48.5), (272, 47.5), (288, 48.8)], (194, 8, 291, 90), -96)
a = bun(a, [(1073, 52.5), (1085, 55.5), (1096, 60.5), (1106, 67), (1114, 74), (1123, 83)], (1070, 22, 1150, 92), 88)
cv2.imwrite(sys.argv[2], a.clip(0, 255).astype(np.uint8)); cv2.imwrite('out/h.png', np.hstack([cv2.resize(a[0:130, 120:400], None, fx=3, fy=3), cv2.resize(a[0:130, 940:1346], None, fx=3, fy=3)]))
