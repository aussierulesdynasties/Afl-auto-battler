# region.py PART1.glb PART2.glb: the paved yard (A), the scoreboard's slab (S) and the lawn beside them (B) as clean polygons on the land's own height, the land cut to them, torn street bits mended -> yard.npz, read by polish.py; needs shapely
import sys,json,numpy as np,shapely as sh
from shapely.geometry import Polygon,MultiPolygon,box
from shapely.ops import unary_union
sys.path.insert(0,str(__import__('pathlib').Path(__file__).resolve().parents[1])); from glbkit import Kit
from pathlib import Path; HERE=Path(__file__).resolve().parent; k,kk=(Kit(p) for p in sys.argv[1:3])
def tris(mats,R=190):
    o=[]
    for q in (k,kk):
        for p in q.prims:
            if p.mat in mats: V=p.V.reshape(-1,3,3); c=V.mean(1); o.append(V[(abs(c[:,0])<R)&(abs(c[:,2])<R)])
    return np.concatenate(o)
flat=lambda V: unary_union([q for q in (Polygon(t[:,[0,2]]*(1,-1)) for t in V) if q.area>1e-6])
LAND=tris(('ground',)); ROAD=tris(('road_asphalt',),330); PARK=tris(('carparks_plain','carparks','plaza'))
def blocks(V):
    g=unary_union([q for q in (Polygon(t[:,[0,2]]*(1,-1)) for t in V) if q.area>1e-6]).buffer(.05); return [q for q in getattr(g,'geoms',[g])]
BL=blocks(ROAD); shard=unary_union([q for q in BL if q.area<60]); m_=np.array([not shard.contains(sh.Point(*(t[:,[0,2]].mean(0)*(1,-1)))) for t in ROAD]); print('road shards out',(~m_).sum(),'of',len(m_)); ROAD0,M0=ROAD,m_; ROAD=ROAD[m_]
land=flat(LAND).buffer(.02); road=flat(ROAD).buffer(.05); RB=[q for q in getattr(road,'geoms',[road]) if q.area>15]
W_=unary_union([q for q in RB if q.centroid.x<-98 and q.centroid.x>-118 and -25<q.centroid.y<119]); S2=sorted([q for q in RB if q.area>900 and q.centroid.y<-60 and q.centroid.x<60],key=lambda q:q.centroid.x); print('S blocks',[(q.centroid.coords[0],q.area) for q in S2],'W',W_.bounds)
ww=sorted(getattr(W_,'geoms',[W_]),key=lambda q:q.centroid.y); FILL=[]
for a,b in zip(ww,ww[1:]):
    ca=np.array(a.minimum_rotated_rectangle.exterior.coords)[:4]; cb=np.array(b.minimum_rotated_rectangle.exterior.coords)[:4]; ca=ca[ca[:,1].argsort()][-2:]; cb=cb[cb[:,1].argsort()][:2]; FILL.append(Polygon(np.r_[ca[ca[:,0].argsort()],cb[cb[:,0].argsort()][::-1]]))
a=max(S2,key=lambda q:q.area); c_=a.buffer(6,join_style=2).buffer(-6,join_style=2).difference(a.buffer(.01)); FILL+=[q.simplify(.05) for q in getattr(c_,'geoms',[c_]) if q.area>4 and q.centroid.y>-112]
print('fills',[np.round(q.exterior.coords,1).tolist() for q in FILL]); road=unary_union([road,*[q.buffer(.08) for q in FILL]])
rvt=ROAD[:,:,[0,2]].reshape(-1,2)*(1,-1); rvh=ROAD[:,:,1].ravel()
def roadh(P):
    h=plane(ROAD,P); m=np.isnan(h); q=np.array([[g.x,g.y] for g in [sh.get_point(l,-1) for l in sh.shortest_line(sh.points(P[m]),RF)]]) if m.any() else np.zeros((0,2))
    if m.any(): c=np.array(RF.centroid.coords[0]); hh=plane(ROAD,q); d=np.array([np.argmin(((rvt-p)**2).sum(1)) for p in q]); h[m]=np.where(np.isnan(hh),rvh[d],hh)
    return h
RF=flat(ROAD); park=flat(PARK)
f=np.load(HERE/'fence.npy'); F=Polygon(f)
big=max((g for g in (box(-170,-170,170,170)-land).geoms),key=lambda g:g.area); print('hole',big.area,big.bounds)

