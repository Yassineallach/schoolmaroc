"""Every name of the narration, one after the other, to hear in one minute how the voice says it (SKILL.md, section 26).
Viewers of Les Aïnous stopped watching or lost trust over « Jômon », « Honshû » and « Jésus-Christ » said wrong.

    python3 names_reel.py [FIRST LAST]        -> out/names_reel.mp3 and the table that goes with it

Names are found by themselves (a capital inside a sentence). pronounce.json in the project adds words without a capital and
says how each one should sound:  {"Ènnma": {"screen": "Enma", "say": "èn-ma"}, "saké": {"say": "sa-ké"}}
Only copies of the clips are cut: the user's recordings are never touched."""
import json, os, re, subprocess, sys, unicodedata, wave
import numpy as np
D = os.path.abspath(os.environ.get('VOX_PROJECT', os.getcwd()))
ALWAYS = {'Jésus-Christ': 'jé-zu-kri (the st is silent)'}
SR = 44100


def clean(w):
    return re.sub(r"^(?:[dlnscjmt]|qu)['’]", '', w.strip(" .,;:!?«»\"()…'’"), flags=re.I)


def flat(s):
    return re.sub(r"[^a-z0-9]", '', ''.join(c for c in unicodedata.normalize('NFD', s.lower()) if unicodedata.category(c) != 'Mn'))


def names(words, glossary):
    """[(first, last, text)]: the words of the glossary first (a name may be cut into several pieces: Chou / -tèn /
    Dôdji), then every other capital inside a sentence."""
    out, used = [], set()
    parts = [flat(clean(x['w'])) for x in words]
    for g in sorted(glossary, key=len, reverse=True):
        want = flat(g)
        for i in range(len(parts)):
            acc = ''
            for j in range(i, len(parts)):
                if j in used or not want.startswith(acc + parts[j]):
                    break
                acc += parts[j]
                if acc == want and parts[i]:
                    out.append((i, j, g)); used |= set(range(i, j + 1)); break
    start = True
    for i, x in enumerate(words):
        w = clean(x['w'])
        if w and w[0].isupper() and not start and i not in used:
            if out and out[-1][1] == i - 1 and out[-1][2] not in glossary and not re.search(r'[,;]', words[i - 1]['w']):
                out[-1] = (out[-1][0], i, out[-1][2] + ' ' + w)
            else:
                out.append((i, i, w))
        if w or re.search(r'[.!?:«]', x['w']):
            start = bool(re.search(r'[.!?:«]\W*$', x['w']))
    return sorted(out)


def load(p):
    raw = subprocess.run(['ffmpeg', '-loglevel', 'error', '-i', p, '-ac', '1', '-ar', str(SR), '-f', 's16le', '-'], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.int16)


if __name__ == '__main__':
    W = json.load(open(f'{D}/timing/words.json'))
    p = f'{D}/pronounce.json'
    G = json.load(open(p, encoding='utf-8')) if os.path.exists(p) else {}
    a, b = (int(sys.argv[1]), int(sys.argv[2])) if len(sys.argv) > 2 else (1, max(map(int, W)))
    reel, t, seen = [], 0.0, {}
    for n in range(a, b + 1):
        ws = W.get(str(n), [])
        found = names(ws, [*G, *ALWAYS])
        x = load(f'{D}/audio/{n}.wav') if found else None
        for i, j, w in found:
            seen[w] = seen.get(w, 0) + 1
            if seen[w] > 3:                                  # three times is enough to judge a voice
                continue
            s, e = max(0, ws[i]['s'] - 0.35), ws[j]['e'] + 0.30
            y = x[int(s * SR):int(e * SR)].astype(np.float32)
            k = min(len(y) // 2, int(0.02 * SR)); y[:k] *= np.linspace(0, 1, k); y[-k:] *= np.linspace(1, 0, k)
            g = G.get(w, {})
            print(f"{int(t) // 60}:{int(t) % 60:02d} | clip {n} | {w} | screen: {g.get('screen', w)} | should sound like: {g.get('say') or ALWAYS.get(w) or 'TO FILL IN pronounce.json'}")
            reel += [y, np.zeros(int(0.7 * SR), np.float32)]; t += len(y) / SR + 0.7
    if not reel:
        raise SystemExit('no names found')
    os.makedirs(f'{D}/out', exist_ok=True)
    tmp = f'{D}/out/names_reel.wav'
    with wave.open(tmp, 'wb') as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR); f.writeframes(np.concatenate(reel).astype(np.int16).tobytes())
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', tmp, '-b:a', '160k', f'{D}/out/names_reel.mp3'], check=True); os.remove(tmp)
    print(f'{t:.0f} s -> out/names_reel.mp3')
