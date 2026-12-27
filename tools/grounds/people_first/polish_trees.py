"""The near trees of People First Stadium, set from the photos (called by polish.py): the river bank's belt stands where the aerial and the
traced land map show it, as high as photos 13 and 14 (November 2026) see it over the north end; the trees at gate 1 from photo 18.
In: the trees lifted out of the backdrop (tools/grounds/leafy_trees.py: x, y, z, height, crown radius, shade; and their colours)."""
import math, os
import numpy as np
T = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..', 'assets', 'grounds', 'people_first')
if not os.path.isdir(T): T = 'D:/Temp/claude/wt_two/assets/grounds/people_first'
W, H = 1920, 1440
def basis(e,yaw,pit,roll):
    f=np.array([math.cos(yaw)*math.cos(pit),math.sin(pit),math.sin(yaw)*math.cos(pit)]); r=np.cross(f,[0,1,0]); r/=np.linalg.norm(r); u=np.cross(r,f); q=-roll
    return f, r*math.cos(q)-u*math.sin(q), r*math.sin(q)+u*math.cos(q)
def proj(p,X,W,H):   # p: ex ey ez yaw pit roll F(px)
    f,r,u=basis(None,*p[3:6]); d=np.asarray(X,float).reshape(-1,3)-p[:3]; z=d@f
    z=np.where(np.abs(z)<1e-6,1e-6,z)
    return np.stack([W/2+d@r/z*p[6],H/2-d@u/z*p[6]],1), z
def fromline(s,W,H):
    v=[float(x) for x in s.split(':')[-1].split(',')]; e,t=np.array(v[:3]),np.array(v[3:6]); d=t-e; d/=np.linalg.norm(d)
    return [*e,math.atan2(d[2],d[0]),math.asin(d[1]),math.radians(v[7] if len(v)>7 else 0),H/2/math.tan(math.radians(v[6]/2))]
cam = {n: fromline(l, W, H) for n, l in {'ph13': 'ph13@1920x1440:-75.604,3.139,45.098,-34.021,4.612,17.373,51.4443,-1.8805', 'ph14': 'ph14@1920x1440:-73.740,2.755,45.016,-33.037,3.449,15.986,84.7537,-1.5852', 'ph18': 'ph18@1920x1440:-29.242,1.617,215.966,-23.424,11.109,167.221,49.9700,-0.2292'}.items()}      # the photos' own cameras
P13=np.array([(0,690),(12,690),(45,707),(75,722),(100,737),(120,745),(130,757),(144,757),(150,712),(178,707),(205,708),(212,714),(225,708),(250,703),(285,702),(300,712),(380,735),(480,740),(540,737),(590,742),(604,742),(610,714),(655,714),(662,742),(690,748),(760,750),(850,750),(856,690),(875,682),(895,681),(920,686),(935,700),(940,748),(1000,748)],float)
P14=np.array([(300,702),(340,702),(370,704),(395,712),(430,710),(445,703),(465,694),(480,692),(500,696),(520,706),(540,716),(548,722),(556,706),(570,699),(590,698),(605,695),(625,694)],float)
def belt():
    import cv2
    n=cv2.imread(os.path.join(T, 'near_land.webp'),-1); c=n[...,:3].astype(int); m=(np.abs(c-[70,83,90]).max(2)<9).astype('u1'); m=cv2.morphologyEx(m,cv2.MORPH_OPEN,np.ones((9,9),np.uint8)); k,l,s,_=cv2.connectedComponentsWithStats(m); m=(l==np.argmax(s[1:,4])+1).astype('u1')
    g=cv2.imread(os.path.join(T, 'people_first_backdrop_part1_ground_baked.webp')); R=int(320/3000*4096); b=cv2.resize(g[2048-R:2048+R,2048-R:2048+R],(2048,2048),interpolation=cv2.INTER_CUBIC).astype(int); w=((b[...,0]-b[...,2]>25)&(b[...,0]>b[...,1])).astype('u1')
    first=np.where(w.any(1),w.argmax(1),2048); first[:40]=first[40]; return m*(np.arange(2048)[None]<first[:,None]-6)
