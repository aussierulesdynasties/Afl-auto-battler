"""env_data.py OSM_DIR AERIAL_WIDE AERIAL_EAST BOXES.json P1.glb OUT.npz : the places env.py builds on, read off the map and the aerial (looked at and measured, no pixel kept)"""
import sys, json, math, glob, numpy as np, cv2
from pathlib import Path; sys.path[:0]=[str(Path(__file__).resolve().parent),str(Path(__file__).resolve().parents[1])]
from osmread import *; from glbkit import Kit; from scipy.spatial import cKDTree
rng=np.random.default_rng(7); o={}
# tree cover, 5 m a cell, round (350, 1050)
mid=(350.,1050.); half=2750.; n=1100; cov=np.zeros((n,n),'f4'); seen=np.zeros((n,n),'u1'); hi=[]
for f,(cx,cz,h) in (('sky/aer_wide.png',(0,0,1700)),('sky/aer_east.png',(900,2300,1500))):
    im=cv2.imread(f); l=cv2.cvtColor(im.astype('f4')/255,cv2.COLOR_BGR2Lab); g=((l[...,1]<-1)&(l[...,2]>.5)&(l[...,0]<47))|((l[...,0]<27)&(l[...,1]<-2)&(l[...,2]>-2))
    wet=cv2.morphologyEx(((l[...,2]<1.5)&(l[...,1]<1)&(l[...,0]<42)&(np.sqrt(np.maximum(cv2.blur(l[...,0]**2,(9,9))-cv2.blur(l[...,0],(9,9))**2,0))<2.2)).astype('u1'),cv2.MORPH_OPEN,np.ones((7,7)))>0; g=(g&~wet).astype('f4'); s=im.shape[1]/2/h; w=int(round(5*s)); c=cv2.blur(g,(w*3|1,w*3|1))
    u=(np.arange(n)+.5)*5-half; X,Z=u[None]+mid[0],u[:,None]+mid[1]; i=((Z-cz+h)*s).astype(int); j=((X-cx+h)*s).astype(int); I,J=np.broadcast_arrays(i,j); ok=(I>=0)&(J>=0)&(I<im.shape[0])&(J<im.shape[1]); v=np.where(ok,c[I.clip(0,im.shape[0]-1),J.clip(0,im.shape[1]-1)],0); cov=np.where(ok,v,cov); seen|=ok.astype('u1')
o['cover']=(cov*255).astype('u1'); o['seen']=seen; o['cover_half']=half; o['cover_mid']=mid
# houses past the near land
H=[]
for i,(nn,t) in W.items():
    if 'building' not in t: continue
    q=np.array(P(nn),'f4')
    if len(q)<4: continue
    (cx,cz),(w,d),a=cv2.minAreaRect(q)
    if max(abs(cx),abs(cz))<1512 or w*d<28 or min(w,d)<3.5: continue
    A=w*d; h=O.height(t); b=t.get('building'); fill=cv2.contourArea(q)/A
    if h is None: h=2.8 if b in('garage','shed','garages','roof') or A<45 else 6.2 if b in('house','detached','residential','terrace','semidetached_house') or A<330 else 13. if b=='apartments' else 9.
    if fill<.72: k_=math.sqrt(fill/.9); w*=k_; d*=k_
    H.append((cx,cz,w,d,math.radians(a),min(h,60),float('Gerard' in t.get('name',''))))
# the same roof mapped twice, or parts over each other: keep the bigger
H=np.array(sorted(H,key=lambda r:-r[2]*r[3])); T=cKDTree(H[:,:2]); drop=set()
for i in range(len(H)):
    if i in drop: continue
    for j in T.query_ball_point(H[i,:2],6):
        if j>i and np.hypot(*(H[i,:2]-H[j,:2]))<min(H[i,2],H[i,3])/2+1: drop.add(j)
H=np.delete(H,sorted(drop),0); k=Kit(sys.argv[5]); from gh import Land; LD=Land(k)
def seen_(x,z,top):      # not behind a ridge from the stadium's roof, the air cameras or the two photos' places
    y=LD(x,z)+top; ok=np.zeros(len(x),bool)
    for e in ((0,60,0),(142.4,150,262.3),(-141,150,-262.7),(-189.3,124.3,-1442.8),(-319.8,79,-799.6)):
        f=np.linspace(.12,.985,70)[:,None]; g=LD(e[0]+(x-e[0])*f,e[2]+(z-e[2])*f); ok|=~((np.nan_to_num(g,nan=-9)>e[1]+(y-e[1])*f+1.).any(0))
    return ok
