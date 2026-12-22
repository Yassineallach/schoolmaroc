TITLE = 'Samouraïs, act 21 (planned): G269–G289, Himiko act 1 copied'
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from himiko_spread import spread
_notes = ['A land at war', 'Life changed by war', 'The warrior class', 'Just below the throne', 'The rivals', 'The people suffer', 'Bandits at the temple', 'Learning to fight', 'A violent past', 'From sword to prayer', 'The sohei', 'Feared', 'Divided', 'A regional chief', 'A temple army', 'The three great temples', 'Temple fortress', 'The yamabushi', 'Hermits', 'The fire ritual', 'The exorcism']
_codes = ['G269', 'G270', 'G271', 'G272', 'G273', 'G274', 'G275', 'G276', 'G277', 'G278', 'G279', 'G280', 'G281', 'G282', 'G283', 'G284', 'G285', 'G286', 'G287', 'G288', 'G289']
# starts one Himiko act 1 first step (1950, -300) ×1.1 after the previous act's last painting
PLAN = {c: v + (n,) for (c, v), n in zip(spread(_codes, (346544, 36003)).items(), _notes)}
