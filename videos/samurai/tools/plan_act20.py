TITLE = 'Samouraïs, act 20 (planned): G252–C05, Himiko act 1 copied'
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from himiko_spread import spread
_notes = ['The challenge', 'Noticed by a lord', 'Tax collector', 'The ambush', 'Revenge on the lords', 'The forty-seven', 'The order', 'The attack in the castle', 'Leaving the castle', 'The oath', 'The plan', 'Over the wall', 'No chance', "At their lord's grave", 'Honour regained', 'Famous in all Japan', 'The example', 'Chapter card V: Les moines-guerriers']
_codes = ['G252', 'G253', 'G254', 'G255', 'G256', 'G257', 'G258', 'G259', 'G261', 'G260', 'G262', 'G263', 'G264', 'G265', 'G266', 'G267', 'G268', 'C05']
# starts one Himiko act 1 first step (1950, -300) ×1.1 after the previous act's last painting
PLAN = {c: v + (n,) for (c, v), n in zip(spread(_codes, (323598, 34221)).items(), _notes)}
