"""redraw.py PICTURE ORIGINAL CSV : the clubs whose designs are plain hoops, stripes and panels, drawn as shapes at the
positions measured off their photos (dots of a 1024 square); badges and animals come from the drawn original."""
import sys,csv,numpy as np
from PIL import Image
from scipy import ndimage as nd
from scipy.interpolate import PchipInterpolator
Image.MAX_IMAGE_PIXELS=None
N=1024; SS=4; C=512.5
rgb=lambda h: np.array([int(h[i:i+2],16) for i in (1,3,5)],float)
g=(np.arange(N*SS)+.5)/SS; X,Y=np.meshgrid(g,g)
def curve(*pts): p=sorted(pts); return PchipInterpolator([a for a,_ in p],[b for _,b in p],extrapolate=True)
def paint(who,cols):
    """who: which colour each fine dot is -> the square, its edges soft over one dot"""
    out=np.zeros((N,N,3))
    for k,c in enumerate(cols): out+=(who==k).reshape(N,SS,N,SS).mean((1,3))[:,:,None]*c
    return out
def hoops(*at):
    """(from, colour), top down"""
    w=np.zeros(Y.shape,int)
    for y,k in at: w[Y>=y]=k
    return w
def GEE(o,c):
    F=hoops((0,0),(235,1),(294,0),(352.5,1),(411,0),(469.5,1),(528.5,0),(588,1),(647,0),(705,1),(764,0)); B=hoops((0,0),(589,1),(648,0),(706,1),(765,0))
    return F,B,[(560,412,634,468)],0
def ADE(o,c): return hoops((0,0),(337,1),(421,2),(509,0),(611,1),(715,2),(816,0),(912,1)),hoops((0,0),(721,2),(805,0),(885,1),(970,2)),[],0
def BRL(o,c): return hoops((0,2),(356,0)),hoops((0,2),(199,0)),[(375,362,662,562)],0
def TAS(o,c): return hoops((0,0),(428,2),(497,0),(513,1),(583,0)),hoops((0,0)),[(318,408,722,602),(668,780,717,847)],0
def HAW(o,c):
    d=abs(X-C); out=curve((0,232),(200,212),(300,190),(376,175.5),(448,168.5),(520,163),(592,162.5),(664,171.5),(736,180.5),(808,186),(880,189),(952,192.5),(1024,195))(Y); mid=np.where(Y<232,np.minimum(41.5+(232-Y)*.78,88),41.5)
    F=((d<mid)|((d>126)&(d<out))).astype(int)
    out=curve((700,182),(1024,170))(Y); B=((Y>713)&((d<37)|((d>121)&(d<out)))).astype(int)
    return F,B,[(559,366,633,452)],0
def WCE(o,c):
    d=abs(X-512); h=curve((0,33),(160,33),(232,35.5),(304,44.5),(376,69.5),(448,110),(520,158),(560,179),(592,194),(615,202),(640,238),(660,254))(Y); F=((d>h)&(Y<660)).astype(int)
    # the shop photo is turned 19 degrees: read off it as places round the body, the gold starts at the armhole on the side
    # seam and meets the front's there
    a=curve((400,214),(420,204),(445,197),(474,188),(504,179),(534,169),(563,158),(593,149),(622,141),(652,131),(682,121),(711,109),(741,97),(770,87),(805,75))(Y)
    b=curve((590,240),(615,202),(640,195),(652,191),(682,177),(711,161),(741,139),(770,114),(805,75))(Y); b=np.where(Y<592,1e3,b)
    B=((d>a)&(d<b)&(Y>400)&(Y<805)).astype(int)
    # the eagle: the gold pieces that stand clear of the wings
    m=((o[:,:N]-c[0])@(c[1]-c[0])/((c[1]-c[0])**2).sum())>.35; lab,n=nd.label(m,np.ones((3,3))); keep=np.zeros(n+1,bool)
    for k,s in enumerate(nd.find_objects(lab)):
        if s and s[0].start>=428 and s[0].stop<=616 and s[1].start>=352 and s[1].stop<=600: keep[k+1]=True
    e=nd.binary_dilation(keep[lab],iterations=2); xs=np.where(e.any(0))[0]; print('eagle',xs.min(),xs.max(),'moves',round(512-(xs.min()+xs.max())/2))
    return F,B,e,int(round(512-(xs.min()+xs.max())/2))