KERB=[(-96,113),(-64,126.5),(-36,135),(-20,137.3),(0,138.2),(15,137.5),(30,132),(50,124.5),(75,114.5),(100,106),(119,99)]      # the street's south kerb, 1987 aerial laid flat
A=Polygon([(-103.6,8),(-103.3,50),(-102.2,58),(-101.8,66),(-99.8,77),*KERB,(127,84),(127,60),(124,45),(122.5,28),(121.5,-9),(60,-20),(-60,-20)])      # bitumen
S_=Polygon([(105,-9.5),(121.5,-9),(151,-27.5),(142,-40),(124,-42),(114,-34),(100,-30)])                          # the pale slab the scoreboard stands on
L_=Polygon([(-29,-60),(-38,-82),(-9,-92.5),(-3.6,-95.5),(52,-117),(54,-94),(46,-60)])                            # behind the Lillee-Marsh Stand
inner=F.buffer(9); rd=road.buffer(.1)
A=unary_union([A,L_]).difference(S_).difference(rd).difference(inner); S_=S_.difference(rd).difference(inner)
B=big.buffer(1.5).convex_hull.difference(unary_union([A,S_,rd,inner]))
keep=lambda g,m:unary_union([q for q in getattr(g,'geoms',[g]) if q.geom_type=='Polygon' and q.area>m])
A,S_,B=keep(A,30).simplify(.05),keep(S_,30).simplify(.05),keep(B,8).simplify(.05); U=unary_union([A,S_,B,inner]).buffer(.02).buffer(-.02)
def plane(T,P):
    """height of the triangles T over the points P (highest), nan off them"""
    o=np.full(len(P),np.nan); X=T[:,:,[0,2]]*(1,-1); lo,hi=X.min(1)-1e-6,X.max(1)+1e-6
    for t,l,h,q in zip(X,lo,hi,T[:,:,1]):
        m=np.flatnonzero((P[:,0]>=l[0])&(P[:,0]<=h[0])&(P[:,1]>=l[1])&(P[:,1]<=h[1]))
        if not len(m): continue
        d=(t[1,1]-t[2,1])*(t[0,0]-t[2,0])+(t[2,0]-t[1,0])*(t[0,1]-t[2,1])
        if abs(d)<1e-7: continue
        u=((t[1,1]-t[2,1])*(P[m,0]-t[2,0])+(t[2,0]-t[1,0])*(P[m,1]-t[2,1]))/d; v=((t[2,1]-t[0,1])*(P[m,0]-t[2,0])+(t[0,0]-t[2,0])*(P[m,1]-t[2,1]))/d; w=1-u-v; k_=(u>=-1e-3)&(v>=-1e-3)&(w>=-1e-3); z=u*q[0]+v*q[1]+w*q[2]; m=m[k_]; o[m]=np.fmax(o[m],z[k_])
    return o
def lowpass():
    s=2.; x=np.arange(-190,191,s); y=np.arange(-190,191,s); X,Y=np.meshgrid(x,y); P=np.c_[X.ravel(),Y.ravel()]; h=plane(LAND,P); ok=np.isfinite(h)&~sh.contains(road.buffer(6),sh.points(P)); a=np.where(ok,h,0).reshape(X.shape); w=ok.astype(float).reshape(X.shape)
    g=np.exp(-(np.arange(-12,13)*s)**2/2/81.); g/=g.sum()
    for ax in (0,1): a=np.apply_along_axis(lambda v:np.convolve(v,g,'same'),ax,a); w=np.apply_along_axis(lambda v:np.convolve(v,g,'same'),ax,w)
    z=a/np.maximum(w,1e-6)
    return x,y,np.where(w>1e-3,z,1.)
def bend_land():
    global LAND
    x,y,z=lowpass(); V=LAND.reshape(-1,3); P=V[:,[0,2]]*(1,-1); du=sh.distance(U,sh.points(P)); dr=sh.distance(road,sh.points(P)); t=np.clip(du/22,0,1); t=t*t*(3-2*t); r=np.clip((dr-4)/8,0,1); t=1-(1-t)*r
    n=bil(x,y,z,P)*(1-t)+V[:,1]*t; print('land bent',(abs(n-V[:,1])>.05).sum(),'by up to',abs(n-V[:,1]).max().round(2)); LAND=np.c_[V[:,0],n,V[:,2]].reshape(-1,3,3)
