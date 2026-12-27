# headskin.py SRC DST : the grey strap painted into the head's three skin maps comes out; skin round it carries on.
import sys, numpy as np
from PIL import Image
from scipy import ndimage as nd
P,D=sys.argv[1]+'/',sys.argv[2]+'/'
o=np.asarray(Image.open(P+'Head_Basecolor.png').convert('RGBA')); H=o.shape[0]; A=o[...,:3].astype(float); y0=int(.85*H)
M=((A.max(2)-A.min(2))<38)&(np.arange(H)[:,None]>y0); M=nd.binary_opening(M,iterations=2); lab,n=nd.label(M)
sz=nd.sum(M,lab,range(1,n+1)); M=nd.binary_dilation(np.isin(lab,1+np.where(sz>800)[0]),iterations=16)
top=np.where(M.any(1))[0][0]; soft=nd.gaussian_filter(M.astype(float),4)[...,None]
def grain(a,s):      # the clean skin just above the strap, its slow shading taken off, mirrored down over the strap
    d=a[top-220:top-20]; d=d-nd.gaussian_filter(d,(s,s,0)); g=np.concatenate([d[::-1],d]*4)[:H-y0]; return np.roll(g,700,1)
def fill(a,w):       # smooth fill, coarse to fine
    if min(a.shape[:2])<=4: return np.where(w[...,None]>0,a,(a*w[...,None]).sum((0,1))/max(w.sum(),1e-9))
    h,k=a.shape[0]//2*2,a.shape[1]//2*2
    ws=w[:h,:k].reshape(h//2,2,k//2,2).sum((1,3)); s=(a[:h,:k]*w[:h,:k,None]).reshape(h//2,2,k//2,2,-1).sum((1,3))/np.maximum(ws,1e-9)[...,None]
    lo=fill(s,(ws>0).astype(float)); r=np.stack([nd.zoom(lo[...,c],(a.shape[0]/lo.shape[0],a.shape[1]/lo.shape[1]),order=1) for c in range(a.shape[2])],2)
    r=np.where(w[...,None]>0,a,r)
    for _ in range(6): r=np.where(w[...,None]>0,a,np.stack([nd.uniform_filter(r[...,c],3) for c in range(a.shape[2])],2))
    return r
W=(~M).astype(float)
for nm,s in (('Basecolor',6),('Normal',8),('SRMF',8)):
    im=Image.open(P+f'Head_{nm}.png').convert('RGBA'); a=np.asarray(im).astype(float); b=a.copy()
    src=a.copy(); pre=nd.gaussian_filter(a,(10,10,0)) if nm!='Basecolor' else a      # maps full of grain: fill from their slow shading
    r=fill(np.where(M[y0:,:,None],0,(nd.gaussian_filter(a*W[...,None],(10,10,0))/np.maximum(nd.gaussian_filter(W,10),1e-3)[...,None] if nm!='Basecolor' else a)[y0:]),W[y0:])+grain(a,s)*soft[y0:]
    b[y0:]=np.where(M[y0:,:,None],r,a[y0:]); b[...,3]=a[...,3] if nm=='Basecolor' else np.where(M,np.median(a[y0:,:,3][~M[y0:]]),a[...,3])
    Image.fromarray(np.clip(b,0,255).round().astype('u1')).save(D+f'Head_{nm}.png',optimize=True)
