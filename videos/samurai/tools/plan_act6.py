TITLE = 'Samouraïs, act 6 (planned): G72–G81, Himiko act 1 copied'
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from himiko_spread import spread
_notes = ['Wars on the battlefield', 'A world of shadows', 'The shadow warriors', 'An obscure origin', 'Shinobi: the one who hides', 'Only spies, at first', 'Passing as ordinary people', 'Merchants, smiths, craftsmen, monks', 'Black and masked, in broad daylight', 'A whole life undiscovered']
_codes = ['G72', 'G73', 'G74', 'G75', 'G76', 'G77', 'G78', 'G79', 'G80', 'G81']
# starts one Himiko act 1 first step (1950, -300) ×1.1 after the previous painting, C02 (88638, 12265)
PLAN = {c: v + (n,) for (c, v), n in zip(spread(_codes, (90783, 11935)).items(), _notes)}
