"""armhole.py CODE[,CODE...]: a club's cut (KIT_WORK/dump) -> its new one (KIT_WORK/new), for write_cut.gd.
Smooth armholes: one clean line, cloth with a thickness that hangs from the shoulder, skin under its edge."""
import sys, json, numpy as np
from meshio import load, weld, loops, WORK
from scipy.spatial import cKDTree
from neckcurve import neck_line
from fit import fit
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import dijkstra, connected_components
OUT=WORK+'new/'
DBG=0; BAND=.028; HARM=3.6; SPAN=4.5; UNDER=.17; THICK=.0035; KEEP=.30
CH=('n','t','col','uv','uv2','c0','c3')
def rings(tri):
    """The open edges as simple rings: two that touch at one point are two."""
    e=np.sort(np.concatenate([tri[:,[0,1]],tri[:,[1,2]],tri[:,[2,0]]]),1); u,c=np.unique(e,axis=0,return_counts=True); nb={}
    for a,d in u[c==1]: nb.setdefault(a,[]).append(d); nb.setdefault(d,[]).append(a)
    out=[]
    for s in list(nb):
        while nb[s]:
            path=[s]; at={s:0}
            while nb[path[-1]]:
                x=path[-1]; y=nb[x].pop(); nb[y].remove(x)
                if y in at:
                    out.append(path[at[y]:])
                    for z in path[at[y]+1:]: del at[z]
                    path=path[:at[y]+1]
                else: at[y]=len(path); path.append(y)
    return out
def smst(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)

def curve(P,X,Xn,arm,neck=False):
    """The armhole's own line eased into one clean curve on the cloth. f(p): metres across it along the surface, > 0 on the arm's side.
    X, Xn: surface points near the line and their normals; arm: which of them are the arm's."""
    N_=1200; seg=np.linalg.norm(np.roll(P,-1,0)-P,axis=1); S=np.r_[0,np.cumsum(seg)]; s=np.linspace(0,S[-1],N_,endpoint=False)
    PP=np.r_[P,P[:1]]; R=np.stack([np.interp(s,S,PP[:,k]) for k in range(3)],1)
    k=np.fft.rfftfreq(N_,1/N_); low=1/(1+(k/HARM)**4)
    ease=lambda y,w: np.fft.irfft(np.fft.rfft(y,axis=0)*w[:,None],N_,axis=0)
    C=neck_line(P,N_)[0] if neck else ease(R,low)
    # the surface's own way up along the curve, eased the same way
    t_=cKDTree(X); _,jj=t_.query(C,12); Nr=ease(Xn[jj].mean(1),1/(1+(k/HARM)**6)); Nr/=np.linalg.norm(Nr,axis=1,keepdims=True)
    Tn=np.roll(C,-1,0)-np.roll(C,1,0); Tn/=np.linalg.norm(Tn,axis=1,keepdims=True); Bn=np.cross(Tn,Nr); Bn/=np.linalg.norm(Bn,axis=1,keepdims=True)
    ct=cKDTree(C)
    def raw(p):
        _,j=ct.query(p); return np.einsum('ij,ij->i',p-C[j],Bn[j])
    r=raw(X); sg=np.sign(r[arm].mean()-r[~arm].mean())
    d=np.linalg.norm(P-C[ct.query(P)[1]],axis=1)
    return (lambda p: sg*raw(p)),d.std(),d.max(),C

BASE=list(load('BASE_cut')[1].values())
_t=[(S['v'][S['idx']].astype(float),S['c0'][S['idx']].astype(float),S['t'][S['idx'][:,0]].astype(float)) for S in BASE[:4]]
BV,BU,BTN=(np.concatenate([x[k] for x in _t]) for k in range(3))
_k=np.ptp(BU[:,:,0],axis=1)<.05; BV,BU,BTN=BV[_k],BU[_k],BTN[_k]; BT=cKDTree(BV.mean(1))
def hem_places(v,uv,front,ix):
    """step 6 left some points along the hem with their neighbours' places in the picture (up to 8 cm off: a wobble in every
    stripe there); each takes the place the cloth just above it leads to"""
    from collections import Counter
    key={}; w=np.array([key.setdefault(tuple(np.round(p,5)),i) for i,p in enumerate(v)])
    edges=Counter(tuple(sorted((w[a],w[b]))) for t in ix for a,b in ((t[0],t[1]),(t[1],t[2]),(t[2],t[0])))
    rim=np.isin(w,[i for e,n in edges.items() if n==1 for i in e]); hem=rim&(v[:,1]<v[:,1].min()+.09); out=uv.copy()
    for side in (False,True):
        src=np.where((front==side)&~rim)[0]
        for i in np.where((front==side)&hem)[0]:
            k=src[np.argsort(((v[src]-v[i])**2).sum(1))[:14]]; A=np.r_[np.c_[v[k]-v[i],np.ones(14)],np.eye(4)[:3]*2e-3]
            out[i]=np.linalg.lstsq(A,np.r_[uv[k],np.zeros((3,2))],rcond=None)[0][3]
    return out
