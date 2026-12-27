"""trims.py ATLAS_IN ATLAS_OUT CSV : the collar and armhole bindings come out of the pictures (the game draws them by distance)."""
import sys,json,csv,numpy as np
from PIL import Image
from scipy.spatial import cKDTree
from concurrent.futures import ThreadPoolExecutor
from meshio import weld,loops,WORK as W
Image.MAX_IMAGE_PIXELS=None
N=1024; MORE=.020; FRONT=.004; SHOULDER=.038
hx=lambda h: np.array([int(h[i:i+2],16) for i in (1,3,5)],float)
def bake(c):
    """for every pixel of the club's two squares: metres from the neck and from the armholes (inf where no cloth)"""
    j=json.load(open(W+f'new/{c}.json')); b=open(W+f'new/{c}.bin','rb').read(); s=[x for x in j['surfaces'] if 'guernsey' in x['name']][0]
    g=lambda k,t: np.frombuffer(b[s[k][0]:s[k][0]+s[k][1]],t)
    v=g('v','f4').reshape(-1,3).astype(float); ix=g('idx','i4').reshape(-1,3); uv=g('uv','f4').reshape(-1,2).astype(float); back=g('uv2','f4').reshape(-1,2)[:,1]>.5
    p,w=weld(v); L=[p[l] for l in loops(w[ix]) if len(l)>50]
    dense=lambda P: np.concatenate([P+(np.roll(P,-1,0)-P)*q for q in np.linspace(0,1,12,endpoint=False)])
    arms=np.concatenate([dense(l) for l in L if abs(l.mean(0)[0])>.1]); neck=[dense(l) for l in L if abs(l.mean(0)[0])<.1 and l.mean(0)[1]>1.45][0]
    da=cKDTree(arms).query(v)[0]; dn=cKDTree(neck).query(v)[0]
    nc=neck.mean(0); a_=np.abs(v[:,0]-nc[0])/np.maximum(np.abs(v[:,2]-nc[2]),1e-4); side=np.clip((a_-.8)/.9,0,1); more=FRONT+(SHOULDER-FRONT)*side; dn=dn-more+MORE*0
    if 'c3' in s: q=(g('c3','f4').reshape(-1,2)-1)*N; pair=[q[ix]]; keep=[np.ones(len(ix),bool)]
    else:
        f=np.stack([uv[:,0]*N,uv[:,1]*N],1); k=np.stack([(1-uv[:,0])*N+N,uv[:,1]*N],1); bk=back[ix].mean(1)>.5; pair=[np.where(bk[:,None,None],k[ix],f[ix])]; keep=[np.ones(len(ix),bool)]
    DA=np.full((N,2*N),np.inf); DN=DA.copy(); SD=np.zeros((N,2*N))
    for Q,K in zip(pair,keep):
        near=(da[ix].min(1)<.09)|(dn[ix].min(1)<.09)
        for t in np.where(K&near)[0]:
            q=Q[t]; x0,y0=np.floor(q.min(0)-1).astype(int); x1,y1=np.ceil(q.max(0)+1).astype(int); x0,y0=max(x0,0),max(y0,0); x1,y1=min(x1,2*N-1),min(y1,N-1)
            if x1<x0 or y1<y0 or x1-x0>400: continue
            X,Y=np.meshgrid(np.arange(x0,x1+1)+.5,np.arange(y0,y1+1)+.5); a,bb,cc=q; det=(bb[0]-a[0])*(cc[1]-a[1])-(cc[0]-a[0])*(bb[1]-a[1])
            if abs(det)<1e-6: continue
            l1=((X-a[0])*(cc[1]-a[1])-(cc[0]-a[0])*(Y-a[1]))/det; l2=((bb[0]-a[0])*(Y-a[1])-(X-a[0])*(bb[1]-a[1]))/det; m=1.2/max(np.sqrt(abs(det)),1); ok=(l1>=-m)&(l2>=-m)&(l1+l2<=1+m)
            z=side[ix[t]]; R=SD[y0:y1+1,x0:x1+1]; R[ok]=np.clip(z[0]+l1*(z[1]-z[0])+l2*(z[2]-z[0]),0,1)[ok]
            for D,d in ((DA,da),(DN,dn)):
                z=d[ix[t]]; val=np.maximum(z[0]+l1*(z[1]-z[0])+l2*(z[2]-z[0]),0); R=D[y0:y1+1,x0:x1+1]; R[ok]=np.minimum(R[ok],val[ok])
    return DA,DN,SD
