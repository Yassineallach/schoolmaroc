"""Random levels that mix every rule, most of them unsolvable. Only used to compare the two rule engines."""
import random,sys
random.seed(int(sys.argv[1])); N=int(sys.argv[2]); out=[]
for n in range(N):
    names=['A','B','C'][:random.choice([1,2,2,3])]
    L=['level soup-%s-%d'%(sys.argv[1],n)]; tail=[]
    outer=random.random()<.75
    rooms={}; cut={}
    sz={'O':7} if outer else {}
    for r in names: sz[r]=random.choice([3,4,5,5]) if outer or r!='A' else 7
    for r in names:
        if sz[r]!=4 and random.random()<.35:
            k=random.randrange(1,sz[r],2) if sz[r]>3 else 1
            cut[r]=random.choice([(sz[r],k),(k,sz[r])])
    items=[]
    for i,r in enumerate(names): items.append(r)
    twins=[]
    for t in 'TU':
        if random.random()<.4:
            twins.append((t,random.choice(names))); items.append(t); tail.append('twin %s %s'%twins[-1])
    if random.random()<.5:
        a=random.choice(names); items.append('I'); tail.append('inf I '+a)
        if random.random()<.5: items.append('J'); tail.append('inf J %s 2'%a)
    if len(names)<3 and twins and random.random()<.5:
        a=random.choice(names); sz['E']=5; items.append('E'); tail.append('eps E '+a)
        if random.random()<.5: sz['F']=5; items.append('F'); tail.append('eps F %s 2'%a)
    boxes=[i for i in items if i in names or i in 'TU']
    for b in boxes:
        if random.random()<.25: tail.append('flip '+b)
        if random.random()<.2: tail.append('eyes '+b)
        if b in names and random.random()<.15: tail.append('heavy '+b)
    pl=random.choice(['p','p','pp','box'])
    if pl=='box':
        tail.append('player '+random.choice(names))
        if random.random()<.3: items.append('p')
    else: items+=list(pl)
    items+=random.choices('yyyzzw',k=random.randint(1,4))
    for q in ('enterfirst','extrude','innerpush'):
        if random.random()<.25: tail.append('rule '+q)
    free={}
    for r,s in sz.items():
        g=[]
        for y in range(s):
            for x in range(s):
                e=x in(0,s-1) or y in(0,s-1)
                if r in cut and (abs(2*x-s+1)>cut[r][0] or abs(2*y-s+1)>cut[r][1]): g.append('='); continue
                if r=='O': c='#' if e or random.random()<.15 else '.'
                else: c='#' if random.random()<(.45 if e else .12) else '.'
                g.append(c)
        rooms[r]=g; free[r]=[i for i,c in enumerate(g) if c=='.']
    ok=True
    for it in items:
        rs=[r for r in sz if free[r]]
        if not rs: ok=False;break
        r=random.choice(rs+(['O']*3 if outer and free.get('O') else []))
        i=free[r].pop(random.randrange(len(free[r]))); rooms[r][i]=it
    if not ok: continue
    for r,s in sz.items():
        L.append('room '+r); L+=[''.join(rooms[r][y*s:y*s+s]) for y in range(s)]
    out.append('\n'.join(L+tail+['solution r']))
print('\n\n'.join(out))
