TITLE = 'Samouraïs, act 26 (planned): G354–C07, Himiko act 1 copied'
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from himiko_spread import spread
_notes = ['Everyone wants guns', 'Kunitomo and Sakai', 'Two hundred and fifty years of peace', 'Guns under the dust', 'The hunt', 'The closed country', '1868', 'Two centuries behind', 'The end of the samurai', 'The imperial army', 'The legend on the screen', 'What history shows', 'A weapon that changed the world', 'Chapter card VII: Le Tigre et le Dragon']
_codes = ['G354', 'G355', 'G356', 'G357', 'G358', 'G359', 'G360', 'G361', 'G362', 'G363', 'G364', 'G365', 'G366', 'C07']
# starts one Himiko act 1 first step (1950, -300) ×1.1 after the previous act's last painting
PLAN = {c: v + (n,) for (c, v), n in zip(spread(_codes, (454927, 47091)).items(), _notes)}
