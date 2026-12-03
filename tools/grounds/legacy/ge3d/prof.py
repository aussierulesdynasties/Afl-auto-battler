# prof.py NAME : per-10-deg profile of GE 3D heights above the turf (median within 50 m of centre)
import json,sys,math,numpy as np
r=json.load(open(sys.argv[1]+'/r.json')); ok=[x for x in r if x[4] is not None]
X=np.array([[x[0],x[1],1] for x in ok]);la=np.linalg.lstsq(X,[x[2] for x in ok],rcond=None)[0];lo=np.linalg.lstsq(X,[x[3] for x in ok],rcond=None)[0]
c=(np.dot([640,500,1],la),np.dot([640,500,1],lo))
def xy(a,b):return ((b-c[1])*111320*math.cos(math.radians(c[0])),(a-c[0])*110950)
near=[x[4] for x in ok if math.hypot(*xy(x[2],x[3]))<62]
turf=np.median(near) if near else np.percentile([x[4] for x in ok],10)
print(sys.argv[1],'turf reads',turf,'m; unread',sum(x[4] is None for x in r),'of',len(r))
by={}
for x in ok:
    e,n=xy(x[2],x[3]);b=round(math.degrees(math.atan2(n,e))/10)*10%360;by.setdefault(b,[]).append((math.hypot(e,n),x[4]-turf))
for b in sorted(by):
    p=sorted(by[b]); print('%3d'%b,' '.join('%d'%h for d,h in p[::2]),'| max %d at %.0f m'%(max(h for d,h in p),max(p,key=lambda q:q[1])[0]))
