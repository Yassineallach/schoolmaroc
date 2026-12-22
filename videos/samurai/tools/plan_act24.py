TITLE = 'Samouraïs, act 24 (planned): G320–G337, Himiko act 1 copied'
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from himiko_spread import spread
_notes = ['The virtues', 'A life of discipline', 'Masters of the battlefield', 'Trained for every weapon', 'Something on the horizon', "The strangers' weapon, 1543", 'Through the armour', 'The Japanese copy', 'The gun units', 'The mass of the armies', 'War is no longer the same', 'Fire from the castle', 'A country torn apart', 'Five hundred guns', 'Arrow and bullet', 'Fifteen arrows for one shot', 'Bullets that stray', 'The rain']
_codes = ['G320', 'G321', 'G322', 'G323', 'G324', 'G325', 'G326', 'G327', 'G328', 'G329', 'G330', 'G331', 'G332', 'G333', 'G334', 'G335', 'G336', 'G337']
# starts one Himiko act 1 first step (1950, -300) ×1.1 after the previous act's last painting
PLAN = {c: v + (n,) for (c, v), n in zip(spread(_codes, (412401, 42966)).items(), _notes)}
