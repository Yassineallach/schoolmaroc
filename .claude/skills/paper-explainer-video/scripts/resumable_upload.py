"""Sends a big file to a Google resumable-upload session, in pieces, and carries on where it stopped.
python SK/scripts/resumable_upload.py FILE URL_FILE [MAX_CHUNKS]     URL_FILE holds the session address (a secret: never commit it).
Safe to run again after an interruption: it first asks Google how much it already has."""
import http.client, json, os, re, sys, time, urllib.error, urllib.request

CHUNK = 32 * 1024 * 1024                # a multiple of 256 KB, as Google asks


class Keep308(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *a): return None


OPEN = urllib.request.build_opener(Keep308)


def put(url, data, rng):
    r = urllib.request.Request(url, data=data, method='PUT', headers={'Content-Range': rng, 'Content-Type': 'video/mp4'})
    try:
        with OPEN.open(r, timeout=300) as a: return a.status, dict(a.headers), a.read()
    except urllib.error.HTTPError as e: return e.code, dict(e.headers), e.read()


def held(h):
    m = re.search(r'bytes=0-(\d+)', {k.lower(): v for k, v in h.items()}.get('range', ''))
    return int(m[1]) + 1 if m else 0


def main(path, urlfile, limit=0):
    url, size, sent, bad, t0 = open(urlfile).read().strip(), os.path.getsize(path), 0, 0, time.time()
    code, h, body = put(url, b'', f'bytes */{size}')
    pos = start = held(h)
    print('already there', pos, 'of', size, 'status', code, flush=True)
    with open(path, 'rb') as f:
        while code not in (200, 201):
            if limit and sent >= limit: return
            if code != 308 and code < 500 and code != 429: sys.exit(f'refused {code}: {body[:500]}')
            f.seek(pos); d = f.read(CHUNK)
            try:
                code, h, body = put(url, d, f'bytes {pos}-{pos + len(d) - 1}/{size}')
                if code >= 500 or code == 429: raise OSError(f'status {code}')
                if code == 308: pos = held(h)
                bad, sent = 0, sent + 1
                print(f'{pos / 1e6:.0f}/{size / 1e6:.0f} MB  {(pos - start) / 1e6 / (time.time() - t0):.1f} MB/s', flush=True)
            except (OSError, http.client.HTTPException) as e:
                bad += 1; print('retry', bad, e, flush=True)
                if bad > 8: sys.exit('gave up')
                time.sleep(min(60, 2 ** bad))
                try: code, h, body = put(url, b'', f'bytes */{size}'); pos = held(h) if code == 308 else pos
                except (OSError, http.client.HTTPException): code = 503
    print('DONE', json.dumps({k: v for k, v in json.loads(body or b'{}').items() if k in ('id', 'name', 'status')}))


if __name__ == '__main__': main(sys.argv[1], sys.argv[2], int(sys.argv[3]) if len(sys.argv) > 3 else 0)
