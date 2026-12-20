TITLE = 'Samouraïs, act 16 (planned): G187–G207, Himiko act 1 copied'
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from himiko_spread import spread
_notes = ['Tadakatsu', 'Fifty-five campaigns', 'In the front line', 'Serving Ieyasu', 'A giant', 'Tonbo-giri', 'The antlered helmet', 'Samurai among samurai', 'Sanada Yukimura', 'The demon of war', 'The Sanada and the Tokugawa', 'Hidetada on the Nakasendo', 'Ueda, 1600', 'The siege held', 'Too late for Sekigahara', 'The oath', 'Osaka', 'Almost reaching Ieyasu', 'The fall', 'The greatest warrior of Japan', 'Ieyasu, 1616']
_codes = ['G187', 'G188', 'G189', 'G190', 'G191', 'G192', 'G193', 'G194', 'G195', 'G196', 'G197', 'G198', 'G199', 'G200', 'G201', 'G202', 'G203', 'G204', 'G205', 'G206', 'G207']
# starts one Himiko act 1 first step (1950, -300) ×1.1 after the previous act's last painting
PLAN = {c: v + (n,) for (c, v), n in zip(spread(_codes, (240053, 26895)).items(), _notes)}
