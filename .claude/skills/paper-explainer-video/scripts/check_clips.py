"""Narration check, every act (the user: « check if there is any clip that the narration is not complete … Always do that »): does the heard narration reach the end of the script, is the audio cut at the end, which script words were heard differently. Usage: check_clips.py FIRST LAST"""
import json, os, sys, re, unicodedata, wave, difflib
import numpy as np
D = os.path.join(os.path.abspath(os.environ.get('VOX_PROJECT', os.getcwd())), '')
W = json.load(open(D + 'timing/words.json'))
def norm(s):
    s = unicodedata.normalize('NFD', s.lower()); s = ''.join(c for c in s if unicodedata.category(c) != 'Mn')
    return re.findall(r"[a-z0-9]+", s.replace('’', "'"))
def tail_rms(path, ms):
    w = wave.open(path); n = w.getnframes(); sr = w.getframerate(); ch = w.getnchannels(); sw = w.getsampwidth()
    a = np.frombuffer(w.readframes(n), dtype={2: '<i2', 4: '<i4'}[sw]).astype(float)
    a = a.reshape(-1, ch).mean(1) / (2 ** (8 * sw - 1))
    k = int(sr * ms / 1000)
    return float(np.sqrt((a[-k:] ** 2).mean())), float(np.sqrt((a ** 2).mean())), n / sr
def gaps(a, b):
    """Script words the voice did not say (or said differently), with what was heard instead."""
    txt = norm(open(D + f'audio/{a}.txt').read()); heard = norm(' '.join(x['w'] for x in W[str(a)]))
    out = []
    for op, i1, i2, j1, j2 in difflib.SequenceMatcher(None, txt, heard, autojunk=False).get_opcodes():
        if op != 'equal':
            out.append((' '.join(txt[i1:i2]) or '—', ' '.join(heard[j1:j2]) or '—'))
    return out


if __name__ == '__main__':
    for n in range(int(sys.argv[1]), int(sys.argv[2]) + 1):
        k = str(n)
        if k not in W: print(n, 'NOT ALIGNED'); continue
        txt = norm(open(D + f'audio/{n}.txt').read()); heard = norm(' '.join(x['w'] for x in W[k]))
        sm = difflib.SequenceMatcher(None, txt, heard, autojunk=False)
        blocks = [b for b in sm.get_matching_blocks() if b.size]
        last_txt = max((b.a + b.size for b in blocks), default=0)      # how far into the script the voice got
        missing = txt[last_txt:]
        end_rms, rms, dur = tail_rms(D + f'audio/{n}.wav', 60)
        last_end = W[k][-1]['e'] if W[k] else 0
        flags = []
        if len(missing) >= 1: flags.append('script end not heard: ' + ' '.join(missing))
        if end_rms > 0.25 * rms: flags.append(f'audio cut (end level {end_rms/rms:.0%} of average)')
        if dur - last_end < 0.12: flags.append(f'last word ends {dur-last_end:.2f}s before file end')
        if flags: print(n, '|', '; '.join(flags))
    for n in range(int(sys.argv[1]), int(sys.argv[2]) + 1):
        if str(n) in W:
            g = gaps(n, n)
            if g: print(n, 'heard differently:', g)