def make(t,C):
    import cv2
    rng=np.random.default_rng(7); M=belt(); ed=cv2.erode(M,np.ones((9,9),np.uint8)); inb=lambda x,n,Q: Q[int(np.clip((320-n)*3.2,0,2047)),int(np.clip((x+320)*3.2,0,2047))]>0
    xy=np.c_[t[:,0],-t[:,2]]; keep=np.ones(len(t),bool)
    for x,n in ((-51.2,-147),(-50,-141),(-46,-141),(-18,-162),(-15.4,-155)):      # gate 1: two conifers and a round tree stand there in photo 18, none behind the gate house
        d=np.hypot(*(xy-[x,n]).T); i=np.argmin(d); assert d[i]<2.5,(x,n,d[i]); keep[i]=False
    for i in np.flatnonzero((xy[:,1]>-130)&(xy[:,1]<265)&(xy[:,0]>-25)): keep[i]&=not inb(*xy[i],M)      # the bank's own are set again below
    N=[]
    def by(camn,px,D,top,wd):       # a tree seen at px, its top at y `top`, half as wide as wd px, D m off
        p=cam[camn]; a=np.linspace(-np.pi,np.pi,60001); X=np.c_[p[0]+D*np.cos(a),0*a,p[2]+D*np.sin(a)]; q,z=proj(p,X,W,H); i=np.argmin(np.where(z>1,np.abs(q[:,0]-px),1e9)); s=p[6]/z[i]; N.append((X[i,0],-X[i,2],(q[i,1]-top)/s,wd/s))
    by('ph18',308,71,847,44); by('ph18',432,76.7,834,40); by('ph18',686,75,860,66); N.append((-17.5,-162.,5.6,3.1))      # the last one low enough to stay behind the gate's canopy in photo 18
    N.append((14.,281.,15.,8.5)); N.append((24.,268.,11.,6.))      # two big ones on the car park side of the river (aerial)
    by('ph13',895,233,681,41); by('ph13',633,251,712,31); by('ph13',300,196,733,40); by('ph13',345,193,737,38); by('ph13',385,199,741,36)
    pts=[q[:2] for q in N]
    for r_ in range(14000):
        x,n=rng.uniform(-22,215),rng.uniform(-130,262)
        if not inb(x,n,ed) or min(np.hypot(x-a,n-b) for a,b in pts)<5.6: continue
        X=np.array([[x,.3,-n]]); (q,),z=proj(cam['ph13'],X,W,H); cn,Pf=('ph13',P13) if -5<q[0]<1000 and z[0]>1 else ('ph14',P14); (q,),z=proj(cam[cn],X,W,H); h=rng.uniform(6,9.5)
        if n>95 and z[0]>1 and Pf[0,0]-6<=q[0]<=Pf[-1,0]+6:
            s=cam[cn][6]/z[0]; rr=[(q[1]-np.interp(q[0]+f*4.*s,Pf[:,0],Pf[:,1]))/s for f in (-1,-.5,0,.5,1)]; h=max(4.,min(rr))*rng.uniform(.86,1.)
        pts.append((x,n)); N.append((x,n,h,float(np.clip(h*rng.uniform(.5,.62),2.8,7.5))))
    N=np.array(N); y=np.full(len(N),.0)
    for i,(x,n,h,r) in enumerate(N): d=np.hypot(*(xy-[x,n]).T); y[i]=t[np.argmin(d),1]
    sh=t[rng.integers(0,len(t),len(N)),5]; new=np.c_[N[:,0],y,-N[:,1],N[:,2],N[:,3],sh].astype('<f4'); c=C[keep][rng.integers(0,keep.sum(),len(N))]
    # clusters north west of the river's bend: as high as photo 14 shows them over the car park
    o=t[keep].copy(); k=(o[:,0]>-30)&(o[:,0]<0)&(-o[:,2]>255)&(-o[:,2]<300); o[k,3]*=1.45; o[k,4]*=1.25
    print('trees out',(~keep).sum(),'in',len(N),'h',N[:,2].min().round(1),N[:,2].max().round(1),'raised',k.sum()); return np.r_[o,new],np.r_[C[keep],c].astype('<f4')
def trees(base, out):
    t, C = make(np.fromfile(os.path.join(base, 'backdrop_trees.bin'), '<f4').reshape(-1, 6), np.fromfile(os.path.join(base, 'backdrop_trees_col.bin'), '<f4').reshape(-1, 3))
    t.astype('<f4').tofile(os.path.join(out, 'backdrop_trees.bin')); C.astype('<f4').tofile(os.path.join(out, 'backdrop_trees_col.bin'))
