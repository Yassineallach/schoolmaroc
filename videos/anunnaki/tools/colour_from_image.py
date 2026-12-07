import sys, numpy as np
from PIL import Image
from scipy import ndimage as ndi
import marker as MK, plates as PL
SP='/tmp/claude-0/s/197620846822/scratchpad/ctest/'
PAPER=np.array((240,233,216),np.float32)
def comp(la, colour_layer):
    h,w=la.shape
    bg=np.ones((h,w,3),np.float32)*PAPER
    c=np.asarray(colour_layer).astype(np.float32); a=c[...,3:]/255
    bg=bg*(1-a)+bg*(c[...,:3]/255)*a     # multiply onto paper
    ink=(la[...,None]/255)
    out=bg*(1-ink)+np.array((40,28,20),np.float32)*ink
    return Image.fromarray(out.clip(0,255).astype(np.uint8))
def colouring(la, lab, seeds, code):
    o=MK.Colouring.__new__(MK.Colouring)
    rng=np.random.default_rng(7); h,w=la.shape
    o.shape=(h,w); o.lab=lab
    o.strokes=MK._strokes(la,lab,seeds,rng,max(14,min(30,round(min(h,w)/34))))
    o.times=[(0,1)]*len(o.strokes); o._state=(-1.0,0,np.zeros((h,w,3),np.float32)); o._final=None
    return o
src=Image.open(sys.argv[1]).convert('RGB')
W=1300; src=src.resize((W,int(src.height*W/src.width)),Image.LANCZOS)
A=np.asarray(src).astype(np.float32)
V=A.max(2); mn=A.min(2)
la=np.clip((150-V)*3.0,0,255)                    # the ink: dark pixels
la=np.where(V<150, la, 0)
ink=V<120
paper=(mn>232)
area=~ink&~paper
area=ndi.binary_opening(area,iterations=1)
lab0,n=ndi.label(area)
sizes=ndi.sum(np.ones_like(lab0),lab0,range(1,n+1))
med={}
from scipy.cluster.vq import kmeans2
keep=[k for k in range(1,n+1) if sizes[k-1]>=120]
cols=np.array([np.median(A[lab0==k],axis=0) for k in keep])
cent,labels=kmeans2(cols,min(14,len(keep)),minit='++',seed=0)
lab=np.zeros_like(lab0); seeds=[]
for i,k in enumerate(keep,1):
    lab[lab0==k]=i
    ys,xs=np.nonzero(lab0==k)
    seeds.append((xs.mean()/W, ys.mean()/la.shape[0], f'u{labels[i-1]}'))
for j,c in enumerate(cent):
    if len(sys.argv)>2:   # snap to the film's marker set
        names=list(MK.INKS_DARK); arr=np.array([MK.INKS_DARK[n] for n in names],np.float32)
        best=names[int(np.argmin(((arr-c)**2).sum(1)))]; MK.INKS[f'u{j}']=MK.INKS[best]; print(j, [int(v) for v in c], '->', best)
    else:
        MK.INKS[f'u{j}']=MK._lighten(tuple(int(v) for v in c))
# thin gaps take the neighbour's colour
dist,(iy,ix)=ndi.distance_transform_edt(lab==0,return_indices=True)
thin=(lab==0)&(dist<=9)&~paper
lab[thin]=lab[iy[thin],ix[thin]]
mine=comp(la, colouring(la,lab,seeds,'U').layer(1.0))
# ours: the current G02, ink version + our seeds
d=PL.Drawing('G02','',backed=False).ink(1.0); la2=np.asarray(d)[...,3].astype(np.float32)
ours=comp(la2, MK.Colouring('G02',la2).layer(1.0)).resize(mine.size)
sheet=Image.new('RGB',(mine.width*3+40,mine.height),(255,255,255))
sheet.paste(src,(0,0)); sheet.paste(ours,(mine.width+20,0)); sheet.paste(mine,(2*mine.width+40,0))
sheet.save(SP+'compare.png'); mine.save(SP+('yours_snapped.png' if len(sys.argv)>2 else 'yours_marker.png')); print('ok', len(keep), 'regions')
