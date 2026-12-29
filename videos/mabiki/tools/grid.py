"""A piece of a picture, enlarged, with its coordinates: grid.py OUT WIDTH  NAME x0 y0 x1 y1 step  [NAME x0 y0 x1 y1 step ...]"""
import sys, cv2, numpy as np
o, w, v = sys.argv[1], int(sys.argv[2]), sys.argv[3:]; R = []
for i in range(0, len(v), 6):
    n, (x0, y0, x1, y1, st) = v[i], map(int, v[i + 1:i + 6]); a = cv2.imread(n if '/' in n else f'img/{n}.png')[y0:y1, x0:x1]; k = w / a.shape[1]; a = cv2.resize(a, None, fx=k, fy=k, interpolation=cv2.INTER_CUBIC); a = np.clip((a / 255.) ** .8 * 255, 0, 255).astype(np.uint8)
    for x in range((x0 + st - 1) // st * st, x1, st): X = int((x - x0) * k); cv2.line(a, (X, 0), (X, a.shape[0]), (150, 150, 0), 1); cv2.putText(a, str(x), (X + 2, 12), 0, .42, (255, 255, 0), 1)
    for y in range((y0 + st - 1) // st * st, y1, st): Y = int((y - y0) * k); cv2.line(a, (0, Y), (a.shape[1], Y), (150, 150, 0), 1); cv2.putText(a, str(y), (2, Y - 3), 0, .42, (0, 255, 255), 1)
    R.append(a[:, :w] if a.shape[1] >= w else cv2.copyMakeBorder(a, 0, 0, 0, w - a.shape[1], 0))
cv2.imwrite(o, np.vstack(R))
