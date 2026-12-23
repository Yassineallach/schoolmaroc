TITLE = 'Samouraïs, act 27 (planned): G367–G390, Himiko act 1 copied'
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from himiko_spread import spread
_notes = ['The sound of sabres', 'Names for history', 'Takeda Shingen', 'The province of Kai', 'Raised to rule', 'The young strategist', 'The first campaign', 'Against his father', 'Beyond the mountains', 'Lord of the clan', 'At the head of the charge', 'Music and poetry', 'The white mane', 'Forty-nine years old', 'Nobunaga’s campaign', 'Uesugi Kenshin', 'The riderless horse', 'The temple', 'The return', 'The elder brother steps down', 'Trade in Echigo', 'New buildings', 'The god of war', 'The Dragon of Echigo']
_codes = ['G367', 'G368', 'G369', 'G370', 'G371', 'G372', 'G373', 'G374', 'G375', 'G376', 'G377', 'G378', 'G379', 'G380', 'G381', 'G382', 'G383', 'G384', 'G385', 'G386', 'G387', 'G388', 'G389', 'G390']
# starts one Himiko act 1 first step (1950, -300) ×1.1 after the previous act's last painting
PLAN = {c: v + (n,) for (c, v), n in zip(spread(_codes, (472890, 49566)).items(), _notes)}
