TITLE = "Oni, act 2 (planned): G09–G24, Himiko act 1 copied"
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from himiko_spread import spread
_notes = ['the horned shadow', 'a wicked man dies', 'changed in hell', 'Enma', 'iron clubs', 'the damned', 'the torments',
          'the armies', 'changed alive', 'loose among the living', 'the tale by the fire', 'the character from China',
          'Buddhist texts', 'only eyes', 'one single fog', 'each spirit in its place']
_codes = [f'G{n:02d}' for n in range(9, 25)]
_x, _y, _ = spread([f'G{n:02d}' for n in range(1, 9)], (0, 0))['G08']
# starts one Himiko act 1 first step (1950, -300) x1.1 after act 1's last painting
PLAN = {c: v + (n,) for (c, v), n in zip(spread(_codes, (_x + 1749, _y - 330)).items(), _notes)}
