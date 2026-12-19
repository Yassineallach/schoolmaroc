TITLE = 'Samouraïs, act 12 (planned): G141–C03, Himiko act 1 copied'
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from himiko_spread import spread
_notes = ['Until the Meiji restoration', 'Spies in America?', 'No more weapons', 'Hard times', 'Fled, under new names', 'The magic ninja image', 'Flying, walking on water', 'Manchuria, 1931', 'The old names kept', 'Still among us?', 'Chapter card III: Les grands samouraïs']
_codes = ['G141', 'G142', 'G143', 'G144', 'G145', 'G146', 'G147', 'G148', 'G149', 'G150', 'C03']
# starts one Himiko act 1 first step (1950, -300) ×1.1 after the previous painting, G140 (178816, 20680)
PLAN = {c: v + (n,) for (c, v), n in zip(spread(_codes, (180961, 20350)).items(), _notes)}
