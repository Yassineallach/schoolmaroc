TITLE = 'Samouraïs, act 8 (planned): G92–G104, Himiko act 1 copied'
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from himiko_spread import spread
_notes = ['The kusarigama', 'An enormous reach', 'The chain, then the sickle', 'Tekkō-kagi', 'Shuriken and kunai', 'Thrown one after another', 'Not a straight blade', 'Mail under the kimono', 'The smoke bomb', 'Trained from childhood', 'Survival, cliffs and walls', 'The accents of every province', 'Powder and poisons']
_codes = ['G92', 'G93', 'G94', 'G95', 'G96', 'G97', 'G98', 'G99', 'G100', 'G101', 'G102', 'G103', 'G104']
# starts one Himiko act 1 first step (1950, -300) ×1.1 after the previous painting, G91 (113344, 15125)
PLAN = {c: v + (n,) for (c, v), n in zip(spread(_codes, (115489, 14795)).items(), _notes)}