v=seen_(H[:,0],H[:,1],H[:,5]+4); print('houses in sight',v.sum(),'of',len(v)); H=H[v]; o['houses']=H; print('houses',len(H))
# trees
walls=np.concatenate([p.V[p.keep].reshape(-1,3)[:,[0,2]] for p in k.prims if p.node.startswith(('bg_bld_house','bg_bld_block','bg_clad','bg_roads','bg_carparks','bg_rail_bed','bg_bridges'))]); walls=np.unique(walls.round(0),axis=0)
hc=np.concatenate([H[:,:2]]+[np.stack([H[:,0]+(su*H[:,2]/2)*np.cos(H[:,4])-(sv*H[:,3]/2)*np.sin(H[:,4]),H[:,1]+(su*H[:,2]/2)*np.sin(H[:,4])+(sv*H[:,3]/2)*np.cos(H[:,4])],1) for su in(-1,0,1) for sv in(-1,0,1)]); K=cKDTree(np.concatenate([walls,hc])); near=np.fromfile('sky/orig/backdrop_trees.bin','<f4').reshape(-1,6)[:,[0,2]]; KN=cKDTree(near)
sp=13.5; u=np.arange(-1700,2400,sp); v=np.arange(-1700,3800,sp); X,Z=np.meshgrid(u,v); X=X.ravel()+rng.uniform(-.4,.4,X.size)*sp; Z=Z.ravel()+rng.uniform(-.4,.4,Z.size)*sp
c=cov[((Z-mid[1]+half)/5).astype(int),((X-mid[0]+half)/5).astype(int)]; r=np.hypot(X,Z); west=(X<150)&(Z<1500)&(r>900); i=(c>rng.uniform(.12,.45,len(c)))&(r>420)&(~west|(rng.random(len(c))<.45)); wf=np.where(west,1.4,1.)[i]; X,Z,c,r=X[i],Z[i],c[i],r[i]; R=sp*(.5+.24*c)*rng.uniform(.85,1.15,len(c))*wf; d=K.query(np.stack([X,Z],1))[0]; R=np.minimum(R,np.maximum(d*1.25,2.6)); i=(d>2.4)&(KN.query(np.stack([X,Z],1))[0]>R+4)
X,Z,c,R,r=X[i],Z[i],c[i],R[i],r[i]; v=seen_(X,Z,R*1.2); print('trees in sight',v.sum(),'of',len(v)); X,Z,c,R,r=X[v],Z[v],c[v],R[v],r[v]; print('trees',len(X),'x>0,z>1500:',((X>0)&(Z>1500)).sum()); o['trees']=np.stack([X,Z,R,(c<.8).astype(float)],1)
# log rows: read off the aerial blown up (4.412 px a metre, left picture from (40, 60), right picture from (40, 339.9))
LE='507,108,532,258 540,108,578,258 462,240,512,398 530,262,560,395 572,262,604,412 610,335,618,370 390,195,440,405 292,335,303,395 325,370,335,435 235,410,248,500 262,420,280,495 310,400,322,465 95,665,92,740 140,622,170,815,30 115,750,145,830 200,588,215,705,24 190,730,215,825 235,645,262,790 270,560,312,700 295,550,340,755 325,545,360,750 350,560,385,765 285,730,290,780 400,685,405,740 460,505,495,740 487,500,525,735 515,490,545,730 545,475,570,720 575,465,600,700 605,465,630,700 690,575,700,620 100,905,135,1060 135,1000,165,1120 135,945,150,1020 200,950,230,1100 235,945,255,1095 270,855,295,985 305,860,320,940,28 325,945,345,1075,28 355,870,390,1040 400,850,415,915 470,900,485,1040 520,845,545,915 550,800,565,850 575,795,590,840'
RI='1265,-60,1275,100,28 1300,-70,1330,90 1335,-70,1360,85 1390,-50,1410,70 1455,-60,1470,65 1530,-75,1550,55 1265,125,1290,305 1285,120,1305,250 1335,115,1365,210,36 1415,80,1445,290 1440,75,1475,280 1475,70,1505,265 1520,130,1530,200 1570,45,1610,230 1240,385,1255,545 1270,460,1280,500 1310,410,1355,645 1365,480,1380,600 1400,370,1450,630 1525,440,1535,520 1555,500,1565,560 1580,420,1600,550 1620,430,1630,500 1635,350,1670,580 1690,370,1700,450 1720,380,1730,450 1300,700,1335,925 1335,700,1370,945 1365,695,1400,940 1400,690,1435,940 1435,690,1465,930 1590,650,1620,860,16 1350,1040,1352,1125 1370,1000,1410,1195 1400,995,1440,1190 1440,1000,1470,1175 1470,1000,1495,1115 1545,1070,1550,1150 1610,940,1650,1145,30 1690,935,1718,1105 1722,935,1755,1130 1770,965,1790,1125 1800,1000,1812,1120 1820,885,1850,1085 1850,875,1890,1105 1885,875,1920,1100 1905,930,1945,1100 1970,1000,1985,1090'
L=[]
for S,(ox,oz,u0) in ((LE,(40,60,0)),(RI,(40,339.9,1015))):
    for q in S.split():
        q=[float(x) for x in q.split(',')]; w=q[4] if len(q)>4 else 21; L.append(((q[0]-u0)/4.412+ox,q[1]/4.412+oz,(q[2]-u0)/4.412+ox,q[3]/4.412+oz,w/4.412))
