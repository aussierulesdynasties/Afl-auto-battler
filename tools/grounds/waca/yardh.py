# yardh.py: the height grid of the yard (yard.npz beside polish.py): the streets' own ground where the backdrop has some, smooth between; which squares are open
import sys,numpy as np; sys.path.insert(0,'D:/Temp/claude/s/650216572181/scratchpad/two'); from glbany import Any; import trimesh
T='D:/Temp/claude/wt_two/assets/grounds/waca/'; P=[]
for f in ('waca_backdrop_part1.glb','waca_backdrop_part2.glb'): P+=[p for p in Any(T+f).prims]
G=[p for p in P if p[1] in('ground','road_asphalt','carparks','carparks_plain','plaza')]; pool=[p for p in P if p[1].startswith('pool')]
def cast(Q,X,Z):
    V=np.concatenate([p[2] for p in Q]); M=trimesh.Trimesh(V.reshape(-1,3),np.arange(len(V)*3).reshape(-1,3),process=False); o=np.stack([X.ravel(),np.full(X.size,60.),Z.ravel()],1); l,r,_=M.ray.intersects_location(o,np.tile([0,-1.,0],(len(o),1)),multiple_hits=False); h=np.full(X.size,np.nan); h[r]=l[:,1]; return h.reshape(X.shape)
s=4.; x=np.arange(-130,151,s); y=np.arange(-130,141,s); X,Y=np.meshgrid(x,y); h=cast(G,X,-Y); pl=np.isfinite(cast(pool,X,-Y))
fx=np.arange(-130,147,1.)+.5; fy=np.arange(-130,137,1.)+.5; FX,FY=np.meshgrid(fx,fy); h0=cast(G,FX,-FY); fh=~np.isfinite(h0)|(h0<-.7)      # where the land dips under the river's own level the river shows through
fp=np.isfinite(cast(pool,FX,-FY))
f=np.load('out/fence.npy'); d=np.sqrt(((np.stack([X,Y],-1)[:,:,None]-f[None,None])**2).sum(-1)).min(-1); ins=np.hypot((X-10.5)/85,(Y+4.5)/68)<1; d=np.where(ins,-d,d)
hole=~np.isfinite(h)|pl; z=np.where(hole,1.24,h+.03); fix=~hole; fix|=d<14; z[d<14]=1.24; z0=z.copy()
for _ in range(3000): a=(np.roll(z,1,0)+np.roll(z,-1,0)+np.roll(z,1,1)+np.roll(z,-1,1))/4; z=np.where(fix,z0,a)
z=np.maximum(z,np.where(pl,.75,z)); n=int(s)
h1=cast(G,FX,-FY); hm=np.array([[np.nanmax(np.r_[-9,h1[max(0,int((b+130)-3)):int((b+130)+3),max(0,int((a+130)-3)):int((a+130)+3)].ravel()]) for a in x] for b in y]); z=np.where((hm>-5)&(d>=14),np.maximum(z,hm+.05),z); z=np.where(d>=14,np.maximum(z,-.68),z)
from numpy.lib.stride_tricks import sliding_window_view as W
pad=np.pad(fh|fp,1); draw=np.array([[pad[i*n:i*n+n+2,j*n:j*n+n+2].any() for j in range(len(x)-1)] for i in range(len(y)-1)])
np.savez_compressed('yard.npz',x=x,y=y,z=z.astype('f4'),d=d.astype('f4'),draw=draw); print('cells',draw.sum(),'z',z[hole&(d>14)].min().round(2),z[hole&(d>14)].max().round(2))
