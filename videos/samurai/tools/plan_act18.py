TITLE = 'Samouraïs, act 18 (planned): G219–C04, Himiko act 1 copied'
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from himiko_spread import spread
_notes = ['Miyamoto village', 'A violent child', 'Arima Kihei', 'The wooden staff', 'Sekigahara', 'The journey', 'Challenging the schools', 'A famous name', 'Refusing the lords', 'Ganryu-jima, 1612', 'The oar', 'Never defeated', 'The cave', 'The Book of Five Rings', 'Two swords', 'The greatest swordsman', 'Chapter card IV: Les ronin']
_codes = ['G219', 'G220', 'G221', 'G222', 'G223', 'G224', 'G225', 'G226', 'G227', 'G228', 'G229', 'G230', 'G231', 'G232', 'G233', 'G234', 'C04']
# starts one Himiko act 1 first step (1950, -300) ×1.1 after the previous act's last painting
PLAN = {c: v + (n,) for (c, v), n in zip(spread(_codes, (281072, 31185)).items(), _notes)}
