TITLE = 'Samouraïs, act 3 (planned): G22–G35, Himiko act 1 copied'
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from himiko_spread import spread
_notes = ['Kyoto burns', 'The lords go back to war', 'Sengoku: the warring states', 'The most turbulent civil war', 'The samurai at their height', 'Fighting to be noticed', 'Musashi at Sekigahara (legend)', 'Archers on horseback', 'The spear, then the sword', 'Two swords at the belt', 'The katana, soul of the samurai', 'The long sword stays at the door', 'In narrow places', 'A symbol of rank']
_codes = [f'G{n}' for n in range(22, 36)]
# starts one Himiko act 1 first step (1950, -300) ×1.1 after the previous act's last painting (24596, 3080)
PLAN = {c: v + (n,) for (c, v), n in zip(spread(_codes, (26741, 2750)).items(), _notes)}
