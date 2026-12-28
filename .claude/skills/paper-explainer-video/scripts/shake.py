"""camera jitter in a video: frame-to-frame motion (affine from tracked points) minus its smooth trend, px at 1920. shake.py V T0 T1"""
import sys, cv2, numpy as np
v=cv2.VideoCapture(sys.argv[1]); a,b=float(sys.argv[2]),float(sys.argv[3]); v.set(cv2.CAP_PROP_POS_MSEC,a*1000)
P=None; R=[]
for _ in range(int((b-a)*30)):
    ok,f=v.read()
    if not ok: break
    g=cv2.cvtColor(f,cv2.COLOR_BGR2GRAY); g[:70,1650:]=0
    if P is not None:
        q=cv2.goodFeaturesToTrack(P,600,.02,12); n,s,_=cv2.calcOpticalFlowPyrLK(P,g,q,None,winSize=(21,21)); k=s.ravel()==1
        M,_=cv2.estimateAffinePartial2D(q[k],n[k],ransacReprojThreshold=1.0); c=M@np.array([960,540,1]); R.append([c[0]-960,c[1]-540,np.hypot(M[0,0],M[1,0])-1])
    P=g
R=np.array(R); tr=np.array([np.convolve(np.pad(R[:,i],4,'edge'),np.ones(9)/9,'valid') for i in range(3)]).T
print('mean step px',R[:,:2].mean(0).round(3),'jitter rms px',(R-tr)[:,:2].std(0).round(3),'max',np.abs(R-tr)[:,:2].max(0).round(3),'zoom jitter e-5',round((R-tr)[:,2].std()*1e5,1))
