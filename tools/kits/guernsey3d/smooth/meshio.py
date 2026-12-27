"""Reads the bodies dump_body.gd writes. The work folder is the environment's KIT_WORK: dump/ (from dump_body.gd), new/ (the new
cuts, from armhole.py, for write_cut.gd), ref/ (the shop photos, CODE_front.png and CODE_back.png)."""
import os
import json, numpy as np
WORK=os.environ.get('KIT_WORK','.').rstrip('/\\')+'/'
D=WORK+'dump/'
T={0:('v','f4',3),1:('n','f4',3),2:('t','f4',4),3:('col','f4',4),4:('uv','f4',2),5:('uv2','f4',2),6:('c0','f4',None),7:('c1','f4',None),8:('c2','f4',None),9:('c3','f4',None),10:('bones','i4',None),11:('w','f4',None),12:('idx','i4',3)}
def load(tag,d=D):
    m=json.load(open(d+tag+'.json')); raw=open(d+tag+'.bin','rb').read(); out={}
    for s in m['surfaces']:
        o={}
        for t,p,n in s['chans']:
            nm,dt,k=T[int(t)]; a=np.frombuffer(raw,dt,int(n)//4,int(p))
            if k is None: k=a.size//int(s['n'])
            o[nm]=a.reshape(-1,k)
        o['shapes']=[np.frombuffer(raw,'f4',int(n)//4,int(p)).reshape(-1,3) for p,n in s['shapes']]
        o['format']=s['format']; out[s['name']]=o
    return m,out
def weld(v):
    k=np.round(v*1e5).astype(np.int64); u,inv=np.unique(k,axis=0,return_inverse=True); inv=inv.ravel()
    p=np.zeros((len(u),3)); p[inv]=v; return p,inv
def loops(tri):
    e=np.sort(np.concatenate([tri[:,[0,1]],tri[:,[1,2]],tri[:,[2,0]]]),1)
    u,c=np.unique(e,axis=0,return_counts=True); b=u[c==1]; nb={}
    for a,d in b: nb.setdefault(a,[]).append(d); nb.setdefault(d,[]).append(a)
    seen=set(); L=[]
    for s in nb:
        if s in seen: continue
        l=[s]; seen.add(s); cur=s
        while True:
            n=[x for x in nb[cur] if x not in seen]
            if not n: break
            cur=n[0]; seen.add(cur); l.append(cur)
        L.append(l)
    return L
