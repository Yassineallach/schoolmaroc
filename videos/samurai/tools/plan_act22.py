TITLE = 'Samouraïs, act 22 (planned): G290–G306, Himiko act 1 copied'
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from himiko_spread import spread
_notes = ['Loved by the poor', 'Hated masters', 'Rebels', 'Holy men', 'Dangerous enemies', 'Temple against temple', 'A lord comes to ask', 'Gold for the temple', 'Monk against monk', 'Easy to recognise', 'Armour and beads', 'The white cowl', 'Many weapons', 'The naginata', 'Carried by faith', 'To the death', 'Monks and knights']
_codes = ['G290', 'G291', 'G292', 'G293', 'G294', 'G295', 'G296', 'G297', 'G298', 'G299', 'G300', 'G301', 'G302', 'G303', 'G304', 'G305', 'G306']
# starts one Himiko act 1 first step (1950, -300) ×1.1 after the previous act's last painting
PLAN = {c: v + (n,) for (c, v), n in zip(spread(_codes, (373175, 38973)).items(), _notes)}
