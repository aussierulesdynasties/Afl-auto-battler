"""blender -b -P folds_drape.py -- DUMP CLUB LOOSE TWIST SLUMP BEND SIDE OUT.npz : drapes a slightly loose guernsey over the body and saves
its points beside the smooth ones. DUMP: dump_body.gd's folder (run with "done"). LOOSE: how much bigger than the smooth cloth (0.02 = 2%).
TWIST, SIDE: degrees his waist turns and leans under his shoulders. SLUMP: metres his waist comes up. BEND: how stiff the cloth is."""
import bpy,sys,numpy as np,json,math,time
D,CLUB,LOOSE,TWIST,SLUMP,BEND,SIDE,OUT=sys.argv[sys.argv.index('--')+1:]; SLUMP=float(SLUMP); BEND=float(BEND); SIDE=math.radians(float(SIDE)); LOOSE=float(LOOSE); TWIST=math.radians(float(TWIST))
bpy.ops.wm.read_factory_settings(use_empty=True)
def load(tag):
    m=json.load(open(f'{D}/{tag}.json')); raw=open(f'{D}/{tag}.bin','rb').read()
    s=[x for x in m['surfaces'] if 'guernsey' in x['name']][0]; ch={int(t):(int(p),int(n)) for t,p,n in s['chans']}
    g=lambda t,ty,k: np.frombuffer(raw,ty,ch[t][1]//4,ch[t][0]).reshape(-1,k)
    return g(0,'f4',3).copy(),g(4,'f4',2).copy(),1-g(5,'f4',2)[:,1],g(12,'i4',3).copy()
cv,cuv,cz,ci=load(CLUB+'_cut'); dv,duv,dz,di=load(CLUB+'_done'); n=len(cv); di=di[(di<n).all(1)]; print('cut',n,'done',len(dv),len(di))
def B(v): return np.c_[v[:,0],-v[:,2],v[:,1]]   # game y up -> blender z up
def G(v): return np.c_[v[:,0],v[:,2],-v[:,1]]
def turn(v):
    """the waist turned under the shoulders and the body slumped a little"""
    k=np.clip((1.36-v[:,1])/.34,0,1); k=k*k*(3-2*k); a=TWIST*k; c,s=np.cos(a),np.sin(a); x,y,z=c*v[:,0]+s*v[:,2],v[:,1]+SLUMP*k,-s*v[:,0]+c*v[:,2]; b=SIDE*k; cb,sb=np.cos(b),np.sin(b); return np.c_[cb*x-sb*(y-1.36),1.36+sb*x+cb*(y-1.36),z]
from math import pi
NA,Y0,Y1,STEP=132,.86,1.44,.0075; YS=np.arange(Y1,Y0,-STEP); NR=len(YS); TH=np.arange(NA)*2*pi/NA
def blur(a,s,ax,wrap):
    r=int(3*s)+1; k=np.exp(-.5*(np.arange(-r,r+1)/s)**2); k/=k.sum(); p=[(0,0),(0,0)]; p[ax]=(r,r); a=np.pad(a,p,mode='wrap' if wrap else 'edge'); return np.apply_along_axis(lambda x: np.convolve(x,k,'valid'),ax,a)
def tube(v,i):
    """how far out the cloth is round the body at every height, evened out"""
    rng=np.random.default_rng(1); w=rng.dirichlet((1,1,1),60); p=np.einsum('kc,fcx->fkx',w,v[i]).reshape(-1,3)
    a=np.round((np.arctan2(p[:,0],p[:,2]-MID)%(2*pi))/(2*pi/NA)).astype(int)%NA; r=np.hypot(p[:,0],p[:,2]-MID); y=np.round((Y1-p[:,1])/STEP).astype(int); ok=(y>=0)&(y<NR)
    R=np.zeros((NR,NA)); np.maximum.at(R,(y[ok],a[ok]),r[ok]); W=(R>0).astype(float); num=blur(blur(R,1.5,0,False),1.6,1,True); den=blur(blur(W,1.5,0,False),1.6,1,True); return blur(blur(num/np.maximum(den,1e-6),3,0,False),2.4,1,True)
MID=float(cv[(cv[:,1]>1.0)&(cv[:,1]<1.4),2].min()+cv[(cv[:,1]>1.0)&(cv[:,1]<1.4),2].max())/2
def grid(R): return np.stack([np.sin(TH)[None]*R,np.repeat(YS[:,None],NA,1),MID+np.cos(TH)[None]*R],-1).reshape(-1,3)
q=np.arange(NR*NA).reshape(NR,NA); e=np.roll(q,-1,1); QUADS=np.stack([q[:-1],q[1:],e[1:],e[:-1]],-1).reshape(-1,4)
def obj(name,v,f):
    me=bpy.data.meshes.new(name); me.from_pydata(v.tolist(),[],f.tolist()); me.update(); o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o); return o