o['logs']=np.array(L)
# containers
A=math.radians(10.2); ex=np.array([math.cos(A),-math.sin(A)]); ez=np.array([math.sin(A),math.cos(A)]); O0=np.array([-60.,600.]); bx=[]
for x,z,c,t,area in json.load(open(sys.argv[4])):
    if sum(c)<330 and max(c)<130: continue          # a shadow, not a box
    bx.append([x,z,*c,t,area])
for q in range(20): p=O0+(215+q*11.5)/4.5*ex+264/4.5*ez; bx.append([*p,232,232,228,0,60])
for q in range(2): p=O0+(552+q*12)/4.5*ex+525/4.5*ez; bx.append([*p,205,85,65,0,70])
for q in range(6): p=O0+(492+q*12)/4.5*ex+840/4.5*ez; bx.append([*p,236,236,232,0,210])
keep=[]; hwT=lambda t:(1.2,6) if t<.5 else (6,1.2)
for b in sorted(bx,key=lambda b:-b[6]):
    p=np.array(b[:2])-O0; u=np.array([p@ex,p@ez]); h=np.array(hwT(b[5]))
    if all((abs(u-q[0])>=(h+q[1]-.35)).any() for q in keep): keep.append((u,h,b))
B=[]
for u,h,b in keep:
    a=b[6]; hi=int(rng.choice([4,5]) if a>250 else rng.choice([3,4]) if a>120 else rng.choice([2,3]) if a>65 else rng.choice([1,2])); hi=min(hi,2) if b[1]<740 and sum(b[2:5])>640 and a<120 else hi; B.append([*b[:6],hi])
o['boxes']=np.array(B); print('stacks',len(B))
# the quay
q=np.array(P(W['258621226'][0])); i=np.flatnonzero(np.hypot(q[:,0]-344,q[:,1]-802)<1.5)[0]; j=np.flatnonzero(np.hypot(q[:,0]-5,q[:,1]+870)<1.5)[0]; q=q[i:j+1]; r=[q[0]]
for a,b in zip(q[:-1],q[1:]): n=max(1,int(np.hypot(*(b-a))/20)); r+=[a+(b-a)*(s+1)/n for s in range(n)]
o['quay']=np.array(r)[::-1]; o['quay_line']=q[::-1]; print('quay',len(r))
o['cranes']=np.array([(236.,311.,A),(256.,408.,A)]); M=[(x,z) for x,z,t in N.values() if t.get('man_made')=='mast' and t.get('tower:type')=='lighting' and -60<x<350 and 200<z<900]; o['masts']=np.array(M)
def rect(cx,cz):
    b=None
    for nn,t in W.values():
        if 'building' in t:
            q=np.array(P(nn),'f4')
            if len(q)>3 and cv2.pointPolygonTest(q.reshape(-1,1,2),(float(cx),float(cz)),False)>0: r=cv2.minAreaRect(q); b=r if b is None or r[1][0]*r[1][1]>b[1][0]*b[1][1] else b
    q=cv2.boxPoints(b); return q if np.hypot(*(q[1]-q[0]))>np.hypot(*(q[2]-q[1])) else np.roll(q,-1,0)
for n_,c,e,rise,wall,roof in (('CREAM',(10,-180),7.6,3.2,(226,208,180),(226,216,198)),('MAIN',(-92,-195),9.4,3.6,(38,112,186),(222,221,214)),('NORTH',(-85,-355),7.8,3.6,(224,224,220),(226,226,220)),('GREY',(-30,-500),9.0,3.4,(178,180,180),(168,171,173)),('WHARF',(98,-300),9.0,3.6,(214,214,210),(218,218,212)),('SMALL',(-94,-80),7.4,.8,(38,112,186),(206,208,206))):
    q=rect(*c); print(n_,q.round(0).tolist()); o['shed_'+n_]=np.array([q[:,0].min()-2,q[:,0].max()+2,q[:,1].min()-2,q[:,1].max()+2,e,rise,0,0,*q.ravel()]); o['shedcol_'+n_]=np.array(wall+roof,float)
np.savez_compressed(sys.argv[6],**o)
