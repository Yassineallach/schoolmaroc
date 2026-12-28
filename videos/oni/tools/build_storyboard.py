"""storyboard_data.py + the voice's word timing -> STORYBOARD.md and tools/shots.json (for the page)."""
import json, os, re, sys, unicodedata, wave
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from storyboard_data import ACTS, CAST, SHOTS
P = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
W = json.load(open(P + '/timing/words.json'))
dur = {n: (lambda w: w.getnframes() / w.getframerate())(wave.open(f'{P}/audio/{n}.wav')) for n in range(1, 42)}
off, t = {}, 0.0
for n in range(1, 42): off[n] = t; t += dur[n]
total = t
nz = lambda s: re.sub(r'[^a-z]', '', ''.join(c for c in unicodedata.normalize('NFD', s.lower()) if unicodedata.category(c) != 'Mn'))
TXT = {n: open(f'{P}/audio/{n}.txt', encoding='utf-8').read().strip().replace('’', "'") for n in range(1, 42)}
def locate(clip, words):
    """Character position in the script and time in the voice of the words a painting starts on."""
    if not words: return 0, 0.0
    assert TXT[clip].count(words) == 1, (clip, words)
    pos, seen, want = TXT[clip].index(words), 0, nz(TXT[clip][:TXT[clip].index(words)])
    for w in W[str(clip)]:
        if seen >= len(want) and nz(w['w']): return pos, w['s']
        seen += len(nz(w['w']))
rows = []
for i, (_, clip, words, title, paint, said, mark) in enumerate(SHOTS):
    pos, at = locate(clip, words)
    rows.append(dict(code=f'G{i+1:02d}', clip=clip, on=words, pos=pos, title=title, paint=paint, said=said, mark=mark, start=off[clip] + at))
for i, r in enumerate(rows):
    nx = rows[i+1] if i + 1 < len(rows) else dict(clip=42, pos=0, start=total)
    r['dur'] = nx['start'] - r['start']
    r['voice'] = ' '.join(TXT[n][r['pos'] if n == r['clip'] else 0: nx['pos'] if n == nx['clip'] else None].strip() for n in range(r['clip'], min(nx['clip'], 41) + 1)).strip()
assert [r['clip'] for r in rows] == sorted(r['clip'] for r in rows) and {r['clip'] for r in rows} == set(range(1, 42))
json.dump(dict(rows=rows, acts=ACTS, cast=CAST, total=total), open(P + '/tools/shots.json', 'w'), ensure_ascii=False, indent=1)
print(f'{len(rows)} paintings, {total:.1f}s, mean {total/len(rows):.1f}s'); 
for r in rows:
    if r['dur'] < 2.8 or r['dur'] > 8.2: print(r['code'], round(r['dur'], 1), r['voice'][:60])
o = ['# Oni — storyboard (approved December 2026)', '', f'**Narration:** 41 clips ({int(total//60)} min {total%60:.0f} s), all complete. **Paintings:** {len(rows)}. Style: *Samouraïs* (skill section 23), plus one red, only for the red oni (G03, G04) and Shuten-dôji’s mask and face; 鬼 written once in G20 on « caractère ».', '']
o += ['## Recurring people, places and objects'] + [f'- **{a}:** {b}' for a, b in CAST] + ['']
for n, name, a, b, line in ACTS:
    rs = [r for r in rows if a <= r['clip'] <= b]
    o += [f'## Act {n} — {name} (clips {a}–{b}, {sum(r["dur"] for r in rs):.0f} s): {len(rs)} paintings', line, '', '| Code | Clip | Voice | Painting | Words |', '|---|---|---|---|---|']
    o += [f"| {r['code']} | {r['clip']} ({r['dur']:.1f} s) | {r['voice']} | **{r['title']}.** {r['paint']} | {('*'+r['said']+'*') if r['said'] else '—'} |" for r in rs] + ['']
open(P + '/STORYBOARD.md', 'w').write('\n'.join(o))
