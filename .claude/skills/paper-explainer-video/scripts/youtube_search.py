"""Searches YouTube with the user's own Google project: what already exists on a subject, in a language, with the real numbers.

  python SK/scripts/youtube_search.py "burakumin" "les intouchables du Japon" [--lang fr] [--max 15] [--save research/burakumin.json]
  python SK/scripts/youtube_search.py --used            how many searches were made today from this project folder

For each video: views, length, date, channel and its subscribers, the language YouTube declares, the link. Several questions on the same
subject go in one command: a video found twice is listed once. Answers are kept in out/youtube_search/ for 7 days, so asking again costs nothing.
One question = one search; a Google project has about 100 a day, and they come back at midnight Pacific time. Only public data is read.
The access is never in the code or the chat: request_credential for youtube.googleapis.com (an API key in the header X-Goog-Api-Key, or a
token), and the proxy adds it. --lang only tells YouTube what to prefer: read the titles, other languages come through."""
import datetime, hashlib, json, os, re, sys, time, urllib.error, urllib.parse, urllib.request

B = 'https://youtube.googleapis.com/youtube/v3/'
DIR = os.path.join(os.environ.get('VOX_PROJECT', os.getcwd()), 'out', 'youtube_search')
REGION = {'fr': 'FR', 'en': 'US', 'ja': 'JP', 'es': 'ES', 'de': 'DE', 'ar': 'MA'}


def today(): return (datetime.datetime.now(datetime.timezone.utc) - datetime.timedelta(hours=8)).date().isoformat()      # close to Google's day


def used(add=0):
    p = os.path.join(DIR, 'used.json'); d = json.load(open(p)) if os.path.exists(p) else {}
    if add: d[today()] = d.get(today(), 0) + add; os.makedirs(DIR, exist_ok=True); json.dump(d, open(p, 'w'))
    return d.get(today(), 0)


def get(path, **q):
    url = B + path + '?' + urllib.parse.urlencode(q); f = os.path.join(DIR, hashlib.sha1(url.encode()).hexdigest() + '.json')
    if os.path.exists(f) and time.time() - os.path.getmtime(f) < 7 * 86400: return json.load(open(f))
    try: d = json.load(urllib.request.urlopen(url, timeout=40))
    except urllib.error.HTTPError as e:
        t = e.read()[:900].decode(errors='replace')
        if 'quotaExceeded' in t or 'rateLimitExceeded' in t: sys.exit('STOP: no searches left today. They come back at midnight Pacific time. What was found so far is kept.')
        if e.code in (400, 401, 403): sys.exit(f'STOP: no valid access ({e.code}). Ask for it with request_credential, host youtube.googleapis.com. {" ".join(t.split())[:200]}')
        sys.exit(f'{e.code} {t}')
    os.makedirs(DIR, exist_ok=True); json.dump(d, open(f, 'w'))
    if path == 'search': used(1)
    return d


def seconds(s):
    m = re.fullmatch(r'P(?:(\d+)D)?T?(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?', s or ''); return sum(int(x or 0) * k for x, k in zip(m.groups(), (86400, 3600, 60, 1))) if m else 0


def search(questions, lang='fr', n=15):
    hit = {}
    for q in questions:
        for i in get('search', part='id', type='video', q=q, maxResults=n, relevanceLanguage=lang, regionCode=REGION.get(lang, 'FR')).get('items', []): hit.setdefault(i['id']['videoId'], []).append(q)
    ids, out = list(hit), []
    for k in range(0, len(ids), 50): out += get('videos', part='snippet,statistics,contentDetails', id=','.join(ids[k:k + 50])).get('items', [])
    ch = sorted({v['snippet']['channelId'] for v in out}); subs = {}
    for k in range(0, len(ch), 50): subs.update({c['id']: c['statistics'].get('subscriberCount') for c in get('channels', part='statistics', id=','.join(ch[k:k + 50])).get('items', [])})
    num = lambda x: int(x) if x is not None else None
    return sorted(({'title': v['snippet']['title'], 'channel': v['snippet']['channelTitle'], 'subscribers': num(subs.get(v['snippet']['channelId'])), 'views': num(v['statistics'].get('viewCount')), 'seconds': seconds(v['contentDetails'].get('duration')),
                    'date': v['snippet']['publishedAt'][:10], 'language': v['snippet'].get('defaultAudioLanguage') or v['snippet'].get('defaultLanguage') or '?', 'link': 'https://youtu.be/' + v['id'], 'found_by': hit[v['id']]} for v in out), key=lambda r: -(r['views'] or 0))


if __name__ == '__main__':
    a = sys.argv[1:]; opt = {}
    if a == ['--used']: print(used(), 'searches today'); sys.exit()
    for k in ('--lang', '--max', '--save'):
        if k in a: i = a.index(k); opt[k] = a[i + 1]; del a[i:i + 2]
    if not a or a[0].startswith('-'): print(__doc__); sys.exit()
    R = search(a, opt.get('--lang', 'fr'), min(50, int(opt.get('--max', 15)))); f = lambda x: f'{x:,}' if x is not None else 'hidden'
    print(f"{len(R)} videos · asked: {' | '.join(a)} · language asked: {opt.get('--lang', 'fr')} · searches used today: {used()}\n")
    for r in R: print(f"{f(r['views']):>12} views  {r['seconds'] // 60:>3}:{r['seconds'] % 60:02d}  {r['date']}  [{r['language']}]  {r['title']}\n{'':>12}        {r['channel']} ({f(r['subscribers'])} subscribers)  {r['link']}")
    if '--save' in opt: os.makedirs(os.path.dirname(opt['--save']) or '.', exist_ok=True); json.dump({'asked': a, 'language': opt.get('--lang', 'fr'), 'day': today(), 'videos': R}, open(opt['--save'], 'w'), ensure_ascii=False, indent=1)
