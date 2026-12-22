"""folds_bake.py OUT.png DRAPE.npz:share ... : the folds of the draped cloth (folds_drape.py) as slopes round the body.
across: the angle round the body from the front's middle, towards his left; down: height from TOP to LOW metres. red: slope across, green: slope up, 0.5 flat, SLOPE at 0 and 1."""
import sys,numpy as np
from PIL import Image
from scipy import ndimage as nd
TOP,LOW,SLOPE,W,H=1.44,.86,.8,512,256
STEEP=.16   # no fold much steeper: past this the creases under the number went black and read as smudges
tot=None; LIMIT=.009
for a in sys.argv[2:]:
    f,k=a.rsplit(':',1); d=np.load(f); nr,na=d['shape']; B=d['turned'].reshape(nr,na,3); C=d['sim'].reshape(nr,na,3)
    n=np.cross(np.roll(B,-1,1)-np.roll(B,1,1),np.gradient(B,axis=0)); n/=np.linalg.norm(n,axis=2)[...,None]; out=B-B.mean(1)[:,None]; n*=np.sign((n*out).sum(2).mean())
    h=((C-B)*n).sum(2); g=lambda x,s: nd.gaussian_filter(x,s,mode=('nearest','wrap'))
    step=.0075; h=g(h,.009/step)-g(h,.055/step); print(f,'fold height mm',(h.std()*1000).round(2),(abs(h).max()*1000).round(1)); tot=h*float(k)+(0 if tot is None else tot); ring=np.linalg.norm(np.roll(B,-1,1)-B,axis=2)
y=np.arange(nr)*.0075; fade=np.clip((y-.015)/.12,0,1)*np.clip((y[-1]-y-.01)/.05,0,1); fade=fade*fade*(3-2*fade); tot=np.tanh(tot/LIMIT)*LIMIT*fade[:,None]
sx=(np.roll(tot,-1,1)-np.roll(tot,1,1))/(ring+np.roll(ring,1,1)); sy=-np.gradient(tot,axis=0)/.0075
print('slope rms',sx.std().round(3),sy.std().round(3),'max',abs(sx).max().round(2),abs(sy).max().round(2))
rows=(np.arange(H)+.5)/H*(TOP-LOW)/.0075; cols=((np.arange(W)+.5)/W)*na
R,Cc=np.meshgrid(rows,cols,indexing='ij'); soft=lambda a: a/np.sqrt(1+(a/STEEP)**2); sx,sy=soft(sx),soft(sy); s=lambda a: nd.map_coordinates(np.c_[a,a[:,:2]],[np.clip(R,0,nr-1),Cc],order=1)
# The front low down hangs flat: folds there gathered round the groin at a run.
e=lambda x: np.clip(x,0,1)**2*(3-2*np.clip(x,0,1)); u=(np.arange(W)+.5)/W; u=np.minimum(u,1-u)*360; v=(np.arange(H)+.5)/H; calm=1-.85*e((75-u)/35)[None]*e((v-.35)/.25)[:,None]
im=np.stack([.5+s(sx)*calm/2/SLOPE,.5+s(sy)*calm/2/SLOPE,np.full((H,W),.5)],-1); Image.fromarray((np.clip(im,0,1)*255).round().astype('u1')).save(sys.argv[1]); 
