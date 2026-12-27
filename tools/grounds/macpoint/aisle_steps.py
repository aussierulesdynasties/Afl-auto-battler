"""aisle_steps.py GLB_IN SEATS.bin GLB_OUT : real aisle stairs for Macquarie Point Stadium.
The aisles were the bare row treads, half a metre a step. Each now has a half step against every riser, 1.3 m wide in the middle of the aisle, with a pale edge strip on every step.
Everything is read off the model itself: the aisles are the gaps in the seat rows, the treads are measured by rays. NP (trimesh + embreex)."""
import sys,os,numpy as np,trimesh
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'))
from glbkit import Kit
gi,sb,go=sys.argv[1:4]; k=Kit(gi)
S=np.fromfile(sb,'<f4').reshape(-1,12).astype(float); O=S[:,[3,7,11]]
# rows: the same height
Y=O[:,1].round(2); aisles={}
for y in np.unique(Y):
    p=O[Y==y]; a=np.arctan2(p[:,2],p[:,0]); o=np.argsort(a); p=p[o]; q=np.roll(p,-1,0); d=np.linalg.norm(q-p,axis=1)
    for i in np.flatnonzero((d>1.6)&(d<4.5)):
        m=(p[i]+q[i])/2; t=q[i]-p[i]; aisles.setdefault('hi' if y>11.5 else 'lo',[]).append(np.r_[m,t/np.linalg.norm(t)])
walk=[p for p in k.parts if p.mat in('conc_tread','conc_wall') and p.node=='stands'] if hasattr(k,'parts') else k.find('stands','conc_tread')
V=np.concatenate([p.V[p.keep] for p in walk]); R=trimesh.ray.ray_pyembree.RayMeshIntersector(trimesh.Trimesh(V.reshape(-1,3),np.arange(len(V)*3).reshape(-1,3),process=False))
k.paint('step_edge',(206,203,190),.8,0.); W=.65; n=0; q4=[]; e4=[]; lines=0
for tier,A in aisles.items():
    A=np.array(A); used=np.zeros(len(A),bool); od=np.argsort(A[:,1])
    for i in od:
        if used[i]: continue
        ch=[i]; used[i]=True
        while True:      # climb: the next row's gap lies straight out from this one
            c=A[ch[-1]]; r=np.array([c[0],c[2]]); d=np.linalg.norm(A[:,[0,2]]-r,axis=1); up=A[:,1]-c[1]
            j=np.flatnonzero((~used)&(up>.1)&(up<.9)&(d<1.6))
            if not len(j): break
            j=j[np.argmin(d[j])]; ch.append(j); used[j]=True
        if len(ch)<4: continue
        P=A[ch][:,[0,2]]; c0=P.mean(0); u=np.linalg.svd(P-c0)[2][0]; u=u if u@c0>0 else -u; w=np.array([-u[1],u[0]]); s=(P-c0)@u; lines+=1
        g=np.arange(s.min()-1.2,s.max()+1.2,.02); X=c0+np.outer(g,u); top=A[ch][:,1].max()+3
        h=np.full(len(g),np.nan); loc,ir,_=R.intersects_location(np.c_[X[:,0],np.full(len(g),top),X[:,1]],np.tile([0,-1.,0],(len(g),1)),multiple_hits=False); h[ir]=loc[:,1]
        e=[i_ for i_ in range(1,len(g)) if .12<h[i_]-h[i_-1]<1.0]                                # risers
        for a_,i_ in enumerate(e):
            lo,hi=h[i_-1],h[i_]; prev=g[e[a_-1]] if a_ else g[i_]-.8; dep=min(.42,(g[i_]-prev)*.5); g0=g[i_]-dep; m=(lo+hi)/2
            c=lambda t_,y_,s_: np.array([c0[0]+u[0]*t_+w[0]*s_*W,y_,c0[1]+u[1]*t_+w[1]*s_*W])
            g1=g[i_]+.01
            f=[(c(g0,m,-1),c(g0,m,1),c(g1,m,1),c(g1,m,-1)),(c(g0,lo,-1),c(g0,lo,1),c(g0,m,1),c(g0,m,-1)),(c(g0,lo,-1),c(g0,m,-1),c(g1,m,-1),c(g1,lo,-1)),(c(g0,lo,1),c(g1,lo,1),c(g1,m,1),c(g0,m,1))]
            for z,want in zip(f,((0,1,0),(-u[0],0,-u[1]),(-w[0],0,-w[1]),(w[0],0,w[1]))):
                z=list(z); nn=np.cross(z[1]-z[0],z[2]-z[0]); z=z if nn@np.array(want)>0 else z[::-1]; q4.append(z)
            for y_,t0 in((m,g0),(hi,g1)):
                z=[c(t0-.004,y_+.006,-1),c(t0-.004,y_+.006,1),c(t0+.05,y_+.006,1),c(t0+.05,y_+.006,-1)]; nn=np.cross(z[1]-z[0],z[2]-z[0]); e4.append(z if nn[1]>0 else z[::-1])
            n+=1
