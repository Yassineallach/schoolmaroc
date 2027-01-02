import sys,subprocess,cv2,numpy as np
sys.path.insert(0,'styles/aquarelle'); cv2.setNumThreads(1)
import regrade as G
from regrade import *
uy,ux=np.mgrid[0:H,0:W].astype(np.float32); sm=lambda x:(lambda u:u*u*(3-2*u))(np.clip(x,0,1))
FB=.55*noise(150,11)+.28*noise(46,12)+.14*noise(15,13)+.07*noise(5,14)
N=1024; BL=ramp(np.linspace(0,1,N)); RL=np.stack([np.interp(np.linspace(0,1,N),[0,.3,.7,1],c) for c in ([244,222,160,40],[237,120,36,18],[221,92,28,30])],-1).astype(np.float32)
def dist(*pts): return np.min([np.hypot((ux-x)*sx,(uy-y)*sy) for x,y,sx,sy in pts],0)
d1,r1=parts(cover('oni/assets/aquarelle/src/G31.png',.5,1.13)); d2,r2=parts(cover('oni/assets/aquarelle/src/G47.png',.5,1.12)); r2*=0
# picture 1: the night floods the doorway and leaves mask and hands as bare paper; then the people; then the red
door=(ux<828); mask=cv2.dilate((cv2.GaussianBlur(r1,(0,0),4)>.3).astype(np.uint8),np.ones((15,15)))
red0=((r1>.5)&(ux<830)&(uy<480)).astype(np.uint8); red0=cv2.morphologyEx(red0,cv2.MORPH_OPEN,np.ones((5,5))); q=np.argwhere(red0)[:,::-1].astype(np.int32); hull=np.zeros((H,W),np.uint8); cv2.fillPoly(hull,[cv2.convexHull(q)],1); big=cv2.GaussianBlur(hull.astype(np.float32),(0,0),11)>.5; hull=cv2.GaussianBlur(big.astype(np.float32),(0,0),1.5)
T1=np.where(door,.5+dist((200,120,1,1),(620,860,1,1))/300+.30*FB, 3.3+np.hypot(ux-1400,uy-520)/460+.30*FB); T1=cv2.GaussianBlur(T1.astype(np.float32),(0,0),3)
TM=5.6+np.hypot(ux-540,(uy-250))/190*.9+.16*FB; T1=T1*(1-hull)+TM*hull
# picture 2: pale washes first, darks second, the poison last
WASH=8.6; P2=10.3
Ta=P2+np.hypot(ux-1500,uy-250)/900+.34*FB; Tb=P2+1.5+np.hypot(ux-150,uy-420)/520+.30*FB
vat=np.zeros((H,W),np.float32); cv2.ellipse(vat,(1290,858),(528,74),0,0,360,1,-1); vat=cv2.GaussianBlur(vat,(0,0),2); jet=np.zeros((H,W),np.float32); cv2.fillPoly(jet,[np.array([[1128,650],[1182,640],[1222,800],[1236,856],[1176,856]])],1); jet=cv2.GaussianBlur(jet,(0,0),3)
TV=P2+4.0+np.hypot((ux-1205),(uy-850)*3.6)/190+.38*FB; TJ=P2+3.55+(uy-645)/210*.45
DUR=18.5
def rv(t,T,s): return sm((t-T)/s)
def front(t,T,w=.16): x=(t-T)/w; return np.exp(-(x-.9)**2*1.6)*(x>-.6)
curl=noise(190,21),noise(190,22)
def frame(t):
    if t<WASH+3.2:
        d=d1*rv(t,T1,.55)*(.86+.14*rv(t,T1+.5,1.2))+.16*front(t,T1)*np.clip(d1*2.2,0,1); red=r1
        # live mark of wet paint: the flame lives
        q=t-(WASH+ux/W*.75+.10*FB)
        if q.max()>0:
            s=np.clip(q/1.5,0,1); k=(s**1.35)[...]; gy=(cv2.Sobel(curl[0],5,0,1)*60).astype(np.float32); gx=(cv2.Sobel(curl[0],5,1,0)*60).astype(np.float32)
            mx=(ux-k*(70+26*curl[1]*2+gy*4)).astype(np.float32); my=(uy-k*(190+80*curl[0]-gx*4)).astype(np.float32)
            a=cv2.remap(d.astype(np.float32),mx,my,1,borderMode=cv2.BORDER_REFLECT); rr=cv2.remap(r1,mx,my,1,borderMode=cv2.BORDER_REFLECT)
            b1,b2,b3=(cv2.GaussianBlur(a,(0,0),x) for x in (5,18,48)); z=k*3; a=np.where(z<1,a*(1-z)+b1*z,np.where(z<2,b1*(2-z)+b2*(z-1),b2*(3-z)+b3*(z-2)))
            d=a*(1-sm((s-.1)/.9)*.9)+.10*front(t,WASH+ux/W*.75+.10*FB,.12)*np.clip(d1*2,0,1); red=cv2.GaussianBlur(rr,(0,0),12)*k+r1*(1-k) if k.max()>.02 else r1
        if t>P2-.6: d=np.maximum(d*(1-sm((t-P2+.5)/1.1)),second(t))
    else: d=second(t); red=r2
    red=red*(1-sm((t-P2+.7)/.7)) if t>P2-.7 else red; d=np.clip(d,0,1); i=(d*(N-1)).astype(np.int32); o=BL[i]; m=red[...,None]; 
    if m.max()>0: o=o*(1-m)+RL[i]*m
    return np.clip(o+GR[...,None]*1.3,0,255).astype(np.uint8)