NEVER={('TAS','collar'):'all',('TAS','armholes'):'all',('BRL','collar'):'all',('BRL','armholes'):'all',('MEL','armholes'):None,('GEE','collar'):'shoulder',('STK','collar'):'shoulder',('WCE','collar'):'front shoulder',('FRE','armholes'):'all'}
def clean(cell,D,width,trim,more,never=None,SD=None):
    """under the band, and where the painted band ran past it, the design just inside carries on out to the edge"""
    out=cell.copy(); lim=width+more; m=D<lim; src=(D>=lim)&(D<lim+.008)
    if not m.any() or not src.any(): return cell,0
    ys,xs=np.where(src); q=cKDTree(np.c_[ys,xs]); yy,xx=np.where(m); d,j=q.query(np.c_[yy,xx],workers=-1)
    new=cell[ys[j],xs[j]].astype(float); old=cell[yy,xx].astype(float)
    ax=trim-new; ll=(ax**2).sum(1); t=((old-new)*ax).sum(1)/np.maximum(ll,1); off=np.linalg.norm(old-new-t[:,None]*ax,axis=1)
    use=(d<150)&(ll>60**2)&(t>.12)&(off<28); out[yy[use],xx[use]]=new[use].round().astype('u1'); n=int(use.sum())
    if never:
        zone=(D<width+more+.055)&(D>-.05); 
        if 'shoulder' in never: zone&=SD>.25
        if 'front' in never: zone[:,N:]=False
        c=out.astype(float); near_t=np.linalg.norm(c-trim,axis=2)
        # the design's own colours round here: far from the binding's colour, and flat (not a blend with it)
        flat=np.ones(D.shape,bool); 
        for sh in ((0,3),(0,-3),(3,0),(-3,0)): flat&=np.abs(np.roll(c,sh,(0,1))-c).max(2)<6
        good=(near_t>90)&flat&np.isfinite(D)&(D>width*.5); bad=zone&~good
        ys,xs=np.where(good); q=cKDTree(np.c_[ys,xs]); yy,xx=np.where(bad); d,j=q.query(np.c_[yy,xx],workers=-1); k=d<130
        out[yy[k],xx[k]]=out[ys[j[k]],xs[j[k]]]; n+=int(k.sum())
    return out,n
if __name__=='__main__':
    A=np.asarray(Image.open(sys.argv[1]).convert('RGB')).copy(); K=[r for r in csv.DictReader(open(sys.argv[3]))]
    def one(r):
        c=r['code']
        if c=='CANB' or not(r['collar'] or r['armholes']): return
        i=int(r['cell']); y,x=i//4*N,i%4*2*N; cell=A[y:y+N,x:x+2*N].copy(); DA,DN,SD=bake(c); n=[]
        for key,D in (('armholes',DA),('collar',DN)):
            if r[key]: cell,q=clean(cell,D,float(r[key+'_cm'])/100,hx(r[key]),MORE if key=='armholes' else 0.,NEVER.get((c,key)),SD); n.append((key,q))
        A[y:y+N,x:x+2*N]=cell; print(c,n,flush=True)
    with ThreadPoolExecutor(6) as ex: list(ex.map(one,K))
    Image.fromarray(A).save(sys.argv[2],optimize=False,compress_level=6)
