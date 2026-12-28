"""land height under a point: the near ground and far terrain meshes, read from above"""
import sys,numpy as np; from pathlib import Path; sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from scipy.interpolate import LinearNDInterpolator
class Land:
    def __init__(s,k,far='bg_far_terrain'):
        v=lambda n:np.unique(np.concatenate([p.V[p.keep].reshape(-1,3) for p in k.prims if p.node.startswith(n)]).round(2),axis=0)
        n=v('bg_near_ground'); n=n[(np.hypot(n[:,0],n[:,2])>1)]; f=v(far); f=f[np.abs(f[:,[0,2]]).max(1)<9000]; s.E=np.abs(n[:,[0,2]]).max(); s.n=LinearNDInterpolator(n[:,[0,2]],n[:,1]); s.f=LinearNDInterpolator(f[:,[0,2]],f[:,1])
    def __call__(s,x,z): x,z=np.asarray(x,float),np.asarray(z,float); i=np.maximum(abs(x),abs(z))<s.E-4; return np.where(i,s.n(x,z),s.f(x,z))
