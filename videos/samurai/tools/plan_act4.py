TITLE = 'Samouraïs, act 4 (planned): G36–G49, Himiko act 1 copied'
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from himiko_spread import spread
_notes = ['Armour, plate by plate', 'Light and free', 'The helmets', 'To terrify the enemy', 'Hunger, sickness and fire', 'The lord fears his own warriors', 'The code written down', 'Buddhism and Shinto', 'Courage and compassion', 'Brush and ink', 'The name remains', 'The cherry blossom', 'To serve, and to fall at the peak', 'Betrayal']
_codes = [f'G{n}' for n in range(36, 50)]
# starts one Himiko act 1 first step (1950, -300) ×1.1 after the previous act's last painting (42559, 5555)
PLAN = {c: v + (n,) for (c, v), n in zip(spread(_codes, (44704, 5225)).items(), _notes)}