q4=np.array(q4); e4=np.array(e4); tri=lambda q:np.concatenate([q[:,[0,1,2]],q[:,[0,2,3]]])
def uv(T,Q):      # the plain middle of the tread picture: never across its dark joint line
    c=np.r_[Q,Q].mean(1)[:,None]; r=np.hypot(T[...,0],T[...,2])-np.hypot(c[...,0],c[...,2]); return np.stack([(T[...,0]-T[...,2])*.37,.5+(T[...,1]-c[...,1]+r)*.5],-1)
T1=tri(q4); k.add('conc_tread',T1,uv(T1,q4),node='aisle_steps'); k.add('step_edge',tri(e4),node='aisle_steps'); 
# a rail on both open edges (the upper tier's front stood 2.5 m above the boxes with nothing on it): glass panels, a steel post every 2 m or so and a round top rail, 1 m high, 6 cm in from the edge
k.paint('rail_glass',(196,214,214),.15,0.,alpha=.22); P=[]; nrail=0
def ring(y0,rmin):
    W_=np.concatenate([p.V[p.keep] for p in k.find('stands','conc_wall')]); v=W_.reshape(-1,3); v=v[(abs(v[:,1]-y0)<.02)]; r=np.hypot(v[:,0],v[:,2]); a=np.arctan2(v[:,2],v[:,0]); o=np.argsort(a); v,a,r=v[o],a[o],r[o]
    out=[]; 
    for i in range(len(v)):
        if out and np.hypot(*(v[i]-out[-1])[[0,2]])<.4: continue
        out.append(v[i])
    return np.array(out)
from glbkit import beam,box
import glbkit
gl=[]; st=[]
for y0 in(1.5,13.5):
    C=ring(y0,0); c=np.array([0,0,0.]); d=C*[1,0,1]; C=C+d/np.linalg.norm(d,axis=1)[:,None]*.06; N=len(C); up=np.array([0,1.,0])
    for i in range(N):
        a_,b_=C[i],C[(i+1)%N]; L=np.linalg.norm(b_-a_)
        if L>4: continue
        gl.append(np.array([[a_+up*.08,b_+up*.08,b_+up*.95],[a_+up*.08,b_+up*.95,a_+up*.95]])); st.append(beam(a_+up*1.0,b_+up*1.0,.05,.05)); st.append(beam(a_,a_+up*1.0,.045,.03)); nrail+=1
k.add('rail_glass',np.concatenate(gl),node='nocast_rail'); k.add('steel_galv',np.concatenate(st),node='nocast_rail'); print(nrail,'rail panels',sum(len(x) for x in gl+st),'triangles')
k.save(go); print(lines,'aisles',n,'half steps',len(T1)+2*len(e4),'triangles')