RB=tube(cv,ci); RC=np.maximum(tube(dv,di),RB)
for R in (RB,RC):
    for k in np.where(YS<1.04)[0]: R[k]=np.maximum(R[k],R[k-1]*.999)
print('waist',RB[NR//2].min().round(3),RB[NR//2].max().round(3),'cloth out by',(RC-RB).max().round(3))
bv=grid(RB-.004); body=obj('body',B(bv),QUADS); base=grid(RC+.001); cloth=obj('cloth',B(base),QUADS); print('cloth points',len(base))
FR=80
for o,w in ((body,bv),):
    o.shape_key_add(name='rest'); k=o.shape_key_add(name='turn')
    for p,q in zip(k.data,B(turn(w))): p.co=q
    k.value=0; k.keyframe_insert('value',frame=1); k.value=1; k.keyframe_insert('value',frame=30)
body.modifiers.new('c','COLLISION'); body.collision.thickness_outer=.002; body.collision.cloth_friction=12; body.collision.use_culling=False
g=cloth.vertex_groups.new(name='pin'); y=base[:,1]
for i in np.where(y>1.40)[0]: g.add([int(i)],float(np.clip((y[i]-1.40)/.03,0,1)),'REPLACE')
m=cloth.modifiers.new('cloth','CLOTH'); s=m.settings
s.quality=10; s.mass=.16; s.air_damping=1.5; s.tension_stiffness=25; s.compression_stiffness=25; s.shear_stiffness=6; s.bending_stiffness=BEND; s.tension_damping=8; s.compression_damping=8; s.bending_damping=.5
s.vertex_group_mass='pin'; s.shrink_min=0; s.shrink_max=-LOOSE
g2=cloth.vertex_groups.new(name='loose'); s.vertex_group_shrink='loose'
for i in range(len(y)): g2.add([int(i)],float(np.clip((1.41-y[i])/.20,0,1)),'REPLACE')
c=m.collision_settings; c.use_collision=True; c.distance_min=.002; c.collision_quality=4; c.use_self_collision=False
m.point_cache.frame_start=1; m.point_cache.frame_end=FR
sc=bpy.context.scene; sc.frame_start=1; sc.frame_end=FR; sc.gravity=(0,0,-9.81); t=time.time()
for fr in range(1,FR+1):
    sc.frame_set(fr); dg=bpy.context.evaluated_depsgraph_get(); e=cloth.evaluated_get(dg)
    if fr%10==0: q=G(np.array([p.co[:] for p in e.data.vertices])); print(fr,'moved',np.abs(q-turn(base)).max().round(3),'mean',np.linalg.norm(q-turn(base),axis=1).mean().round(4),round(time.time()-t,1),'s',flush=True)
faces=np.array([p.vertices[:] for p in cloth.data.polygons])
np.savez(OUT,mid=MID,shape=(NR,NA),base=base,turned=turn(base),sim=q,faces=faces)
print('SIM done')
