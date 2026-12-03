# mprof.py GLB : the model's highest surface per 30-deg sector (ccw from east), 60-150 m out, ignoring anything over 45 m (towers)
import sys,math,numpy as np,trimesh
m=trimesh.load(sys.argv[1]).to_geometry()
out=[]
for b in range(0,360,10):
    t=math.radians(b); rs=np.arange(60,150,1.0)
    O=np.column_stack([rs*math.cos(t),np.full(len(rs),300.0),-rs*math.sin(t)]); D=np.tile([0,-1.0,0],(len(O),1))
    loc,ri,_=m.ray.intersects_location(O,D,multiple_hits=False); z=np.zeros(len(O)); z[ri]=loc[:,1]; z[z>45]=0
    i=int(np.argmax(z)); out.append((b,z[i],rs[i]))
print(' '.join('%d:%.0f@%.0f'%o for o in out))