def cut_land():
    T=LAND.copy(); c=T.mean(1); keep_=(sh.distance(U,sh.points(c[:,[0,2]]*(1,-1)))<32)&~((T[:,:,2].min(1)<-137)&(T[:,:,0].min(1)<0)); C=U.buffer(-.25).difference(unary_union([q.buffer(.3) for q in RB])); o=[]
    for t in T[keep_]:
        p=Polygon(t[:,[0,2]]*(1,-1))
        if p.area<1e-6: continue
        if not p.intersects(C): o.append(np.c_[t[:,0],-t[:,2],t[:,1]]); continue
        q=p.difference(C)
        for g in getattr(q,'geoms',[q]):
            if g.geom_type!='Polygon' or g.area<1e-3: continue
            for r in sh.constrained_delaunay_triangles(g).geoms: v=np.array(r.exterior.coords)[:3]; h=plane(t[None],v); o.append(np.c_[v,np.where(np.isnan(h),t[:,1].mean(),h)])
    return c[keep_][:,[0,2]],np.array(o)
def field():
    s=2.; x=np.arange(-170,171,s); y=np.arange(-150,161,s); X,Y=np.meshgrid(x,y); P=np.c_[X.ravel(),Y.ravel()]; h=plane(LAND,P); r=plane(ROAD,P); h=np.fmax(h,r).reshape(X.shape)
    G=sh.points(P); ins=sh.contains(U,G).reshape(X.shape); d=np.where(sh.contains(F,G),-1,1).reshape(X.shape)*sh.distance(F.exterior,G).reshape(X.shape); near=d<14
    fix=(~ins&np.isfinite(h))|near; z=np.where(near,1.24,np.where(fix,h,1.0))
    z0=z.copy()
    for _ in range(6000): a=(np.roll(z,1,0)+np.roll(z,-1,0)+np.roll(z,1,1)+np.roll(z,-1,1))/4; z=np.where(fix,z0,a)
    return x,y,z,d
def bil(x,y,z,P):
    i=np.clip((P[:,0]-x[0])/(x[1]-x[0]),0,len(x)-1.001); j=np.clip((P[:,1]-y[0])/(y[1]-y[0]),0,len(y)-1.001); a,b=i.astype(int),j.astype(int); u,v=i-a,j-b
    return z[b,a]*(1-u)*(1-v)+z[b,a+1]*u*(1-v)+z[b+1,a]*(1-u)*v+z[b+1,a+1]*u*v
def mesh(g,x,y,z,s=6.):
    """the polygon cut on a grid, every corner at the ground's height: on its rim the land's own, inside the smooth field"""
    rim=U.exterior; o=[]
    b=g.bounds
    for i in np.arange(np.floor(b[0]/s)*s,b[2],s):
        for j in np.arange(np.floor(b[1]/s)*s,b[3],s):
            q=g.intersection(box(i,j,i+s,j+s))
            for p in getattr(q,'geoms',[q]):
                if p.geom_type!='Polygon' or p.area<1e-4: continue
                o+=[np.array(t.exterior.coords)[:3] for t in sh.constrained_delaunay_triangles(p).geoms]
    T=np.array(o); P=T.reshape(-1,2); h=bil(x,y,z,P); e=sh.distance(rim,sh.points(P))<.03; hl=plane(LAND,P); nr=sh.distance(road,sh.points(P))<.6; h=np.where(e&np.isfinite(hl)&~nr,hl+.025,h); m=e&nr; h[m]=roadh(P[m])-.02
    return np.c_[P,h].reshape(-1,3,3)
if __name__=='__main__':
    bend_land(); x,y,z,d=field(); MA,MS,MB=(mesh(g,x,y,z) for g in (A,S_,B)); 
    print('tris',len(MA),len(MS),len(MB),'z',MA[...,2].min().round(2),MA[...,2].max().round(2),MB[...,2].min().round(2),MB[...,2].max().round(2),MS[...,2].min().round(2),MS[...,2].max().round(2))
    assert U.geom_type=='Polygon',U.geom_type
    LO,LN=cut_land(); RO=np.concatenate([t[None] for t in ROAD0[~M0]]).mean(1)[:,[0,2]] if (~M0).any() else np.zeros((0,2))
    FT=[]
    for g in FILL:
        for t in sh.constrained_delaunay_triangles(g).geoms: v=np.array(t.exterior.coords)[:3]; FT.append(np.c_[v,roadh(v)])
    print('land out',len(LO),'in',len(LN),'z',LN[...,2].min().round(2),LN[...,2].max().round(2),'fill',np.array(FT)[...,2].round(2).tolist())
    np.savez_compressed(HERE/'yard.npz',Lold=LO.astype('f4'),Lnew=LN.astype('f4'),Rold=RO.astype('f4'),Rnew=np.array(FT).astype('f4'),x=x,y=y,z=z.astype('f4'),A=MA.astype('f4'),S=MS.astype('f4'),B=MB.astype('f4'),U=np.array(U.exterior.coords),P=np.array(max(getattr(A,'geoms',[A]),key=lambda q:q.area).exterior.coords))
