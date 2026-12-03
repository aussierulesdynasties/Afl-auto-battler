# compare.py NAME GLB LAT LON [TURN_DEG] : GE 3D heights (above GE turf) against the model's top surface at the same spots
# Model frame: glTF x east, y up, z south about the model origin (LAT, LON). TURN rotates GE points into the model frame.
import json,sys,math,numpy as np,trimesh
n,glb,lat0,lon0=sys.argv[1],sys.argv[2],float(sys.argv[3]),float(sys.argv[4]); turn=float(sys.argv[5]) if len(sys.argv)>5 else 0
r=[x for x in json.load(open(n+'/r.json')) if x[4] is not None]
E=np.array([(x[3]-lon0)*111320*math.cos(math.radians(lat0)) for x in r]); N=np.array([(x[2]-lat0)*110950 for x in r]); H=np.array([x[4] for x in r],float)
R=np.hypot(E,N); turf=np.median(H[R<60]) if (R<60).sum()>5 else np.percentile(H,10); H-=turf
t=math.radians(turn); Em=E*math.cos(t)-N*math.sin(t); Nm=E*math.sin(t)+N*math.cos(t)
s=trimesh.load(glb); m=s.to_geometry() if hasattr(s,'to_geometry') else s
O=np.column_stack([Em,np.full(len(Em),300.0),-Nm]); D=np.tile([0,-1.0,0],(len(O),1))
loc,ri,_=m.ray.intersects_location(O,D,multiple_hits=False)
M=np.full(len(O),0.0); M[ri]=loc[:,1]
b=(np.round(np.degrees(np.arctan2(N,E))/10)*10)%360
print(f'{n}: GE turf {turf:.0f} m; {len(r)} points; bearing ccw from east | GE max (r) | model max (r) | median GE-model where either > 3 m')
for bb in sorted(set(b)):
    k=b==bb; g=np.argmax(H[k]); mm=np.argmax(M[k]); sel=k&((H>3)|(M>3))
    d=np.median(H[sel]-M[sel]) if sel.sum()>2 else float('nan')
    print(f'{int(bb):3d} | {H[k][g]:5.0f} ({R[k][g]:4.0f}) | {M[k][mm]:5.1f} ({R[k][mm]:4.0f}) | {d:+5.1f}')
