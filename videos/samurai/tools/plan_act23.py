TITLE = 'Samouraïs, act 23 (planned): G307–C06, Himiko act 1 copied'
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from himiko_spread import spread
_notes = ['Admired and feared', 'The lords worry', 'A threat to the samurai', 'Nobunaga decides', 'Thirty thousand men', 'The monks defeated', 'The temple in flames', 'Hunted', 'Into the mountains', 'Ieyasu wins', 'Weapons forbidden', 'The end of an age', 'Inspiration', 'Chapter card VI: Les armes à feu']
_codes = ['G307', 'G308', 'G309', 'G310', 'G311', 'G312', 'G313', 'G314', 'G315', 'G316', 'G317', 'G318', 'G319', 'C06']
# starts one Himiko act 1 first step (1950, -300) ×1.1 after the previous act's last painting
PLAN = {c: v + (n,) for (c, v), n in zip(spread(_codes, (394438, 40491)).items(), _notes)}