def second(t):
    pale=np.minimum(d2,.30); e=d2*(1-np.maximum(vat*(d2>.25),jet*(d2>.3)))
    base=pale*(1-np.maximum(vat*(d2>.25),jet*(d2>.3)))
    out=base*rv(t,Ta,.6)+(e-base)*rv(t,Tb,.7)+.13*front(t,Tb)*np.clip(e*1.8-.3,0,1)+.07*front(t,Ta)*np.clip(base*3,0,1)
    k=.5+.5*np.sin(t*.9); sw=1.5*(t>P2+4)*min(1,max(0,t-P2-4)); mx=(ux+sw*5*np.sin(uy/17+t*1.5)*vat).astype(np.float32); my=(uy+sw*1.6*np.sin(ux/60+t*1.2)*vat).astype(np.float32); dv=cv2.remap(d2,mx,my,1)
    v=vat*(d2>.0); out=out*(1-v)+v*(np.minimum(dv,.14)*rv(t,Tb,.7)+np.clip(dv-.14,0,1)*rv(t,TV,.5)+.16*front(t,TV)*np.clip(dv*2.4,0,1))
    return out*(1-jet*(1-v))+jet*(1-v)*(np.minimum(d2,.05)+(d2-np.minimum(d2,.05))*rv(t,TJ,.12))
if __name__=='__main__':
    if sys.argv[1]=='s':
        T=[float(x) for x in sys.argv[2:]]; f=[cv2.resize(frame(t),(640,360),interpolation=3) for t in T]
        while len(f)%3: f.append(f[0]*0)
        cv2.imwrite(S+'m.jpg',np.vstack([np.hstack(f[i:i+3]) for i in range(0,len(f),3)])[...,::-1])
    else:
        k=int(sys.argv[1]); n=int(DUR*30); a,b=n*k//4,n*(k+1)//4
        p=subprocess.Popen(f'ffmpeg -v error -y -f rawvideo -pix_fmt rgb24 -s {W}x{H} -r 30 -i - -c:v libx264 -crf 16 -pix_fmt yuv420p {S}p{k}.mp4',shell=True,stdin=-1)
        for i in range(a,b): p.stdin.write(frame(i/30).tobytes())
        p.stdin.close(); p.wait()
