"""canopy18.py : tree crowns of the town in the 0.5 m aerial -> mars/town_mask.npy"""
import numpy as np,cv2; from scipy import ndimage as ni
a=cv2.imread('mars/town18.png'); lab=cv2.cvtColor(a.astype('f4')/255,cv2.COLOR_BGR2Lab); g=lambda c,s=1.2: cv2.GaussianBlur(c,(0,0),s); L,A,B=[g(lab[...,i]) for i in range(3)]; soft=g(lab[...,0],3); R=np.sqrt(np.maximum(g((lab[...,0]-soft)**2,2.5),0))
def cls(thr=None):
    green=(L<43)&(A<-6)&(B>1)&(B<26)&(L<43-.35*np.maximum(B-14,0))
    grey=(L<36)&(A<-1.2)&(B>-3.5)
    grey|=(L<38.5)&(A<-3)&(B>-8.5)
    X=np.arange(7600)/2-1900; verge=((X>112)&(X<182))[None,:]&(np.abs(X)<720)[:,None]; grey|=verge&(L<g(lab[...,0],16)-11)&(L<46)&(A<-1.5)&(B>-10)
    lake=cv2.resize(((B<-9)&(L<42)&(A<2)).astype('u1'),(950,950),interpolation=cv2.INTER_AREA)>0; lake=ni.binary_opening(lake,iterations=4); lake=ni.binary_closing(np.pad(lake,60),iterations=45)[60:-60,60:-60]; h,_=ni.label(lake); q=np.bincount(h.ravel()); q[0]=0; lake=ni.binary_fill_holes((q>3000)[h]); np.save('mars/lake.npy',lake); lake=cv2.resize(lake.astype('u1'),(7600,7600))>0
    m=(green|grey)&~lake; m=ni.binary_opening(m,iterations=2); m=ni.binary_closing(m,iterations=1); h,_=ni.label(m); s=np.bincount(h.ravel()); m&=(s>=36)[h]; return m
if __name__=='__main__':
    f=lambda x:int((x+1900)*2)
    for n,p in {'street tree':(-450+455/3,-100+90/3),'st2':(-450+600/3,-100+330/3),'lawn':(-450+540/3,-100+95/3),'lawn2':(-450+240/3,-100+510/3),'hedge/back tree':(-450+490/3,-100+700/3),'dark tree':(-450+800/3,-100+580/3),'big':(-450+465/3,-100+790/3),'gum road':(100+145/3,-250+805/3),'gum2':(100+90/3,-250+753/3),'rail gums':(100+215/3,-250+300/3),'shadow roof':(-450+62/3+0,-100+440/3),'grey roof':(-450+150/3,-100+650/3),'quarry bush':(100+850/3,-250+640/3),'road':(100+35/3,-250+300/3),'shed roof shadow':(100+262/3,-250+450/3)}.items():
        i,j=f(p[1]),f(p[0]); print('%-16s L %.0f a %.1f b %.1f R %.1f'%(n,L[i,j],A[i,j],B[i,j],R[i,j]))
    m=cls(); np.save('mars/town_mask.npy',m); print('cover',m.mean())
    out=[]
    for n,(x0,z0,w) in enumerate([(-450,-100,300),(100,-250,300),(500,300,300),(-700,-600,300),(100,250,300),(700,-900,300)]):
        c=a[f(z0):f(z0+w),f(x0):f(x0+w)].copy(); k=m[f(z0):f(z0+w),f(x0):f(x0+w)].astype('u1'); d=c.copy(); d[(cv2.dilate(k,np.ones((3,3),'u1'))-k)>0]=(0,0,255); out.append(np.hstack([cv2.resize(c,(900,900)),cv2.resize(d,(900,900))]))
    cv2.imwrite('mars/m0.jpg',np.vstack(out[:2])); cv2.imwrite('mars/m1.jpg',np.vstack(out[2:4])); cv2.imwrite('mars/m2.jpg',np.vstack(out[4:]))
