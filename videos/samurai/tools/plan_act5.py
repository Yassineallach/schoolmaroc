TITLE = 'Samouraïs, act 5 (planned): G50–G71, Himiko act 1 copied'
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from himiko_spread import spread
_notes = ['Sekigahara, 1600', 'Peace in Edo', 'Dismissed', 'Seppuku', 'Merchant or policeman', 'Rônin', 'Hired swords', 'Japan closed', 'The black ships, 1854', 'The ports open', 'New things', 'The old way and the new', 'Meiji: the samurai resist', '1876: the swords put down', 'The end of an era', 'The samurai spirit as propaganda', 'The front line', "Officers' swords", 'Made in series, made by hand', 'Samurai families today', 'Practised around the world', 'Eternal glory', 'Chapter card II: Les ninjas']
_codes = [f'G{n}' for n in range(50, 72)] + ['C02']   # the chapter card closes the act
# starts one Himiko act 1 first step (1950, -300) ×1.1 after the previous act's last painting (60522, 8030)
PLAN = {c: v + (n,) for (c, v), n in zip(spread(_codes, (62667, 7700)).items(), _notes)}
