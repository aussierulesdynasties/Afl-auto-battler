"""True plan curves of the SCG's stands, read off the satellite picture (scg/f1..f8), the lean (.088 east, .244 south a metre of height) taken out."""
import numpy as np, math
from scipy.interpolate import splprep,splev
LEAN=np.array([.088,.244]); C0=np.array([.34,6.68])
def tr(p,h): return np.array(p,float)-LEAN*h
class Curve:
    """A smooth plan line with an outward normal (away from the field); P(s, d): the point s metres along it (clockwise from above), d metres out."""
    def __init__(s,p,sm=.15,step=.5):
        p=np.asarray(p,float); t,_=splprep(p.T,s=len(p)*sm**2,k=3); u=np.linspace(0,1,2000); q=np.array(splev(u,t)).T; L=np.r_[0,np.cumsum(np.hypot(*np.diff(q,axis=0).T))]
        s.L=L[-1]; n=int(s.L/step)+1; s.s=np.linspace(0,s.L,n); s.p=np.c_[np.interp(s.s,L,q[:,0]),np.interp(s.s,L,q[:,1])]
        T=np.gradient(s.p,s.s,axis=0); T/=np.hypot(*T.T)[:,None]; s.t=T; N=np.c_[-T[:,1],T[:,0]]; 
        if ((s.p-C0)*N).sum(1).mean()<0: N=-N
        s.n=N
    def P(s,a,d=0.):
        a=np.atleast_1d(np.asarray(a,float)); e=np.clip(a,0,s.L); q=np.c_[np.interp(e,s.s,s.p[:,0]),np.interp(e,s.s,s.p[:,1])]; T=np.c_[np.interp(e,s.s,s.t[:,0]),np.interp(e,s.s,s.t[:,1])]; T/=np.hypot(*T.T)[:,None]
        N=np.c_[np.interp(e,s.s,s.n[:,0]),np.interp(e,s.s,s.n[:,1])]; N/=np.hypot(*N.T)[:,None]; return q+T*(a-e)[:,None]+N*np.broadcast_to(np.asarray(d,float),a.shape)[:,None]
    def N(s,a):
        e=np.clip(np.atleast_1d(np.asarray(a,float)),0,s.L); N=np.c_[np.interp(e,s.s,s.n[:,0]),np.interp(e,s.s,s.n[:,1])]; return N/np.hypot(*N.T)[:,None]
    def at(s,q):
        "s and d of plan points"
        q=np.atleast_2d(q); a,b=s.p[:-1],s.p[1:]; ab=b-a; t=((q[:,None]-a)*ab).sum(-1)/(ab**2).sum(-1); tc=np.clip(t,0,1); tc[:,0]=np.minimum(t[:,0],1); tc[:,-1]=np.maximum(t[:,-1],0)
        e=q[:,None]-a-tc[...,None]*ab; r=np.hypot(e[...,0],e[...,1]); i=r.argmin(1); k=np.arange(len(q)); S=s.s[i]+tc[k,i]*np.hypot(*ab[i].T); return S,(e[k,i]*s.n[i]).sum(1)
# ---- fence: the game's own (FIT)
_a=math.radians(85.8); eU=np.array([math.cos(_a),math.sin(_a)]); eV=np.array([-eU[1],eU[0]]); FA,FB=84.43,72.25
_t=np.linspace(0,2*np.pi,2881)
def fence(d=0.,t=None):
    t=_t if t is None else np.atleast_1d(t); p=np.c_[FA*np.cos(t),FB*np.sin(t)]; n=np.c_[np.cos(t)/FA,np.sin(t)/FB]; n/=np.hypot(*n.T)[:,None]; q=p+n*d; return C0+q[:,:1]*eU+q[:,1:]*eV
from scipy.spatial import cKDTree
_F=fence(0,np.linspace(0,2*np.pi,20001)); _K=cKDTree(_F)
def dof(p):
    "metres outside the fence (minus: on the field)"
    p=np.atleast_2d(p); d,i=_K.query(p); return d*np.sign(((p-C0)@eU/FA)**2+((p-C0)@eV/FB)**2-1)
def bearing(p): q=np.atleast_2d(p)-C0; return np.degrees(np.arctan2(q[:,0],-q[:,1]))%360
class _FE:
    "the fence line past the east, south and west sides: s metres clockwise, 0 at (68.9, -18.3); d metres outside it"
    def __init__(s):
        t=np.linspace(0,2*np.pi,14401)[:-1]; p=fence(0,t); b=(bearing(p)-40)%360; k=b<=262; o=np.argsort(b[k]); s.c=Curve(p[k][o],sm=.002); s.o=s.c.at(np.array([[68.9,-18.3]]))[0][0]; s.L=s.c.L-s.o
    def P(s,a,d=0.): return s.c.P(np.atleast_1d(np.asarray(a,float))+s.o,d)
    def at(s,q): a,d=s.c.at(q); return a-s.o,d
