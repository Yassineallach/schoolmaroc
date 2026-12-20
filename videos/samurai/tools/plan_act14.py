TITLE = 'Samouraïs, act 14 (planned): G161–G174, Himiko act 1 copied'
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from himiko_spread import spread
_notes = ['Kusunoki Masashige', 'The civil war', 'Defending the emperor', 'Takauji marches on Kyoto, 1336', 'The advice refused', 'Seven hundred to Minatogawa', 'The last moment', 'The symbol of loyalty', 'Tomoe', 'Trained as a child', 'Beauty and danger', 'Where the fighting was worst', 'At her husband’s side?', 'Or a nun?']
_codes = ['G161', 'G162', 'G163', 'G164', 'G165', 'G166', 'G167', 'G168', 'G169', 'G170', 'G171', 'G172', 'G173', 'G174']
# starts one Himiko act 1 first step (1950, -300) ×1.1 after the previous painting, G160 (203412, 23760)
PLAN = {c: v + (n,) for (c, v), n in zip(spread(_codes, (205557, 23430)).items(), _notes)}
