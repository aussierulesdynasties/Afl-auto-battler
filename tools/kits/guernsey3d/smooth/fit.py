"""The guernsey's fit on the man (2026-12-22: "why my players are all fat lol"). Step 6 cuts each guernsey to its shop photo's outline, and
most of those are photos of a guernsey lying flat: as wide at the waist as at the chest, it hung off him like a barrel. Worn by a footballer
(AFL Photos' player portraits, front on) it is in at the waist and out again at the hem, and falls from the chest with no belly.
fit(v, n, tri, shapes): the cloth's points and normals (rest pose, metres) and its points on every build -> all of them, worn so. Heights
and pattern places stay as they are."""
import numpy as np
from scipy.interpolate import interpn
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree
# half its width by height, for the 188 cm man: half a centimetre outside his shorts, close on his waist (photos of Cripps and Bontempelli)
AT=np.array([.88,.91,.96,1.01,1.06,1.11,1.18,1.24,1.30,1.36]); WIDE=np.array([.2030,.1990,.1870,.1730,.1635,.1610,.1635,.1725,.1860,.1940])
# how far its front stands before the body's middle line there: in under the chest, as on Bontempelli side on (Oval3D.SHORTS_LINE holds the
# shorts behind it)
FRONT=np.array([.1580,.1495,.1385,.1300,.1255,.1240,.1275,.1340,.1410,.1450])
TOP,FULL=1.36,1.27      # nothing below the armholes' own height is touched above TOP; all of it from FULL down
def smst(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
# how square the ring round him is, by height: round at the waist, squarer over the hips and thighs
SQUARE=np.interp(AT,[.95,1.04],[4.2,3.])
def rows(v,y,near=.012):
    """per height, from the top down: half width (his left, his right), the depth of its sides, how far its front and its back stand. Where
    the hem has curved away and a height has no sides, front or back left, the height above it speaks for it"""
    out=[]
    for h in y[::-1]:
        q=v[abs(v[:,1]-h)<near]; was=out[-1] if out else None; l,r=(q[:,0].max(),-q[:,0].min()) if len(q) else (0,0)
        side=l>0 and r>0 and (was is None or h>1.1 or min(l/was[0],r/was[1])>.97); mid=q[abs(q[:,0])<.09,2]
        z=q[(q[:,0]>.97*l)|(q[:,0]<-.97*r),2].mean() if side else was[2]
        out.append([l if side else was[0],r if side else was[1],z,mid.max() if len(mid) and mid.max()>.08 else was[3],mid.min() if len(mid) and mid.min()<-.03 else was[4]])
    k=np.ones(5)/5; return [np.convolve(np.pad(a,2,'edge'),k,'valid') for a in np.array(out[::-1]).T]
def ring(v):
    """the cloth's points -> the same, on one even ring round him at every height"""
    y=np.arange(v[:,1].min()+.012,1.46,.01); L,R,Z,F,B=rows(v,y); at=lambda a: np.interp(v[:,1],y,a); by=lambda a: np.interp(v[:,1],AT,a)
    left=v[:,0]>0; own=np.where(left,at(L),at(R)); zs=at(Z); w=smst(TOP,FULL,v[:,1])[:,None]; want=by(WIDE); f=by(FRONT); q=by(SQUARE)
    # the sides come in, the front of the chest's width keeps its place, so badges and stripes keep their size
    u=np.minimum(abs(v[:,0])/own,1.); x=(abs(v[:,0])+(want-own)*u**2.2)/want
    # every point goes to the ring in the direction it stood from his middle: the front falls from the chest
    front=v[:,2]>zs; z=np.where(front,(v[:,2]-zs)/(at(F)-zs),(zs-v[:,2])/(zs-at(B))); r=np.maximum((x**q+z**q)**(1/q),.2)
    to=np.c_[np.where(left,1,-1)*x/r*want,v[:,1],np.where(front,zs+z/r*(f-zs),zs-z/r*(zs-at(B)))]
    return v*(1-w)+to*w
def hull(t,c):
    """the line drawn tight over c (from above) along t"""
    h=[]
    for p in zip(t,c):
        while len(h)>1 and (h[-1][1]-h[-2][1])*(p[0]-h[-2][0])<=(p[1]-h[-2][1])*(h[-1][0]-h[-2][0]): h.pop()
        h.append(p)
    return np.interp(t,*np.array(h).T)
GX=np.arange(-.17,.1701,.01); GY=np.arange(1.10,1.4801,.01)
# a tight guernsey presses a heavy man's chest flat: how far it may stand out past the straight line from his collar to his belly
PRESS,GIVE=.015,.2
# a light man's chest is no deeper than his hips: the cloth hangs from it at least this far before where it meets the shorts
HANG=.010
def tight(rest,edge):
    """-> f(z): how far each point of the front comes forward so the cloth falls straight off the chest's muscles, not in under them or
    between them. Drawn over z, one build's depths; rest places the points (every build has the same ones), edge: how far each is from the cloth's own edge"""
    x,y=rest[:,0],rest[:,1]; g=np.where((rest[:,2]>.04)&(y>1.08))[0]
    d,j=cKDTree(rest[g,:2]).query(np.stack(np.meshgrid(GX,GY,indexing='ij'),-1),6); k=1/(d+.002)**2; k/=k.sum(-1,keepdims=True); j=g[j]
    # not at the armholes, nor up at the collar
    out=1-smst(.178,.145,abs(x)); side=1-out*(1-smst(1.31,1.26,y)*smst(.19,.16,abs(x))); w=side*smst(1.47,1.43,y)*smst(.04,.07,rest[:,2])*((y>1.10)&(y<1.47))*smst(.004,.03,edge)
    across=smst(1.47,1.42,GY)*.8; up=np.clip((GY-1.23)/.24,0,1); a,b=np.searchsorted(GY,[1.225,1.465]); mid=abs(GX)<.135; at=np.c_[np.clip(x,-.17,.17),np.clip(y,1.10,1.47)]
    inner=smst(.03,.08,edge)*smst(.15,.10,abs(x))
    belt=(y>1.)&(y<1.06)&(abs(x)<.1); chest=smst(1.16,1.29,GY)*smst(1.47,1.38,GY); wide=smst(.17,.10,abs(GX))[:,None]
    def f(z):
        H=(z[j]*k).sum(-1); E=H-(H[:,a:a+1]*(1-up)+H[:,b:b+1]*up); P=np.where(GY>1.23,H-np.maximum(E-PRESS,0)*(1-GIVE),H); P=P+max(z[belt].max()+HANG-P[:,(GY>1.29)&(GY<1.38)].max(),0)*chest*wide
        T=np.array([hull(GY,c) for c in P]); U=T.copy()
        for i in range(len(GY)): U[mid,i]+=(hull(GX[mid],T[mid,i])-T[mid,i])*across[i]
        d=interpn((GX,GY),gaussian_filter(U-H,1.2,mode='nearest'),at)
        # where it is drawn off the muscles, clear of the armholes, it keeps none of their small dents either
        return (d+(interpn((GX,GY),gaussian_filter(H,1.2,mode='nearest'),at)-z)*smst(.001,.006,abs(d))*inner)*w
    return f
def fit(v,n,tri,shapes):
    """-> the cloth's points and normals worn so, then every build's points and normals (a build's normal 0: its own, unchanged)"""
    k,inv=np.unique(np.round(v*1e5).astype(np.int64),axis=0,return_inverse=True); inv=inv.ravel()
    def faces(p):
        a=np.zeros((len(k),3)); q=np.cross(p[tri[:,2]]-p[tri[:,0]],p[tri[:,1]]-p[tri[:,0]])     # outwards: Godot's faces wind clockwise
        for j in range(3): np.add.at(a,inv[tri[:,j]],q)
        return (a/np.maximum(np.linalg.norm(a,axis=1,keepdims=True),1e-12))[inv]
    def turn(n,a,b):
        """n turned as the faces round each point turned, from a to b"""
        ax=np.cross(a,b); co=np.einsum('ij,ij->i',a,b)[:,None]; m=n*co+np.cross(ax,n)+ax*np.einsum('ij,ij->i',ax,n)[:,None]/np.maximum(1+co,.05)
        m/=np.maximum(np.linalg.norm(m,axis=1,keepdims=True),1e-9); return np.where(co>.999999,n,m)
    def drawn(m,a,d):
        """where the cloth was drawn d off the muscles it no longer shows their creases: its normals are its own faces'"""
        q=m+(a-m)*smst(.002,.010,abs(d))[:,None]; return q/np.maximum(np.linalg.norm(q,axis=1,keepdims=True),1e-9)
    e=np.sort(inv[np.r_[tri[:,[0,1]],tri[:,[1,2]],tri[:,[2,0]]]],1); u,c=np.unique(e[e[:,0]!=e[:,1]],axis=0,return_counts=True)
    rim=k[np.unique(u[c==1])]/1e5; to=ring(v); f=tight(to,cKDTree(rim[rim[:,1]>1.2]).query(v)[0]); out=to.copy(); d=f(to[:,2]); out[:,2]+=d; f0,f1=faces(v),faces(out); n0=turn(n,f0,f1); n1=drawn(n0,f1,d)
    still=(np.linalg.norm(out-v,axis=1)<1e-7)&(np.einsum('ij,ij->i',f0,f1)>.999999)&(abs(d)<1e-7); sv,sn=[],[]
    for s in shapes:
        p=s+to-v; d=f(p[:,2]); p[:,2]+=d; a=faces(p); m=drawn(turn(n0,f1,a),a,d); m[still]=0; sv.append(p); sn.append(m)
    return out,n1,np.array(sv),np.array(sn)
