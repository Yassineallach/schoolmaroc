import cv2,numpy as np
S='out/'; W,H=1920,1080
rng=np.random.default_rng(3)
def noise(s,seed):
    r=np.random.default_rng(seed); n=cv2.GaussianBlur(cv2.resize(r.normal(size=(max(2,int(H/s)),max(2,int(W/s)))).astype(np.float32),(W,H),interpolation=2),(0,0),max(.1,s/6)); return (n-n.mean())/n.std()
def cover(p,cy=.5,zoom=1.):
    a=cv2.imread(p)[...,::-1]; h,w=a.shape[:2]; cw=w/zoom; ch=cw*9/16; x=(w-cw)/2; y=np.clip(cy*h-ch/2,0,h-ch); return cv2.resize(a[int(y):int(y+ch),int(x):int(x+cw)],(W,H),interpolation=4).astype(np.float32)
# two blues on warm paper: paper, pale, Prussian, indigo, near-black indigo
STOPS=np.array([0,.12,.34,.60,.82,1.]); COL=np.array([[244,237,221],[203,217,226],[112,158,198],[38,92,148],[20,46,92],[10,20,46]],np.float32)
def ramp(d): return np.stack([np.interp(d,STOPS,COL[:,i]) for i in range(3)],-1).astype(np.float32)
GR=.55*noise(2,1)+.45*noise(5,2)
def parts(a):
    global _R; regrade(a); return _R
def regrade(a,denoise=True):
    global _R
    b=a.astype(np.uint8)
    if denoise: b=cv2.bilateralFilter(cv2.medianBlur(b,5),0,26,9); b=cv2.edgePreservingFilter(b,flags=1,sigma_s=14,sigma_r=.22)
    L=cv2.cvtColor(b,cv2.COLOR_RGB2GRAY).astype(np.float32); Lf=cv2.cvtColor(a.astype(np.uint8),cv2.COLOR_RGB2GRAY).astype(np.float32); line=np.clip((cv2.GaussianBlur(Lf,(0,0),7)-Lf-22)/60,0,1)
    d=np.clip((252-L)/(252-62),0,1); d=np.clip((d-.05)/.95,0,1); m=cv2.GaussianBlur(d,(0,0),22)
    d=d+.42*(m-.47)*(m>.47)-.24*np.clip(.36-m,0,1)*(1-line); d=1/(1+np.exp(-6.2*(d-.49))); d=(d-.03)/.94; d=np.clip(np.maximum(d,line*.8),0,1)
    d=np.clip(d+GR*.035*np.sin(np.pi*np.clip(d,0,1)),0,1); o=ramp(d)
    hsv=cv2.cvtColor(a.astype(np.uint8),cv2.COLOR_RGB2HSV); red=((hsv[...,0]<15)|(hsv[...,0]>165))&(hsv[...,1]>60); red=cv2.GaussianBlur(cv2.morphologyEx(red.astype(np.uint8),cv2.MORPH_CLOSE,np.ones((9,9))).astype(np.float32),(0,0),1.5)[...,None]
    _R=(d.astype(np.float32),red[...,0])
    r=np.stack([np.interp(d,[0,.3,.7,1],c) for c in ([244,222,160,40],[237,120,36,18],[221,92,28,30])],-1).astype(np.float32); o=o*(1-red)+r*red
    return np.clip(o+GR[...,None]*1.3,0,255)
if __name__=='__main__':
    out=[]
    for p,cy,z in (('oni/assets/aquarelle/src/G31.png',.5,1.13),('oni/assets/aquarelle/src/G47.png',.5,1.12),('oni/assets/aquarelle/src/G16.png',.55,1.1)):
        a=cover(p,cy,z); b=regrade(a); out.append(np.hstack([a,b])); 
    cv2.imwrite(S+'rg.jpg',cv2.resize(np.vstack(out),(1920,1620),interpolation=3)[...,::-1])
