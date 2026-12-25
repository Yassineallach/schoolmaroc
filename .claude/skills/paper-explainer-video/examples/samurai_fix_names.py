"""The narration script spells the Japanese names phonetically, for the voice. On screen they must be written
the usual French way: this rewrites the words of every write('…') (cues keep the script's spelling)."""
import glob, re
M = {'Hattori Hannzô': 'Hattori Hanzô', 'Yochitsoune': 'Yoshitsune', 'Kourama-déra': 'Kurama-dera', 'Kamakoura': 'Kamakura',
     'Kousounoki Masachigué': 'Kusunoki Masashige', 'Tomoé': 'Tomoe', 'Daté Masamoune': 'Date Masamune', 'Hasékoura Tsounénaga': 'Hasekura Tsunenaga',
     'Tokougawa Iéyassou': 'Tokugawa Ieyasu', 'Honda Tadakatsou': 'Honda Tadakatsu', 'Sanada Youkimoura': 'Sanada Yukimura', 'Ouéda': 'Ueda',
     'Sékigahara': 'Sekigahara', 'Oda Nobounaga': 'Oda Nobunaga', 'Akétchi Mitsouhidé': 'Akechi Mitsuhide', 'Honnô-dji': 'Honnô-ji', 'Arima Kihéï': 'Arima Kihei',
     'Miyamoto Moussachi': 'Miyamoto Musashi', 'Gann-ryou-djima': 'Ganryû-jima', 'Les rônine': 'Les rônin', 'Édo': 'Edo', 'Ènryakou-dji': 'Enryaku-ji',
     'Tôdaï-dji': 'Tôdai-ji', 'Mii-déra': 'Mii-dera', 'Toyotomi Hidéyochi': 'Toyotomi Hideyoshi', 'Nagachino': 'Nagashino', 'Takéda Katsouyori': 'Takeda Katsuyori',
     'Kounitomo': 'Kunitomo', 'Sakaï': 'Sakai', 'Takéda Chinnguèn': 'Takeda Shingen', 'Kaï': 'Kai', 'Ouésougui Kènchine': 'Uesugi Kenshin', 'Étchigo': 'Echigo',
     'Kawanakadjima': 'Kawanakajima', 'Tédori': 'Tedori', 'Méïdji': 'Meiji'}
for f in sorted(glob.glob('act*.py')):
    s = open(f).read()
    n = re.sub(r"write\('([^']+)'", lambda m: "write('" + M.get(m[1], m[1]) + "'", s)
    if n != s: open(f, 'w').write(n); print(f)