def FRE(o,c):
    v=Y+.858*abs(X-512); F=np.zeros(X.shape,int)
    for y in (361,437.5,514): F[(v>=y)&(v<y+36.7)]=2
    return F,np.zeros(X.shape,int),[],0
def MEL(o,c): return (Y<432-.92*abs(X-512)).astype(int),(Y<263).astype(int),[(640,760,702,815)],0
def COL(o,c):
    d=abs(X-514.7); stripe=(d<26.6)|((d>81)&(d<134.8)); side=(d>187)&(Y>380)
    top=np.where(d<40,256-d,187+(d-88)*.63); B=((stripe&(Y>630))|side).astype(int)
    return ((stripe&(Y>top))|side).astype(int),B,[(562,237,626,300)],0
def CANB(o,c):
    """the director's owl and wings (tools/kits/marks), whole between the armholes, the wing tips on the shoulders"""
    S=.00052*N; w=np.zeros(X.shape,int)
    for k,f in ((1,'canb_white'),(2,'canb_bronze')):
        m=np.asarray(Image.open(f'tools/kits/marks/{f}.png').convert('L')).astype(float)/255
        lab,n=nd.label(m>.3); big=nd.sum(m>.3,lab,range(1,n+1)); m=np.where(np.isin(lab,1+np.where(big<250)[0]),0,m)
        m=nd.gaussian_filter(m,3.); v=nd.map_coordinates(m,[(Y-.175*N)/S+35,(X-512)/S+371],order=1,cval=0); w[v>.5]=k
    return w,np.zeros(X.shape,int),[],0
from meshio import WORK
REF=WORK+'ref/'
def NTH_flat():
    d=abs(X-512.4); F=((d<43.4)|(d>130.9)).astype(int); d=abs(X-512.4); B=((Y>NTH_BACK)&((d<41.3)|(d>124.1))).astype(int)
    return F,B,[('NTH_front.png',(304,846,328,916))]
