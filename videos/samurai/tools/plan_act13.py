TITLE = 'Samouraïs, act 13 (planned): G151–G160, Himiko act 1 copied'
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from himiko_spread import spread
_notes = ['The warrior elite', 'Some stood out', 'Minamoto no Yoshitsune', 'Minamoto against Taira', 'The failed rebellion', 'Sent to Kurama-dera', 'Escaping the monks', 'The tengu teaches the sword', 'Dan-no-ura', 'Kamakura']
_codes = ['G151', 'G152', 'G153', 'G154', 'G155', 'G156', 'G157', 'G158', 'G159', 'G160']
# starts one Himiko act 1 first step (1950, -300) ×1.1 after the previous painting, C03 (191059, 22330)
PLAN = {c: v + (n,) for (c, v), n in zip(spread(_codes, (193204, 22000)).items(), _notes)}
