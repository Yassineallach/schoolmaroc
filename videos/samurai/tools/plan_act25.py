TITLE = 'Samouraïs, act 25 (planned): G338–G353, Himiko act 1 copied'
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from himiko_spread import spread
_notes = ['A gun for all weathers', 'A rain of bullets', 'Every morning, the gun', 'No refusal', 'One more tool', 'The greatest honour', 'Sword or gun', 'The great barrel', 'The hand cannon', 'All together', "Nobunaga's passion", 'Nagashino', 'Takeda Katsuyori', 'The Takeda cavalry', 'Three thousand guns', 'The defeat of the Takeda']
_codes = ['G338', 'G339', 'G340', 'G341', 'G342', 'G343', 'G344', 'G345', 'G346', 'G347', 'G348', 'G349', 'G350', 'G351', 'G352', 'G353']
# starts one Himiko act 1 first step (1950, -300) ×1.1 after the previous act's last painting
PLAN = {c: v + (n,) for (c, v), n in zip(spread(_codes, (435347, 44748)).items(), _notes)}