def STK_flat(): return np.where(X<454.7,1,np.where(X<571.6,2,0)),np.zeros(X.shape,int),[('STK_front.png',(562,366,636,450))]
NTH_BACK=666.
def flat(c,cols):
    """a club on a flat pattern (unwrap.py): the same shapes, laid on the pattern through the guernsey's own triangles"""
    import json
    j=json.load(open(f'{WORK}new/{c}.json')); b=open(f'{WORK}new/{c}.bin','rb').read(); s=[x for x in j['surfaces'] if 'guernsey' in x['name']][0]
    g=lambda k,ty: np.frombuffer(b[s[k][0]:s[k][0]+s[k][1]],ty)
    v=g('v','f4').reshape(-1,3).astype(float); ix=g('idx','i4').reshape(-1,3); uv=g('uv','f4').reshape(-1,2).astype(float); gz=1-g('uv2','f4').reshape(-1,2)[:,1].astype(float); q=(g('c3','f4').reshape(-1,2)-1.)*N*SS
    # metres in front of the body's middle, as Oval3D._depth_middle
    lo=v[:,1].min(); r=np.round((v[:,1]-lo)/.01).astype(int); n=r.max()+1; mid=np.array([ (lambda z:(z.min()+z.max())/2)(v[abs(r-k)<=2,2]) for k in range(n)])
    for _ in range(6): mid[1:-1]=(mid[:-2]+2*mid[1:-1]+mid[2:])/4
    fore=v[:,2]-np.interp((v[:,1]-lo)/.01,np.arange(n),mid)
    F,B,marks=globals()[c+'_flat'](); pal=np.array(cols).round().astype('u1'); sq=[pal[F],pal[B]]; where=[]
    for f,(x0,y0,x1,y1) in marks:
        a=Image.open(REF+f).convert('RGB'); k=a.size[0]/N; sq[0][y0*SS:y1*SS,x0*SS:x1*SS]=np.asarray(a.resize(((x1-x0)*SS,(y1-y0)*SS),Image.LANCZOS,box=(x0*k,y0*k,x1*k,y1*k)))
    big=np.zeros((N*SS,2*N*SS,3),'u1'); got=np.zeros(big.shape[:2],bool); mk=np.zeros(big.shape[:2],bool)
    for t in ix:
        p=q[t]; x0,y0=np.floor(p.min(0)-3).astype(int); x1,y1=np.ceil(p.max(0)+3).astype(int); x0,y0=max(x0,0),max(y0,0); x1,y1=min(x1,2*N*SS-1),min(y1,N*SS-1)
        if x1<=x0 or y1<=y0 or x1-x0>150*SS: continue
        xx,yy=np.meshgrid(np.arange(x0,x1+1)+.5,np.arange(y0,y1+1)+.5); a,bb,cc=p; det=(bb[0]-a[0])*(cc[1]-a[1])-(cc[0]-a[0])*(bb[1]-a[1])
        if abs(det)<1e-6: continue
        l1=((xx-a[0])*(cc[1]-a[1])-(cc[0]-a[0])*(yy-a[1]))/det; l2=((bb[0]-a[0])*(yy-a[1])-(xx-a[0])*(bb[1]-a[1]))/det; m=2.5/max(np.sqrt(abs(det)),2)
        inn=(l1>=0)&(l2>=0)&(l1+l2<=1); ok=(l1>=-m)&(l2>=-m)&(l1+l2<=1+m)&(inn|~got[y0:y1+1,x0:x1+1])
        mix=lambda z: (z[t[0]]+l1*(z[t[1]]-z[t[0]])+l2*(z[t[2]]-z[t[0]]))[ok]
        gx,gy,z,fo=mix(uv[:,0]),mix(uv[:,1]),mix(gz),mix(fore); fr=np.where(abs(fo)<.015,fo>0,(z>.98)|((z>.02)&(fo>0)))
        u=np.clip((np.where(fr,gx,1-gx)*N*SS).astype(int),0,N*SS-1); w=np.clip((gy*N*SS).astype(int),0,N*SS-1)
        R=big[y0:y1+1,x0:x1+1]; R[ok]=np.where(fr[:,None],sq[0][w,u],sq[1][w,u]); got[y0:y1+1,x0:x1+1]|=ok
        for f,(a0,b0,a1,b1) in marks: M=mk[y0:y1+1,x0:x1+1]; M[ok]|=fr&(u>=a0*SS)&(u<a1*SS)&(w>=b0*SS)&(w<b1*SS)
    iy,ix_=nd.distance_transform_edt(~got,return_distances=False,return_indices=True); big=big[iy,ix_]
    ys,xs=np.where(mk); print(c,'on the pattern, its mark at',(xs.min()//SS,ys.min()//SS,xs.max()//SS+1,ys.max()//SS+1),flush=True)
    return big.reshape(N,SS,2*N,SS,3).mean((1,3))
def run(pic,orig,rows):
    A=np.asarray(Image.open(pic).convert('RGB')).copy(); O=np.asarray(Image.open(orig).convert('RGB')).astype(float)
    for r in csv.DictReader(open(rows)):
        c=r['code']; i=int(r['cell']); y,x=i//4*N,i%4*2*N; o=O[y:y+N,x:x+2*N]; cols=[rgb(h) for h in r['colours'].split(';')]
        if c=='GWS':
            # one level line from side to side under the orange
            out=o.copy(); f=out[:,:N]; top=f[:349]; top[:]=cols[0]; z=f[349:392]; orange=((z-cols[0])**2).sum(2)<((z-cols[1])**2).sum(2); z[orange]=cols[1]; edge=nd.binary_dilation(orange,iterations=3)&(((z-cols[2])**2).sum(2)>40**2); z[edge]=cols[1]
            A[y:y+N,x:x+2*N]=out.round().astype('u1'); print(c); continue
        if c=='PAD':
            # the white back runs out to the armholes: the game draws their black binding right round (kits_today.csv)
            b=A[y:y+N,x+N:x+2*N]; b[157:310,:284]=cols[1]; b[157:310,738:]=cols[1]; print(c); continue
        if c+'_flat' in globals(): A[y:y+N,x:x+2*N]=flat(c,cols).round().astype('u1'); continue
        if c not in globals() or c in ('N','C','X','Y','SS'): continue
        F,B,marks,move=globals()[c](o,cols); out=np.concatenate([paint(F,cols),paint(B,cols)],1)
        if isinstance(marks,list):
            for x0,y0,x1,y1 in marks: out[y0:y1,x0:x1]=o[y0:y1,x0:x1]
        else: ys,xs=np.where(marks); out[ys,xs+move]=o[ys,xs]
        A[y:y+N,x:x+2*N]=out.round().astype('u1'); print(c,flush=True)
    Image.fromarray(A).save(pic,compress_level=6)
if __name__=='__main__': run(*sys.argv[1:4])
