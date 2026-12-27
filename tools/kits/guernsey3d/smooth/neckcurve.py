"""neck_line: a neck's own cut edge eased into one even curve, the same left and right. Run alone: every club's, plotted."""
import sys,json,numpy as np
from meshio import weld,loops,WORK as W
def smst(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def neck_line(P,N=1200,LOWT=2.6,LOWF=11,even=True):
    """The neck's own edge P (in order round) -> one even curve, the same left and right."""
    i=np.argmax(P[:,2]-10*abs(P[:,0])); P=np.roll(P,-i,0)
    if P[5:len(P)//3,0].mean()<0: P=np.r_[P[:1],P[1:][::-1]]
    def res(Q): 
        QQ=np.r_[Q,Q[:1]]; S=np.r_[0,np.cumsum(np.linalg.norm(np.diff(QQ,axis=0),axis=1))]; s=np.linspace(0,S[-1],N,endpoint=False); return np.stack([np.interp(s,S,QQ[:,k]) for k in range(3)],1)
    R=res(P)
    if even:
        # start where it crosses the middle in front
        M=R*[-1,1,1]; M=np.r_[M[:1],M[1:][::-1]]
        best=min(range(-40,41),key=lambda s:((np.roll(M,s,0)-R)**2).sum()); R=(R+np.roll(M,best,0))/2
    k=np.fft.rfftfreq(N,1/N); ease=lambda y,h,p=4: np.fft.irfft(np.fft.rfft(y,axis=0)*(1/(1+(k/h)**p))[:,None],N,axis=0)
    top=R[:,1].max(); w=ease(smst(top-.07,top-.03,R[:,1])[:,None],9)
    return ease(ease(R,LOWF)*(1-w)+ease(R,LOWT)*w,14),R
def edge(c,src='new'):
    j=json.load(open(W+f'new/{c}.json')); b=open(W+f'new/{c}.bin','rb').read(); s=[x for x in j['surfaces'] if 'guernsey' in x['name']][0]
    g=lambda k,t: np.frombuffer(b[s[k][0]:s[k][0]+s[k][1]],t)
    v=g('v','f4').reshape(-1,3).astype(float); ix=g('idx','i4').reshape(-1,3); p,w=weld(v)
    l=[x for x in loops(w[ix]) if len(x)>=8 and abs(p[x].mean(0)[0])<.1 and p[x].mean(0)[1]>1.45][0]; return p[l]
if __name__=='__main__':
    import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
    CL='ADE BRL CAR COL ESS FRE GCS GEE GWS HAW MEL NTH PAD RIC STK SYD TAS WBD WCE'.split()
    fig,ax=plt.subplots(4,10,figsize=(34,14))
    for q,c in enumerate(CL):
        r,k=(q//10)*2,q%10; P=edge(c); C,R=neck_line(P); P=np.r_[P,P[:1]]; C=np.r_[C,C[:1]]
        for a,(x,y) in ((ax[r,k],(0,2)),(ax[r+1,k],(0,1))):
            a.plot(P[:,x],P[:,y],'r-',lw=1); a.plot(C[:,x],C[:,y],'b-',lw=1.6); a.axis('equal')
        d=np.linalg.norm(C[:,None]-P[None],axis=2).min(1); ax[r,k].set_title(f'{c} move max {d.max()*1e3:.0f} mm')
    plt.tight_layout(); plt.savefig(W+'neck2.png',dpi=52)