def run(club,verbose=True):
    m,o=load(club+'_cut'); G,K=o['ARD_guernsey'],o['ARD_skin']; ng=len(G['v'])
    B=m['binds']; nb=len(B); bi={b:i for i,b in enumerate(B)}
    V=np.r_[G['v'],K['v']].astype(float); has3='c3' in G
    at={}
    for ch in CH:
        if ch=='c3':
            if has3: at[ch]=np.r_[G['c3'],K.get('c3',np.zeros((len(K['v']),2)))].astype(float)
            continue
        at[ch]=np.r_[G[ch],K[ch]].astype(float)
    # worn: in at the waist, straight down from the chest (every build's cloth too)
    V[:ng],at['n'][:ng],SV,SN=fit(V[:ng],at['n'][:ng],G['idx'],[x.astype(float) for x in G['shapes']]); FV=V[:ng].copy()
    W=np.zeros((len(V),nb))
    for S,off in ((G,0),(K,ng)):
        for j in range(4): np.add.at(W,(np.arange(len(S['v']))+off,S['bones'][:,j]),S['w'][:,j])
    T=np.r_[G['idx'],K['idx']+ng]; cl=np.r_[np.ones(len(G['idx']),bool),np.zeros(len(K['idx']),bool)]
    src=[{i:1.} for i in range(len(V))]     # each point as a mix of the cut's own points
    # a slit the cut left open between cloth and skin beside an armhole is filled with skin
    ps,ws_=weld(V); own={}
    for i in range(ng,len(V)): own.setdefault(ws_[i],i)
    slits=0
    for l in rings(ws_[T]):
        if not(3<=len(l)<40) or not 1.25<ps[l].mean(0)[1]<1.6: continue
        slits+=1; ids_=[]
        for q in l:
            if q not in own:
                i=np.where(ws_==q)[0][0]; _,j=cKDTree(K['v']).query(V[i]); own[q]=len(V)
                V=np.r_[V,V[i:i+1]]; W=np.r_[W,W[i:i+1]]; src.append({i:1.}); ws_=np.r_[ws_,q]
                for k_ in at: at[k_]=np.r_[at[k_],at[k_][i:i+1] if k_ in ('n','t','c0') else (np.zeros((1,2)) if k_=='c3' else at[k_][ng+j:ng+j+1])]
            ids_.append(own[q])
        n_=np.array([at['n'][i] for i in ids_]).mean(0)*np.sign(np.einsum('ij,ij->i',np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]]),at['n'][T[:,0]]).sum())
        while len(ids_)>=3:      # ear by ear, the smallest first
            m_=len(ids_); best=min(range(m_),key=lambda q:np.linalg.norm(V[ids_[q-1]]-V[ids_[(q+1)%m_]]))
            t=[ids_[best-1],ids_[best],ids_[(best+1)%m_]]
            if np.cross(V[t[1]]-V[t[0]],V[t[2]]-V[t[0]])@n_<0: t=t[::-1]
            T=np.r_[T,[t]]; cl=np.r_[cl,False]; ids_.pop(best)
    # the skin maps' seams, lost when the cut was saved: a corner takes the place (and tangent) of the side its triangle is on
    alt={}
    for S in BASE:
        for i,k_ in enumerate(map(tuple,np.round(S['v']*1e5).astype(int))): alt.setdefault(k_,[]).append((S['c0'][i],S['t'][i],S['n'][i]))
    c0=at['c0']; u=c0[T]; long=(np.stack([np.linalg.norm(u[:,a]-u[:,b],axis=1) for a,b in((0,1),(1,2),(2,0))],1).max(1)>.03)
    kv=np.round(V*1e5).astype(int); new={}; left=0; T=T.copy()
    for ti in np.where(long)[0]:
        t=T[ti]; opts=[[None]+alt.get(tuple(kv[i]),[]) for i in t]; best=None
        for a in opts[0]:
            for b in opts[1]:
                for c in opts[2]:
                    p=[c0[i] if x is None else x[0] for i,x in zip(t,(a,b,c))]
                    s=sum(np.linalg.norm(p[q]-p[q-1]) for q in range(3))+1e-4*sum(x is not None for x in (a,b,c))
                    if best is None or s<best[0]: best=(s,(a,b,c))
        if best[0]>.03:      # a point the cut made, mixed across the seam: read off the whole body's nearest triangle
            c_=V[t].mean(0); _,j=BT.query(c_,16); bt=None
            for x in j:
                A_,B_,C_=BV[x]; E=np.c_[B_-A_,C_-A_]; n_=np.cross(E[:,0],E[:,1]); ln=np.linalg.norm(n_)
                if ln<1e-12: continue
                M=np.linalg.pinv(E); w_=M@(c_-A_); out=max(0,-w_[0],-w_[1],w_.sum()-1); d_=abs((c_-A_)@n_)/ln+out*.01
                if bt is None or d_<bt[0]: bt=(d_,x,M,A_)
            if bt[0]<.004:
                x,M,A_=bt[1:]; U_=BU[x]; b3=[]
                for i in t: w_=M@(V[i]-A_); b3.append((U_[0]+w_[0]*(U_[1]-U_[0])+w_[1]*(U_[2]-U_[0]),BTN[x],None))
                best=(0,b3)
            else: left+=1
        for q,x in enumerate(best[1]):
            if x is None: continue
            k_=(t[q],round(float(x[0][0]),4),round(float(x[0][1]),4))
            if k_ not in new: new[k_]=(len(V)+len(new),t[q],x)
            T[ti,q]=new[k_][0]
    if new:
        q=[v[1] for v in new.values()]; V=np.r_[V,V[q]]; W=np.r_[W,W[q]]; src+=[dict(src[i]) for i in q]
        for k_ in at: at[k_]=np.r_[at[k_],at[k_][q]]
        n_=len(q)
        at['c0'][-n_:]=[v[2][0] for v in new.values()]; at['t'][-n_:]=[v[2][1] for v in new.values()]
    seamfix=(int(long.sum()),len(new),int(left))
    n0=len(V)
    pw,wg=weld(G['v'].astype(float)); L=[l for l in loops(wg[G['idx']]) if len(l)>=8 and abs(pw[l].mean(0)[0])>.1]; NK=len(L)
    # a cloth copy of the skin points near the edge (pattern place, colour) and a skin copy of the cloth's
    gtree=cKDTree(G['v']); ktree=cKDTree(K['v'])
    F=np.full(len(V),-1.); side=np.zeros(len(V),int); info=[]
    fs=[]
    V=list(V); at={k:list(v) for k,v in at.items()}; W=list(W); F=list(F)
    def add(a,b,t):
        V.append(V[a]*(1-t)+V[b]*t); W.append(W[a]*(1-t)+W[b]*t)
        for k in at: at[k].append(at[k][a]*(1-t)+at[k][b]*t)
        d={}
        for q,s in ((a,1-t),(b,t)):
            for i,x in src[q].items(): d[i]=d.get(i,0)+x*s
        src.append(d); F.append(0.); return len(V)-1
    band_all=np.zeros(len(T),bool); newT=[];newC=[];kill=np.zeros(len(T),bool); ringside=[]
    VA=np.array(V)
    vcl=np.zeros(len(VA),bool); vcl[T[cl]]=True
    p0_,w0_=weld(VA); e0=np.unique(np.sort(np.concatenate([w0_[T][:,[0,1]],w0_[T][:,[1,2]],w0_[T][:,[2,0]]]),1),axis=0); e0=e0[e0[:,0]!=e0[:,1]]
    GR=coo_matrix((np.linalg.norm(p0_[e0[:,0]]-p0_[e0[:,1]],axis=1),(e0[:,0],e0[:,1])),shape=(len(p0_),)*2).tocsr()
    nk_=[l for l in loops(wg[G['idx']]) if len(l)>=8 and abs(pw[l].mean(0)[0])<=.1 and pw[l].mean(0)[1]>1.45][0]
    _,at0=cKDTree(p0_).query(pw[nk_]); dn_=dijkstra(GR,directed=False,indices=np.unique(at0),min_only=True,limit=.2)[w0_]
    arm_=np.unique(np.concatenate([cKDTree(p0_).query(pw[l])[1] for l in L])); da_=dijkstra(GR,directed=False,indices=arm_,min_only=True,limit=.2)[w0_]
    L.append(nk_)
    for si,l in enumerate(L):
        nk=si==NK; band,reach=(.055,.036) if nk else (BAND,.015); other=da_ if nk else dn_
        P=pw[l]; q_=np.where(cKDTree(P).query(VA[:n0])[0]<(.04 if nk else .02))[0]; an_=np.array(at['n'][:n0])[q_]; an_=an_/np.maximum(np.linalg.norm(an_,axis=1,keepdims=True),1e-9); f,sd,mx,rmin=curve(P,VA[q_],an_,~vcl[q_],nk); fs.append(f); tr=cKDTree(P); info.append((len(l),round(sd*1e3,2),round(mx*1e3,1)))
        _,at0=cKDTree(p0_).query(P); d=dijkstra(GR,directed=False,indices=np.unique(at0),min_only=True,limit=band*1.2)[w0_]; near=(d<band*1.2)&(d<other); tb=near[T].any(1)&~kill
        ids=np.unique(T[tb]); fv=f(VA[ids]); far=~near[ids]|(d[ids]>reach); fv=np.where(far,np.where(vcl[ids],-1,1)*np.maximum(abs(fv),1e-3),fv); Fd=dict(zip(ids.tolist(),fv.tolist()))
        # slide points lying almost on the line onto it, along the crossing edge
        key={i:tuple(np.round(VA[i]*1e5).astype(int)) for i in ids}
        ed={}
        for t in T[tb]:
            for a,b in ((0,1),(1,2),(2,0)):
                a,b=t[a],t[b]
                for p,q in ((a,b),(b,a)):
                    if Fd[p]*Fd[q]<0:
                        s=Fd[p]/(Fd[p]-Fd[q])
                        if s<.28 and (key[p] not in ed or s<ed[key[p]][0]-1e-9): ed[key[p]]=(s,key[q])
        # a point may slide only if the other end does not
        done={}
        for k,(s,kq) in sorted(ed.items(),key=lambda x:x[1][0]):
            if kq in done: continue
            done[k]=(s,kq)
        rep={}
        mate={}
        for t in T[tb]:
            for a,b in ((0,1),(1,2),(2,0)):
                a,b=t[a],t[b]
                for p,q in ((a,b),(b,a)):
                    if key[p] in done and done[key[p]][1]==key[q]: mate[p]=q
        any_m={}
        for p,q in mate.items(): any_m[key[p]]=(p,q)
        for i in ids:
            if key[i] in done:
                s=done[key[i]][0]
                if i in mate: j=add(i,mate[i],s)
                else:
                    p,q=any_m[key[i]]; j=add(i,i,0.); V[j]=V[p]*(1-s)+V[q]*s; W[j]=W[p]*(1-s)+W[q]*s
                    d={}      # its own point, moved as the edge's point moves
                    for a_,x in ((i,1.),(p,1-s),(q,s),(p,-1.)):
                        for y,z in src[a_].items(): d[y]=d.get(y,0)+x*z
                    src[j]=d
                rep[i]=j; Fd[j]=0.
        cutv={}
        def cut(a,b):
            k=(min(a,b),max(a,b))
            if k not in cutv:
                a_,b_=k; s=Fd[a_]/(Fd[a_]-Fd[b_]); j=add(a_,b_,s); Fd[j]=0.; cutv[k]=j
            return cutv[k]
        for ti in np.where(tb)[0]:
            t=[rep.get(i,i) for i in T[ti]]; fv=[Fd[i] for i in t]; kill[ti]=True
            pos=[x>0 for x in fv]; neg=[x<0 for x in fv]
            if not any(neg): newT.append((t,False,cl[ti],si)); continue
            if not any(pos): newT.append((t,True,cl[ti],si)); continue
            z=[i for i in range(3) if fv[i]==0]
            if z:
                a=z[0]; b,c=(a+1)%3,(a+2)%3; x=cut(t[b],t[c])
                newT.append(([t[a],t[b],x],fv[b]<0,cl[ti],si)); newT.append(([t[a],x,t[c]],fv[c]<0,cl[ti],si))
            else:
                a=[i for i in range(3) if pos[i]!=pos[(i+1)%3] and pos[i]!=pos[(i+2)%3]][0]; b,c=(a+1)%3,(a+2)%3
                x=cut(t[a],t[b]); y=cut(t[a],t[c])
                newT.append(([t[a],x,y],fv[a]<0,cl[ti],si)); newT.append(([x,t[b],t[c]],fv[b]<0,cl[ti],si)); newT.append(([x,t[c],y],fv[b]<0,cl[ti],si))
        for i,x in Fd.items(): F[i]=x
    V=np.array(V); W=np.array(W); at={k:np.array(v) for k,v in at.items()}; F=np.array(F)
    # surfaces: every triangle to its side; a point changing surface becomes a copy dressed for it
    cloth=[list(t) for t in T[(~kill)&cl]]; skin=[list(t) for t in T[(~kill)&~cl]]
    ex={'V':[], 'W':[], 'src':[], **{k:[] for k in at}}
    base=len(V)
    def copy(i,**over):
        ex['V'].append(over.get('V',V[i])); ex['W'].append(over.get('W',W[i])); ex['src'].append(src[i])
        for k in at: ex[k].append(over.get(k,at[k][i]))
        return base+len(ex['V'])-1
    Gu,Gu2,Gc=G['uv'].astype(float),G['uv2'].astype(float),G['col'].astype(float)
    def dress(i):
        d,j=gtree.query(V[i],24); bk=Gu2[j[0],1]>.5; j=[x for x in j if (Gu2[x,1]>.5)==bk]
        over={}
        p0=G['v'][j].astype(float); w=1/(np.linalg.norm(p0-V[i],axis=1)+.004); A=np.c_[p0-V[i],np.ones(len(j))]*w[:,None]
        reg=np.diag([1e-3]*3+[0])
        def fit(y): 
            y0=y[0]; return y0+np.linalg.solve(A.T@A+reg*len(j),A.T@((y-y0)*w[:,None]))[3]
        over['uv']=fit(Gu[j]); u2=Gu2[j[0]].copy(); over['uv2']=u2; over['col']=Gc[j[0]]
        if has3:
            c3=G['c3'].astype(float); jj=[x for x in j if np.abs(c3[x]-c3[j[0]]).max()<.12]
            p0=G['v'][jj].astype(float); w=1/(np.linalg.norm(p0-V[i],axis=1)+.004); A=np.c_[p0-V[i],np.ones(len(jj))]*w[:,None]
            over['c3']=fit(c3[jj])
        return over
    def undress(i):
        _,j=ktree.query(V[i]); o={'uv':K['uv'][j].astype(float),'uv2':K['uv2'][j].astype(float),'col':K['col'][j].astype(float)}
        if has3: o['c3']=np.zeros(2)
        return o
    # a stray patch the line left behind (skin in the cloth, cloth on the arm) joins what is round it
    flips=0
    for _ in range(3):
        tt_=np.array([x[0] for x in newT]+cloth+skin); co_=np.array([x[1] for x in newT]+[True]*len(cloth)+[False]*len(skin))
        _,wv=weld(V); q=wv[tt_]; e=np.sort(np.concatenate([q[:,[0,1]],q[:,[1,2]],q[:,[2,0]]]),1); ti=np.tile(np.arange(len(q)),3)
        o_=np.lexsort((e[:,1],e[:,0])); e,ti=e[o_],ti[o_]; same=(e[1:]==e[:-1]).all(1)&(co_[ti[1:]]==co_[ti[:-1]])
        _,cc=connected_components(coo_matrix((np.ones(same.sum()),(ti[1:][same],ti[:-1][same])),shape=(len(q),)*2),directed=False)
        sz=np.bincount(cc); bad=[i for i in range(len(newT)) if sz[cc[i]]<80]
        if DBG: print('comps',sorted(sz)[:12],'n',len(sz),[ (int(sz[c]),bool(co_[cc==c][0]),pw_c.round(3).tolist()) for c in np.argsort(sz)[:8] for pw_c in [V[tt_[cc==c]].mean((0,1))]])
        if not bad: break
        flips+=len(bad)
        for i in bad: t,to,was,si=newT[i]; newT[i]=(t,not to,was,si)
    # a sliver of arm skin reaching into the cloth past a pinch in the line is cloth too
    pv,wv=weld(V); tt_=np.array([x[0] for x in newT]); co_=np.array([x[1] for x in newT]); ctr=pv[wv[tt_]].mean(1)
    full=np.concatenate([tt_[co_]]+([np.array(cloth)] if cloth else [])); LX=[l for l in loops(wv[full]) if 3<=len(l)<40]
    for l in LX:
        lo,hi_=pv[l].min(0)-.001,pv[l].max(0)+.001
        for i in np.where(~co_&((ctr>lo)&(ctr<hi_)).all(1)&np.isin(wv[tt_],l).any(1))[0]: t,to,was,si=newT[i]; newT[i]=(t,True,was,si); flips+=1
    c1,c2={},{}
    for t,to,was,si in newT:
        if to==was: (cloth if to else skin).append(t); continue
        if to:
            for i in t:
                if i not in c1: c1[i]=copy(i,**dress(i))
            cloth.append([c1[i] for i in t])
        else:
            for i in t:
                if i not in c2: c2[i]=copy(i,**undress(i))
            skin.append([c2[i] for i in t])
    def flush():
        nonlocal V,W,at,base
        if ex['V']:
            V=np.r_[V,ex['V']]; W=np.r_[W,ex['W']]; src.extend(ex['src'])
            for k in at: at[k]=np.r_[at[k],ex[k]]
        for k in ex: ex[k]=[]
        base=len(V)
    flush()
    cloth=np.array(cloth); skin=np.array(skin)
    # copies of one point stand on exactly one spot
    new_=np.arange(n0,len(V)); pr=cKDTree(V).query_ball_point(V[new_],3e-5); r_=np.arange(len(V))
    g_=coo_matrix((np.ones(sum(map(len,pr))),(np.repeat(new_,[len(x) for x in pr]),np.concatenate(pr).astype(int))),shape=(len(V),)*2)
    _,cc=connected_components(g_,directed=False); fi=np.full(cc.max()+1,len(V)); np.minimum.at(fi,cc,r_); V=V[fi[cc]]
    # how far each cloth point is inside its armhole line
    D=np.full(len(V),1.); lines=[]
    cv=np.unique(cloth)
    pwc,wc=weld(V); wt=wc[cloth]; LL=[l for l in loops(wt) if len(l)>=8 and abs(pwc[l].mean(0)[0])>.1]
    for l in LL:
        P=pwc[l]; Q=np.concatenate([P+(np.roll(P,-1,0)-P)*s for s in (0,.25,.5,.75)]); d,_=cKDTree(Q).query(V[cv]); D[cv]=np.minimum(D[cv],d)
        rg=np.linalg.norm(P-(np.roll(P,1,0)+P+np.roll(P,-1,0))/3,axis=1); lines.append((len(l),round(rg.max()*1e3,1)))
    # the skin carries on under the cloth's edge: the same triangles, just under it, moving as the body moves
    # (UNDER in: 8.5 cm was too little, arms up for a mark the armhole gapes at the back and the crowd showed through him)
    ut=cloth[(D[cloth]<UNDER).all(1)&(D[cloth]<UNDER).any(1)]
    um={}
    byplace={}
    for i in np.unique(skin): byplace.setdefault(wc[i],i)
    for i in np.unique(ut):
        if D[i]<1e-6 and wc[i] in byplace: um[i]=byplace[wc[i]]; continue
        inset=.0045*smst(0,.012,D[i]); n=at['n'][i]/max(np.linalg.norm(at['n'][i]),1e-9)
        um[i]=copy(i,V=V[i]-n*inset,**{**undress(i),'uv':np.array([-4.,0.])})
    skin=np.r_[skin,np.vectorize(um.get)(ut)]
    # the cloth hangs from the shoulder and the trunk, not from the arm
    ua=[bi['upperarm_l'],bi['upperarm_r']]; ca=[bi['clavicle_l'],bi['clavicle_r']]; sp=bi['spine_03']
    WC=W.copy()
    hi=smst(1.40,1.53,V[:,1])
    for u,c in zip(ua,ca):
        mv=WC[:,u]*(1-KEEP); WC[:,u]-=mv; WC[:,c]+=mv*(.15+.6*hi); WC[:,sp]+=mv*(.85-.6*hi)
    # evened over the cloth round the armholes
    e=np.unique(np.sort(np.concatenate([wt[:,[0,1]],wt[:,[1,2]],wt[:,[2,0]]]),1),axis=0)
    X=np.zeros((len(pwc),nb)); X[wc[cv]]=WC[cv]; Dw=np.ones(len(pwc)); Dw[wc[cv]]=D[cv]
    dg=np.bincount(e.ravel(),minlength=len(pwc)).astype(float); a=(1-smst(.05,.12,Dw))[:,None]*.6
    for _ in range(8):
        N=np.zeros_like(X); np.add.at(N,e[:,0],X[e[:,1]]); np.add.at(N,e[:,1],X[e[:,0]]); N/=np.maximum(dg,1)[:,None]
        X=np.where(dg[:,None]>0,X*(1-a)+N*a,X)
    # at the collar it keeps the body's own hold, so no gap opens round the neck
    neck=[l for l in loops(wt) if len(l)>=8 and abs(pwc[l].mean(0)[0])<=.1 and pwc[l].mean(0)[1]>1.45][0]
    DN=np.full(len(V),1.); DN[cv]=cKDTree(pwc[neck]).query(V[cv])[0]
    dw=np.zeros(len(pwc)); dw[wc[cv]]=smst(.003,.035,DN[cv]); W0=np.zeros((len(pwc),nb)); W0[wc[cv]]=W[cv]
    X=W0*(1-dw[:,None])+X*dw[:,None]
    # the cloth stands off the skin by its own thickness and turns in at its edge
    n=at['n']/np.maximum(np.linalg.norm(at['n'],axis=1,keepdims=True),1e-9)
    nw=np.zeros((len(pwc),3)); np.add.at(nw,wc[cv],n[cv]); nw/=np.maximum(np.linalg.norm(nw,axis=1,keepdims=True),1e-9)
    off=nw[wc]*(THICK*(1-smst(.03,.085,D))*smst(.004,.03,DN))[:,None]
    # cloth hangs across the body's creases: its edge runs as one even curve, the cloth beside it easing after it
    RP=[];RD=[]
    for l in LL:
        P=pwc[l]; seg=np.linalg.norm(np.roll(P,-1,0)-P,axis=1); S=np.r_[0,np.cumsum(seg)]; q=np.linspace(0,S[-1],1200,endpoint=False)
        R=np.stack([np.interp(q,S,np.r_[P,P[:1]][:,k]) for k in range(3)],1); k=np.fft.rfftfreq(1200,1/1200)
        C=np.fft.irfft(np.fft.rfft(R,axis=0)*(1/(1+(k/SPAN)**4))[:,None],1200,axis=0); dl=C-R; ln=np.linalg.norm(dl,axis=1,keepdims=True)
        dl*=np.minimum(1,.010/np.maximum(ln,1e-9)); RP.append(R); RD.append(dl)
    RP=np.concatenate(RP); RD=np.concatenate(RD); dd,jj=cKDTree(RP).query(V[cv],24); ww_=1/(dd+.0005)**2; ww_/=ww_.sum(1,keepdims=True)
    mv_=np.zeros((len(V),3)); mv_[cv]=(RD[jj]*ww_[:,:,None]).sum(1)*(1-smst(0,.045,D[cv]))[:,None]*smst(.002,.02,DN[cv])[:,None]
    off=off+mv_
    nm={}
    for i in cv:
        if D[i]<.13 or np.abs(X[wc[i]]-W[i]).max()>1e-4: nm[i]=copy(i,V=V[i]+off[i],W=X[wc[i]])
    cl2=np.vectorize(lambda i: nm.get(i,i))(cloth)
    rim=[]; oe={}
    ee=np.concatenate([np.c_[cloth[:,[a,b]]] for a,b in ((0,1),(1,2),(2,0))]); ew=np.sort(wc[ee],1)
    uu,inv,cnt=np.unique(ew,axis=0,return_inverse=True,return_counts=True); inv=inv.ravel()
    on=set(np.concatenate(LL).tolist())
    for (a,b),q,c in zip(ee,inv,cnt[inv]):
        if c==1 and wc[a] in on and wc[b] in on:
            for i in (a,b):
                if i not in oe: 
                    oe[i]=copy(i,V=V[i]+mv_[i]-nw[wc[i]]*.0008,W=X[wc[i]])
            rim+= [[nm[b],nm[a],oe[a]],[nm[b],oe[a],oe[b]]]
    cl2=np.r_[cl2,np.array(rim)]
    flush()
    # last: a skin triangle whose corners sit on different pieces of the skin maps takes all three from one piece
    c0=at['c0']; u=c0[skin]; new={}; mended=0
    lu,lv=(np.stack([np.linalg.norm(q[:,a]-q[:,b],axis=1) for a,b in((0,1),(1,2),(2,0))],1).max(1) for q in (u,V[skin])); m_=V[skin].mean(1)
    for ti in np.where((lu>.03)&(lu>2.5*lv)&(m_[:,1]<1.62)&(m_[:,1]>1.2)&(abs(m_[:,0])<.26))[0]:      # (the face's own small triangles are drawn that large)
        t=skin[ti]; c_=V[t].mean(0); _,j=BT.query(c_,24); bt=None
        for x in j:
            A_,B_,C_=BV[x]; E=np.c_[B_-A_,C_-A_]; n_=np.cross(E[:,0],E[:,1]); ln=np.linalg.norm(n_)
            if ln<1e-12: continue
            M=np.linalg.pinv(E); w_=M@(c_-A_); out_=max(0,-w_[0],-w_[1],w_.sum()-1); d_=abs((c_-A_)@n_)/ln+out_*.01
            if bt is None or d_<bt[0]: bt=(d_,x,M,A_)
        if bt is None or bt[0]>.015: continue
        mended+=1; _,x,M,A_=bt; U_=BU[x]; got=[]
        for i in t:
            w_=M@(V[i]-A_); p=U_[0]+w_[0]*(U_[1]-U_[0])+w_[1]*(U_[2]-U_[0]); k_=(i,round(float(p[0]),3),round(float(p[1]),3))
            if k_ not in new: new[k_]=copy(i,c0=p,t=BTN[x])
            got.append(new[k_])
        skin[ti]=got
    flush()
    res={}
    out=open(OUT+club+'.bin','wb'); H={'surfaces':[]}
    def put(a,dt): 
        p=out.tell(); a=np.ascontiguousarray(a,dt); out.write(a.tobytes()); return [p,a.nbytes]
    for name,tri in (('ARD_skin',skin),('ARD_guernsey',cl2)):
        a_=V[tri]; ar=np.linalg.norm(np.cross(a_[:,1]-a_[:,0],a_[:,2]-a_[:,0]),axis=1); tri=tri[ar>1e-10]
        u,ix=np.unique(tri,return_inverse=True); ix=ix.reshape(-1,3)
        w4=np.argsort(-W[u],1)[:,:4]; ww=np.take_along_axis(W[u],w4,1); ww/=ww.sum(1,keepdims=True); w4[ww<=0]=0
        uv=at['uv'][u] if name!='ARD_guernsey' else hem_places(V[u],at['uv'][u].astype(float),1-at['uv2'][u][:,1]>.5,ix)
        nn=at['n'][u]; nn=nn/np.maximum(np.linalg.norm(nn,axis=1,keepdims=True),1e-9)
        tt=at['t'][u].copy(); tt[:,3]=np.sign(tt[:,3]); tt[:,:3]/=np.maximum(np.linalg.norm(tt[:,:3],axis=1,keepdims=True),1e-9)
        ptr=[0]; si=[]; sw=[]; mixp=np.zeros((len(u),3)); V0=np.r_[FV,K['v']].astype(float)
        for k,i in enumerate(u):
            for s,x in src[i].items(): si.append(s); sw.append(x); mixp[k]+=V0[s]*x
            ptr.append(len(si))
        s={'name':name,'n':len(u),'ng':ng,'v':put(V[u],'f4'),'nrm':put(nn,'f4'),'tan':put(tt,'f4'),'col':put(at['col'][u],'f4'),'uv':put(uv,'f4'),'uv2':put(at['uv2'][u],'f4'),
           'c0':put(at['c0'][u],'f4'),'bones':put(w4,'i4'),'w':put(ww,'f4'),'idx':put(ix,'i4'),'off':put(V[u]-mixp,'f4'),'ptr':put(np.array(ptr),'i4'),'si':put(np.array(si),'i4'),'sw':put(np.array(sw),'f4')}
        if has3: s['c3']=put(at['c3'][u],'f4')
        H['surfaces'].append(s); res[name]=(V[u],ix,mixp)
    H['fit']=[put(SV,'f4'),put(SN,'f4')]
    out.close(); assert len(LL)==2,'%s: %d armholes'%(club,len(LL))
    json.dump(H,open(OUT+club+'.json','w'))
    if verbose: print(club,'loops',len(LL),'stray',flips,'slits',slits,'all',[len(x) for x in loops(wt)],'seam (triangles, points put right, left)',seamfix,'old lines (pts, rms mm, max mm)',info,'new',lines,'mended',mended,'cloth',len(G['idx']),'->',len(cl2),'skin',len(K['idx']),'->',len(skin),'under',len(ut),flush=True)
    return res
if __name__=='__main__':
    import os; os.makedirs(OUT,exist_ok=True)
    for c in sys.argv[1].split(','): run(c)
