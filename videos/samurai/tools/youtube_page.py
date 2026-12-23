"""Writes YOUTUBE.md from the real act lengths (film_score.act_len): python tools/youtube_page.py"""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
import film_score as F
CH = {0: 'Introduction', 1: 'Les samouraïs : ceux qui servent', 2: 'Le premier shogun', 3: 'Les États en guerre', 4: 'L’armure, le sabre et le bushidô',
      5: 'La fin des samouraïs', 6: 'Les ninjas : ceux qui se cachent', 8: 'Les armes de l’ombre', 10: 'Kunoichi, Iga et Kôga', 11: 'Hattori Hanzô',
      13: 'Les grands samouraïs : Yoshitsune', 14: 'Kusunoki Masashige et Tomoe Gozen', 15: 'Date Masamune, le Dragon borgne', 16: 'Honda Tadakatsu et Sanada Yukimura',
      17: 'Oda Nobunaga', 18: 'Miyamoto Musashi', 19: 'Les rônin : les hommes-vagues', 20: 'Les 47 rônin', 21: 'Les sôhei, moines-guerriers', 23: 'L’incendie du mont Hiei',
      24: 'Les armes à feu : le tanegashima', 25: 'La bataille de Nagashino', 27: 'Takeda contre Uesugi : le Tigre et le Dragon', 28: 'Le duel de Kawanakajima', 29: 'La fin des deux rivaux', 30: 'Merci'}
t, rows = 0.0, []
for n in range(31):
    if n in CH:
        s = 0 if n == 0 else int(t + 1); rows.append(f'{s // 60}:{s % 60:02d} {CH[n]}')
    t += F.act_len(n)
TITLE = 'Samouraïs et ninjas : la grande histoire des guerriers du Japon'
DESC = f'''Avant d’être des légendes, les samouraïs étaient des serviteurs. Comment sont-ils devenus les maîtres du Japon, et pourquoi ont-ils disparu ? Des premiers guerriers au service des seigneurs jusqu’à l’ère Meiji, ce film raconte aussi ceux qui ont vécu dans leur ombre ou à leurs côtés : les ninjas d’Iga et de Kôga, les 47 rônin, les moines-guerriers du mont Hiei, les arquebusiers de Nagashino, et la rivalité la plus célèbre du Japon, celle de Takeda Shingen et d’Uesugi Kenshin.

Chapitres
{chr(10).join(rows)}

Sources
- Pierre-François Souyri, Les Guerriers dans la rizière : la grande épopée des samouraïs, Flammarion, 2017.
- Karl F. Friday, Samurai, Warfare and the State in Early Medieval Japan, Routledge, 2004.
- Eiko Ikegami, The Taming of the Samurai, Harvard University Press, 1995.
- Stephen Turnbull, The Samurai Sourcebook, 1998 ; Ninja: Unmasking the Myth, 2017.
- Mikael S. Adolphson, The Teeth and Claws of the Buddha: Monastic Warriors and Sôhei in Japanese History, University of Hawai‘i Press, 2007.
- Olof G. Lidin, Tanegashima: The Arrival of Europe in Japan, NIAS Press, 2002.
- Ôta Gyûichi, The Chronicle of Lord Nobunaga, trad. J. S. A. Elisonas et J. P. Lamers, Brill, 2011.

Certains récits célèbres (le duel de Kawanakajima, l’enfance de Hattori Hanzô, la jeunesse de Yoshitsune) viennent de chroniques plus tardives : la tradition s’y mêle à l’histoire.

Illustrations : images originales réalisées pour cette vidéo avec l’aide de l’IA (des illustrations, pas des documents d’époque). Musique : composition originale.

#samouraï #ninja #histoire'''
TAGS = 'samouraï, samouraïs, ninja, ninjas, shinobi, histoire du Japon, Japon féodal, bushido, katana, shogun, Sengoku, rônin, 47 rônin, sôhei, Oda Nobunaga, Miyamoto Musashi, Hattori Hanzo, Takeda Shingen, Uesugi Kenshin, Tomoe Gozen, Yoshitsune, Date Masamune, Nagashino, tanegashima, Kawanakajima, documentaire, histoire'
if __name__ == '__main__':
    assert len(DESC) < 5000 and len(TAGS) < 500 and len(TITLE) <= 100
    s = int(t)
    notes = open('STORYBOARD.md').read()
    open('YOUTUBE.md', 'w').write(f'''# Samouraïs — YouTube

## Titre
{TITLE}

Autres titres possibles :
- Qui étaient vraiment les samouraïs ?
- Samouraïs, ninjas, rônin : les guerriers du Japon

## Description

{DESC}

## Tags
{TAGS}

## Écran de fin
Les 10 dernières secondes, de {(s - 10) // 60}:{(s - 10) % 60:02d} à la fin ({s // 60}:{s % 60:02d}) : élément « S’abonner » sur le cercle du logo.

## Note historique
Les affirmations douteuses de la narration, gardées hors de l’écran, sont listées dans STORYBOARD.md (sections « Claims »).
''')
    print(len(DESC), len(TAGS), s); print('\n'.join(rows))
