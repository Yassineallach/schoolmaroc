"""Uploads a finished film to the user's channel, always PRIVATE, with the user's own Google app (SKILL.md, section 24).

  python SK/scripts/youtube_upload.py channel                                    who the token belongs to: check it first
  python SK/scripts/youtube_upload.py upload FILM.mp4 YOUTUBE.md CHANNEL_ID      title, description, tags from the page; prints the id
  python SK/scripts/youtube_upload.py open YOUTUBE.md CHANNEL_ID --to URL_FILE [--at 2026-12-30T19:00:00Z]
        opens the upload while the token lives, before the render is done; then resumable_upload.py FILM URL_FILE, even after the hour
  python SK/scripts/youtube_upload.py finish VIDEO_ID [--thumb T.jpg] [--at 2026-12-26T15:00:00Z]
  python SK/scripts/youtube_upload.py status VIDEO_ID
  python SK/scripts/youtube_upload.py body YOUTUBE.md [FILM.mp4] [--at DATE]     no token: the request to open an upload through Composio (section 30)
  python SK/scripts/youtube_upload.py upload TEST.mp4 --test "Test (à supprimer)" CHANNEL_ID      a short first test

The access token is never in the code or the chat: the user pastes it in the secure form (request_credential for
youtube.googleapis.com) and the proxy adds it to these requests. It lasts an hour; an opened upload keeps its own address.
YOUTUBE.md needs the headings « ## Titre » (or Title), « ## Description », « ## Tags »."""
import json, os, re, subprocess, sys, tempfile, urllib.error, urllib.request

B = 'https://youtube.googleapis.com/'
HERE = os.path.dirname(os.path.abspath(__file__))


def call(method, path, body=None, headers=None, raw=False):
    r = urllib.request.Request(B + path, body, headers or {'Content-Type': 'application/json'}, method=method)
    try: a = urllib.request.urlopen(r, timeout=60)
    except urllib.error.HTTPError as e: sys.exit(f'{e.code} {e.read()[:700].decode(errors="replace")}')
    return a if raw else json.load(a)


def channel():
    i = call('GET', 'youtube/v3/channels?part=snippet&mine=true').get('items') or sys.exit('no channel on this token')
    return i[0]['id'], i[0]['snippet']['title']


def page(path):
    s = open(path, encoding='utf-8').read()
    def part(names):
        m = re.search(rf'^## (?:{names})\s*\n(.*?)(?=^## |\Z)', s, re.S | re.M)
        return m[1].strip() if m else sys.exit(f'{path}: no « ## {names} »')
    sn = {'title': part('Titre|Title'), 'description': part('Description'), 'tags': [t.strip() for t in part('Tags').split(',') if t.strip()]}
    assert len(sn['title']) <= 100 and len(sn['description']) <= 5000 and len(','.join(sn['tags'])) < 500, 'too long for YouTube'
    return sn


def upload(film, sn, want):
    cid, name = channel()
    if cid != want: sys.exit(f'STOP: the token is for {name} ({cid}), not {want}. Ask the user.')
    lang = os.environ.get('VOX_LANG', 'fr')
    body = {'snippet': dict(sn, categoryId='27', defaultLanguage=lang, defaultAudioLanguage=lang),
            'status': {'privacyStatus': 'private', 'selfDeclaredMadeForKids': False}}
    a = call('POST', 'upload/youtube/v3/videos?uploadType=resumable&part=snippet,status', json.dumps(body).encode(),
             {'Content-Type': 'application/json', 'X-Upload-Content-Type': 'video/mp4', 'X-Upload-Content-Length': str(os.path.getsize(film))}, raw=True)
    fd, u = tempfile.mkstemp(prefix='yt_url_'); os.write(fd, a.headers['location'].encode()); os.close(fd)      # a secret: outside the project, mode 600
    print(name, '- upload opened. If it stops: python resumable_upload.py', film, u, flush=True)
    if subprocess.run([sys.executable, os.path.join(HERE, 'resumable_upload.py'), film, u]).returncode == 0: os.remove(u)


def open_only(sn, want, to, at=None):
    cid, name = channel()
    if cid != want: sys.exit(f'STOP: the token is for {name} ({cid}), not {want}. Ask the user.')
    if os.path.exists(to): sys.exit(f'{to} exists: an upload is already open')
    lang = os.environ.get('VOX_LANG', 'fr')
    st = {'privacyStatus': 'private', 'selfDeclaredMadeForKids': False, 'license': 'youtube', 'embeddable': True, 'publicStatsViewable': True}
    if at: st['publishAt'] = at
    a = call('POST', 'upload/youtube/v3/videos?uploadType=resumable&part=snippet,status',
             json.dumps({'snippet': dict(sn, categoryId='27', defaultLanguage=lang, defaultAudioLanguage=lang), 'status': st}).encode(),
             {'Content-Type': 'application/json', 'X-Upload-Content-Type': 'video/mp4'}, raw=True)
    os.close(os.open(to, os.O_CREAT | os.O_EXCL | os.O_WRONLY, 0o600)); open(to, 'w').write(a.headers['location'])      # a secret
    print(name, '- upload opened, scheduled', at)


def body_only(sn, film=None, at=None):
    lang = os.environ.get('VOX_LANG', 'fr'); st = {'privacyStatus': 'private', 'selfDeclaredMadeForKids': False, 'license': 'youtube', 'embeddable': True, 'publicStatsViewable': True}
    if at: st['publishAt'] = at
    if film: print('X-Upload-Content-Length:', os.path.getsize(film))
    print(json.dumps({'snippet': dict(sn, categoryId='27', defaultLanguage=lang, defaultAudioLanguage=lang), 'status': st}, ensure_ascii=False))


def finish(v, thumb=None, at=None):
    if at:
        st = {'privacyStatus': 'private', 'publishAt': at, 'selfDeclaredMadeForKids': False, 'license': 'youtube', 'embeddable': True, 'publicStatsViewable': True}
        print('scheduled', call('PUT', 'youtube/v3/videos?part=status', json.dumps({'id': v, 'status': st}).encode())['status'].get('publishAt'))
    if thumb:
        call('POST', f'upload/youtube/v3/thumbnails/set?uploadType=media&videoId={v}', open(thumb, 'rb').read(),
             {'Content-Type': 'image/png' if thumb.endswith('png') else 'image/jpeg'}); print('thumbnail set')


def status(v):
    i = call('GET', f'youtube/v3/videos?part=snippet,status,processingDetails,contentDetails&id={v}')['items'][0]
    print(i['snippet']['channelTitle'], '|', i['snippet']['title']); print(i['status']); print(i['processingDetails'].get('processingStatus'), i['contentDetails']['duration'], i['contentDetails']['definition'])


if __name__ == '__main__':
    a = sys.argv[1:] or ['help']
    opt = lambda k: a[a.index(k) + 1] if k in a else None
    if a[0] == 'channel': print(*channel())
    elif a[0] == 'upload': upload(a[1], {'title': opt('--test')} if '--test' in a else page(a[2]), a[-1])
    elif a[0] == 'open': open_only(page(a[1]), a[2], opt('--to'), opt('--at'))
    elif a[0] == 'finish': finish(a[1], opt('--thumb'), opt('--at')); status(a[1])
    elif a[0] == 'status': status(a[1])
    elif a[0] == 'body': body_only(page(a[1]), a[2] if len(a) > 2 and not a[2].startswith('--') else None, opt('--at'))
    else: print(__doc__)
