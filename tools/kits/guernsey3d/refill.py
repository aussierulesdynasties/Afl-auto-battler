# python refill.py IN_ATLAS OUT_ATLAS CODE... (after fillcell.py and the club fixes; run in the work folder W).
# Refill each picture club's front/back outside the photo outline, at atlas size (1024), keeping every pixel
# inside the photo as it is (later club fixes made on the atlas survive).
# Outside the photo:  above the photo's top in its column -> that column's top colour carried up (shoulders);
#   else beside the photo in its row -> that row's edge colour carried sideways (sides, armholes);
#   else below the photo's bottom in its column -> carried down (under the hem); else nearest photo pixel.
import numpy as np, cv2, sys
from PIL import Image
from scipy import ndimage
Image.MAX_IMAGE_PIXELS=None
W='C:/kt/guernsey3d_work/'
CELLS=dict(ADE=0,BRL=1,CAR=2,COL=3,ESS=4,FRE=5,GEE=6,GCS=7,GWS=8,HAW=9,MEL=10,NTH=11,PAD=12,RIC=13,STK=14,SYD=15,CANB=16,TAS=17,WCE=18,WBD=19)
IN=2   # take the edge colour this many pixels inside the photo (clear of any blended edge pixel)
def photo_mask(code, side, N=1024):
    a=np.array(Image.open(f'{W}design_{code}_{side}.png'))[...,3]>250
    a=cv2.erode(a.astype(np.uint8),np.ones((11,11),np.uint8))
    m=cv2.resize(a.astype(np.float32),(N,N),interpolation=cv2.INTER_AREA)>0.999
    return m
def refill(pic, m, keep_top=False):
    N=pic.shape[0]; out=pic.copy(); done=m.copy()
    rows=m.any(1); cols=m.any(0)
    wid=np.array([ (np.nonzero(r)[0][-1]-np.nonzero(r)[0][0]) if r.any() else 0 for r in m])
    wide=wid>=0.7*np.median(wid[wid>0])   # narrow rows (hem curve tips) are left to the columns
    body=np.nonzero(wid>=0.9*np.median(wid[wid>0]))[0]; ytop,ybot=body[0],body[-1]
    # columns carry up only from the shoulder line (top above the body's full-width rows) and down only from the hem
    # (bottom below them); a side column touching the photo only at mid-body carries nothing
    # 1 up the columns
    for x in np.nonzero(cols)[0]:
        ys=np.nonzero(m[:,x])[0]; t=ys[0]; src=min(t+IN,ys[-1])
        if t>=ytop: continue
        if not m[src,x]: src=t
        if not keep_top: out[:t,x]=pic[src,x]
        done[:t,x]=True
    # 2 along the rows (only pixels not yet filled)
    for y in np.nonzero(rows&wide)[0]:
        xs=np.nonzero(m[y])[0]; l,r=xs[0],xs[-1]
        sl=l+IN if m[y,min(l+IN,N-1)] else l; sr=r-IN if m[y,max(r-IN,0)] else r
        L=~done[y,:l]; out[y,:l][L]=pic[y,sl]; done[y,:l]|=L
        R=~done[y,r+1:]; out[y,r+1:][R]=pic[y,sr]; done[y,r+1:]|=R
    # 3 down the columns
    for x in np.nonzero(cols)[0]:
        ys=np.nonzero(m[:,x])[0]; b=ys[-1]; src=max(b-IN,ys[0])
        if b<=ybot: continue
        if not m[src,x]: src=b
        D=~done[b+1:,x]; out[b+1:,x][D]=pic[src,x]; done[b+1:,x]|=D
    # 4 the rest: nearest photo pixel
    if (~done).any():
        _,(iy,ix)=ndimage.distance_transform_edt(~m,return_indices=True)
        out[~done]=pic[iy,ix][~done]
    return out
if __name__=='__main__':
    src,dst=sys.argv[1],sys.argv[2]; clubs=sys.argv[3:]
    at=np.array(Image.open(src).convert('RGB')); c=1024
    for code in clubs:
        k=CELLS[code]
        for j,side in enumerate(('front','back')):
            y0=(k//4)*c; x0=((k%4)*2+j)*c
            pic=at[y0:y0+c,x0:x0+c]
            if code=='COL' and side=='front':   # 3-px white notch at the collar tip (the fleck's source)
                p=pic[140:156,436:450]; p[p.mean(2)>128]=pic[160,440]
            m=photo_mask(code,side)
            if code=='WBD' and side=='back':    # back bands at the front's rows (red, blue gap, white), as the photos show
                F=at[y0:y0+c,x0-c:x0]; rr=slice(380,611)
                band=np.repeat(F[rr,512][:,None],c,1); sel=m[rr]
                pic[rr][sel]=band[sel]
            if code=='WCE' and side=='back':    # gold sliver by the right armhole: the front's lining seen through the
                from scipy import ndimage as nd  # armhole in the back photo, not part of the back
                g=(pic[...,0]>180)&(pic[...,2]<140); lab,n=nd.label(g)
                for i,sl in enumerate(nd.find_objects(lab),1):
                    if sl[1].start>650 and sl[0].stop<400: pic[cv2.dilate((lab==i).astype(np.uint8),np.ones((7,7),np.uint8))>0]=pic[300,600]; print('WCE sliver',sl)
            # West Coast's gold straps run on a slant over the shoulder: the old fill already carries them on at
            # their angle, so their tops are kept rather than carried straight up
            at[y0:y0+c,x0:x0+c]=refill(pic,m,keep_top=(code=='WCE'))
            print(code,side,'outside px',(~m).sum())
    Image.fromarray(at).save(dst)
