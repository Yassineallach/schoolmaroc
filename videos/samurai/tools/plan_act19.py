TITLE = 'Samouraïs, act 19 (planned): G235–G251, Himiko act 1 copied'
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from himiko_spread import spread
_notes = ['A life of service', 'Making the difference', 'Peace', 'Back to the fields', 'Dismissed', 'Dignity', 'Trade', 'Teaching the sword', 'The fork in the road', 'The bodyguard', 'Men of the waves', 'Two swords, no respect', 'Despised', 'Mud', 'No honest work', 'The pawnshop', 'Not a choice']
_codes = ['G235', 'G236', 'G237', 'G238', 'G239', 'G240', 'G241', 'G242', 'G243', 'G244', 'G245', 'G246', 'G247', 'G248', 'G249', 'G250', 'G251']
# starts one Himiko act 1 first step (1950, -300) ×1.1 after the previous act's last painting
PLAN = {c: v + (n,) for (c, v), n in zip(spread(_codes, (302335, 32703)).items(), _notes)}