FE=_FE()
# ---- roof lines (satellite numbers, height of that edge)
ROOF={
'N_front':([(-25,-75.1),(-20,-75.3),(-15,-75.4),(-10,-75.4),(-5,-75.3),(0,-75),(5,-74.3),(10,-73.4),(15,-72.3),(20,-71),(25,-69.7),(30,-68),(35,-66.2),(40,-64),(45,-61.9),(50,-59.6),(55,-57),(60,-54.2),(65,-51),(70.6,-47.3)],31.3),
'N_glass':([(-21.5,-77),(-15,-79.5),(-10,-81),(-5,-82),(0,-82.7),(5,-83),(10,-83.1),(15,-82.9),(20,-82.3),(25,-81.3),(30,-79.8),(35,-78),(40,-75.5),(45,-73),(50,-70),(55,-66.5),(60,-61.8),(65,-55.8),(69,-50)],33.5),
'N_back':([(-33.2,-93.3),(-30,-98),(-25,-102.7),(-20,-107.2),(-15,-111),(-10,-114),(-5,-116.7),(0,-118.8),(5,-120),(10,-120.8),(15,-121.2),(20,-121.4),(25,-121.3),(30,-120.7),(35,-119.6),(40,-118.2),(45,-116.3),(50,-114),(55,-111),(60,-107.6),(65,-104),(70,-99.5),(75,-93.5),(80,-85.5),(83,-79),(85,-72.5),(86.5,-65),(87.8,-58)],31.0),
'O_front':([(79.6,-18),(80.7,-12),(81.5,-8),(82.3,-4),(82.9,0),(83.4,4),(83.6,8),(83.7,12),(83.6,16),(83.3,20),(82.7,25),(81.9,30),(80.7,35),(79.5,40.5),(78,50),(76,55),(74,60.3)],21.4),
'O_back':([(103.8,-23.3),(105.5,-14),(106.6,-6),(107.3,1),(107.8,10),(107.6,20),(107,28),(106,34),(105,39.5),(103.5,47),(101.5,55),(99,62),(97,68)],19.5),
'T_front':([(81,64.5),(78.5,70),(75.3,75),(70,82),(65,88),(60,92.5),(55,96.5),(50,100),(45,102.5),(40,104.6),(35,106.2),(30,107.7),(25,109),(20,110),(15,110.8),(10,111.2),(5,111.3),(0,111),(-5,110.5),(-10,109.8),(-13.4,109.6)],25.4),
'T_back':([(107.6,75),(102,84.5),(97,92.5),(92,99),(85,106.5),(80,111),(75,115),(70,118.7),(65,121.7),(57,126.5),(50,130),(45,132.5),(40,134.8),(35,136.5),(30,138),(25,139.2),(20,140),(15,140.6),(10,140.9),(5,140.9),(0,140.5),(-5,139.8),(-10,139),(-15,138),(-20,137)],21.5),
'W_front':([(-15,109),(-20,107.3),(-25,105.4),(-30,103.2),(-35,100.7),(-40,97.9),(-45,94.9),(-52.5,89.3),(-57.5,85),(-62.3,80),(-66.3,75),(-69.5,70),(-72.5,65),(-75.2,60),(-77.6,55),(-79.5,50),(-81.2,45),(-82.8,40),(-84,35),(-84.7,30),(-85.3,25),(-85.6,20),(-85.7,15),(-85.5,10),(-85,5),(-84.3,-0.5)],22.6),
'W_back':([(-22,137.5),(-25,136.7),(-30,135.3),(-35,133.7),(-40,132),(-45,130),(-50,127.5),(-55,124.7),(-60,121.5),(-65,118),(-70,113.5),(-75,109.3),(-80,104.7),(-85,100),(-87.5,96),(-89.5,91),(-91.5,80),(-94,75),(-96.5,70),(-98.5,65),(-100.5,60),(-102.5,55),(-104,50),(-105.5,45),(-106.5,40),(-107.5,35),(-108.3,30),(-108.8,25),(-109.2,20),(-109.3,15),(-109.2,10),(-109,5),(-108,0)],22.),
}
SM={'O_front':.25,'O_back':.35,'T_back':.4,'T_front':.3,'W_front':.3,'W_back':.5,'N_back':.2,'N_front':.15,'N_glass':.2}
RC={k:Curve(tr(*v),SM[k]) for k,v in ROOF.items()}
if __name__=='__main__':
    for k,c in RC.items(): print(k,'L %.1f'%c.L,'ends',c.p[0].round(1),c.p[-1].round(1),'dof',dof(c.P(np.linspace(0,c.L,8))).round(1),'brg',bearing(c.p[[0,-1]]).round(0))
