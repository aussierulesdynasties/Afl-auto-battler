"""redraw_clash.py PICTURE ORIGINAL HOME : the clash guernseys (kits_clash.png), drawn as shapes measured off the club photos and
drawings (../README.md, step 11). ORIGINAL: the picture before this step, for the badges and animals. HOME: kits_today.png,
for the clubs whose clash guernsey is their home design in other colours."""
import csv,sys
import numpy as np
from PIL import Image,ImageDraw
from scipy import ndimage as nd
from scipy.interpolate import PchipInterpolator
from shapely import affinity
from shapely.geometry import LineString,Point,Polygon,box
from shapely.ops import unary_union
import redraw as R
from redraw import N,SS,X,Y,curve,hoops,paint
import os; sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'))
from edges import classes
Image.MAX_IMAGE_PIXELS=None
# A line that is straight on the cloth bends up at the sides of the square, where the cloth turns away: S is the way round the
# body from its middle, in dots. HALF: from the middle to its widest, the side seam (Oval3D._widest), in the square, every 40 rows from 380 to 820 (the armholes are above), off each
# club's finished cut; TURN: the way round against the place across, both in halves (eased at the end, where a
# dot across is a hand's width round and a line would step).
HALF={'ADE':(218,212,209,210,208,208,207,207,210,215,223,233),'CAR':(231,232,230,228,229,231,232,230,231,233,233,232),
      'FRE':(235,222,211,204,198,194,195,203,207,207,210,217),'GEE':(228,228,225,224,224,226,228,226,227,230,227,227),
      'GCS':(236,231,226,226,229,230,230,228,228,228,226,224),'GWS':(236,224,214,210,209,210,212,212,215,219,222,225),
      'HAW':(236,223,213,207,206,205,204,207,207,208,212,218),'MEL':(222,226,220,212,208,207,206,206,208,214,220,227),
      'WBD':(236,228,222,217,216,216,216,214,213,214,215,220),'WCE':(233,224,211,205,200,199,201,207,209,210,215,222)}
TURN=np.array([(0,0),(.2,.194),(.4,.389),(.5,.49),(.6,.6),(.7,.71),(.8,.83),(.85,.9),(.9,.98),(.95,1.072),(1,1.165)]).T; _u=np.linspace(0,1,201); TURN=np.stack([np.append(_u,2.),np.append(PchipInterpolator(*TURN)(_u),3.)])
END=TURN[1,200]   # the side seam, the way round
D=abs(X-512); H=S=None; half=lambda y: np.full(np.shape(y),214.)
s_of=lambda x,y: np.sign(np.asarray(x,float)-512)*half(y)*np.interp(abs(np.asarray(x,float)-512)/half(y),*TURN)
x_of=lambda s,y: 512+np.sign(s)*half(y)*np.interp(abs(np.asarray(s,float))/half(y),*TURN[::-1])
def wear(k):
    """the club whose cloth S and H are measured on"""
    global half,H,S
    half=lambda y: np.interp(y,np.arange(300,821,40),2*HALF.get(k,(214,)*12)[:1]+HALF.get(k,(214,)*12)); H=half(Y); S=s_of(X,Y)
def on_cloth(g):
    """a shape in (s, Y) -> in the square"""
    from shapely import transform
    return transform(g.segmentize(4.),lambda c: np.stack([x_of(c[:,0],c[:,1]),c[:,1]],1))
def fill(g):
    """a shape in the square -> which fine dots it covers"""
    im=Image.new('1',(N*SS,N*SS)); d=ImageDraw.Draw(im)
    for p in getattr(g,'geoms',[g]):
        if p.is_empty or p.geom_type!='Polygon': continue
        d.polygon([(a*SS-.5,b*SS-.5) for a,b in p.exterior.coords],fill=1)
        for h in p.interiors: d.polygon([(a*SS-.5,b*SS-.5) for a,b in h.coords],fill=0)
    return np.asarray(im)
def smooth(*pts,shut=False):
    """a soft line through the points"""
    p=np.array(pts,float); p=np.vstack([p,p[:1]]) if shut else p
    t=np.concatenate([[0],np.cumsum(np.sqrt(np.hypot(*np.diff(p,axis=0).T)))]); u=np.linspace(0,t[-1],len(p)*24)
    return list(map(tuple,np.stack([PchipInterpolator(t,p[:,0])(u),PchipInterpolator(t,p[:,1])(u)],1)))
def picked(o,cols,to_old,rows=None,soft=.9):
    """which colour each fine dot is, taken from the drawn square o; to_old: a fine dot's X -> its X there (rows: its Y)"""
    if len(cols)==2:
        m=nd.gaussian_filter((o-cols[0])@(cols[1]-cols[0])/((cols[1]-cols[0])**2).sum(),.5); return (nd.map_coordinates(m,[(rows if rows is not None else Y)-.5,to_old-.5],order=3,mode='nearest')>.5).astype(int)
    who=classes(o.round().astype('u1'),cols); at=[(rows if rows is not None else Y)-.5,to_old-.5]
    return np.argmax([nd.map_coordinates(nd.gaussian_filter((who==k).astype(float),soft),at,order=1,mode='nearest') for k in range(len(cols))],0)
front,back=(lambda o: o[:,:N]),(lambda o: o[:,N:])
flat=lambda k: np.full(X.shape,k)
def ADE(o,c,h):
    """slanting panels round the wearer's right side; every edge is straight on the cloth"""
    line=lambda y,k: Y>=y-k*S
    F=flat(0); F[line(345,.335)]=2; F[line(504,.36)&(X<566)]=0; F[line(538,.40)]=3; F[line(670.5,.37)&(X<605)]=0; F[line(711,.45)]=1; F[line(860,.40)]=2
    # the back's panels start where the front's reach the seam
    q=END*209; e=q+150
    def over(x,y,at,k): a=s_of(x,y); m=at+k*q; return e,y+(m-y)*(e-a)/(q-a)
    def panel(top,low,*mid): t,l=over(*top),over(*low); return fill(on_cloth(Polygon([(s_of(*top[:2]),top[1]),*[(s_of(*p),p[1]) for p in mid],(s_of(*low[:2]),low[1]),l,t])))
    K=flat(0); K[panel((330,606,345,.335),(578,681,504,.36),(332,635))]=2
    K[panel((417,808,538,.40),(617,847,670.5,.37),(418,817))]=3
    K[panel((700,862,711,.45),(700,1000,860,.40))]=1
    return F,K
def BRL(o,c,h):
    """the maroon yoke and the Bears' badge"""
    y=lambda a,b: 127-.45*(b-16)+a
    slab=lambda x0,x1,mid,r,t0,t1: unary_union([Polygon([(x0(t0),t0),(x1,t0),(x1,t1),(x0(t1),t1)]),affinity.scale(Point(x1,mid).buffer(1,64),r,r)])
    slot=lambda x0,x1,a,b: unary_union([box(x0,a,x1-(b-a)/2,b),Point(x1-(b-a)/2,(a+b)/2).buffer((b-a)/2)])
    g=[Polygon([(127,16),(70,143),(184,143)])]
    for t0,t1,xl,xr,s0,s1,left in ((150,227,108,184.5,184.5,192,lambda t: y(0,t)),(234,322,128,234,270.5,278.5,lambda t: y(0,t) if t<274 else -14-(t-278)*.41)):
        mid,r=(t0+t1)/2,(t1-t0)/2
        if t0==150: a=slab(left,xl,mid,r,t0,t1).difference(slot(-200,106,s0,s1))
        else: a=unary_union([Polygon([(left(t0),t0),(xl,t0),(xl,s0),(left(s0),s0)]),Polygon([(left(s1),s1),(xl,s1),(xl,t1),(left(t1),t1)]),affinity.scale(Point(xl,mid).buffer(1,64),r,r).intersection(box(xl,t0,xl+99,t1))]).union(box(118,s0,xl,s1)).difference(slot(-200,127,s0,s1))
        b=slab(lambda t: xl,xr,mid,r,t0,t1).difference(unary_union([Point(xl,mid).buffer(r+7,64),box(-200,t0-1,xl,t1+1)]))
        g+=[a,b.difference(slot(xl,181,s0,s1) if t0==150 else unary_union([box(xl,s0+3,204,s1+3),Point(204,267).buffer(11),Point(256,264).buffer(11),affinity.scale(Point(230,284).buffer(1,64),24,17.5)]))]
    m=affinity.scale(affinity.translate(unary_union(g),-127,-16),.82,.82,origin=(0,0))
    F=(Y<329).astype(int); F[fill(affinity.translate(m,512,346))]=1
    return F,(Y<201+31*(D/212)**2).astype(int)
def CAR(o,c,h):
    """navy shoulders and hem on white, the home monogram in navy"""
    F=flat(0); F[(Y<200)&(Y<curve((85,174),(110,177),(185,201),(240,212))(D))]=1; F[Y>curve((0,772),(40,767),(88,750),(165,718),(200,688),(260,630))(D)]=1
    F[(Y>531)&(D>H-curve((531,0),(600,11),(660,22),(700,30))(Y))]=1
    m=picked(front(h['CAR']),h['cols CAR'],X)==1; w=box(385,395,630,665); F[fill(w)&m]=1
    # the navy side runs from the back of the armhole down round to the front of the hem
    K=flat(0); K[Y<curve((0,213),(110,220),(180,237),(215,255),(260,280))(D)]=1; K[Y>curve((0,778),(88,760),(165,728),(230,684),(260,660))(D)]=1
    K[(Y>322)&(Y<548)&(D>H-curve((322,14),(332,27),(345,34),(364,34),(420,26),(460,17),(510,4),(548,0))(Y))]=1
    return F,K
def sash(k): return lambda o,c,h: (picked(front(h[k]),h['cols '+k],X),picked(back(h[k]),h['cols '+k],X) if k=='ESS' else flat(0))
ESS,RIC=sash('ESS'),sash('RIC')
def FRE(o,c,h):
    """three chevrons, straight on the cloth to the armholes; the artwork down the sides from the drawing"""
    v=Y+.86*abs(S); F=flat(1)
    for a,k in ((457,0),(515,2),(573,0)): F[(v>=a)&(v<a+29)]=k
    # the panels down the sides: their inner edge off the drawing, its artwork inside it; the back's carry on from the front's
    mark=back(o)[232:302,481:541]; o=front(o); ink=abs(o-c[1]).sum(2)>120; ys=np.arange(N); L=np.array([np.where(ink[y,:400])[0][-1]+1 if ink[y,:400].any() else 0 for y in ys]); P=np.array([(k:=672 if y<560 else 650)+np.where(ink[y,k:760])[0][0] if ink[y,650:760].any() else 0 for y in ys])
    l,p=[nd.gaussian_filter1d(nd.median_filter(np.where(ys<518,q[518],q).astype(float),15),5) for q in (L,P)]
    l,p=np.where(ys<518,curve((425,297),(450,305),(480,319),(505,337),(518,l[518]))(ys),l),np.where(ys<518,curve((425,727),(450,718),(480,703),(505,686),(518,p[518]))(ys),p)
    at=lambda q: np.interp(Y[:,0],ys+.5,q)[:,None]; side=(Y>425)&((X<at(l))|(X>at(p))); F[side]=0; K=flat(1); K[side[:,::-1]]=0
    # the drawing's guernsey lies flat, so from the panel's inner edge to its own edge is from there to the seam on the way round
    x,y=np.meshgrid(np.arange(N)+.5,ys+.5); s=abs(s_of(x,y)); new=paint(F,c); l,p=l[:,None],p[:,None]; seam=END*half(y); e=np.interp(y,(560,760),(0,1))
    for m,k,a,b in ((x<l-1,1,l,305-7*e),(x>p+1,-1,p,720+6*e)):
        t=np.clip((s-abs(s_of(a,y)))/(seam-abs(s_of(a,y))),0,1); at_x=a-k*1.5+t*(b-a+k*2.5)-.5
        art=np.stack([nd.map_coordinates(o[:,:,q].astype(float),[y-.5,at_x],order=1) for q in range(3)],2); m=m&(y>518)&(y<950); new[m]=art[m]
    old=paint(K,c); keep=nd.binary_dilation(side.reshape(N,SS,N,SS).any((1,3)))[:,::-1]; old[keep]=new[:,::-1][keep]
    old[232:302,481:541]=mark
    return new,old
def GEE(o,c,h):
    """three hoops across the front, the last cut short; white seams from the collar to the armholes on the back"""
    F=hoops((0,0),(512,1),(567,0),(613,1),(668,0),(714,1),(769,0)); F[(Y>714)&(abs(S)>243-(Y-714)*.35)]=0
    K=flat(0)
    for y in (512,613): K[(Y>=y)&(Y<y+55)&(abs(S)>252)]=1
    seam=LineString(smooth((74,140),(112,199),(143,247),(163,293),(180,350)))
    for k in (1,-1): K[fill(affinity.translate(affinity.scale(seam,k,1,origin=(0,0)),512,0).buffer(8.5,cap_style='flat'))]=1
    # the crest, at the photo's size
    k=1.65; m=nd.gaussian_filter((front(o)-c[0])@(c[1]-c[0])/((c[1]-c[0])**2).sum(),.45); z=nd.map_coordinates(m,[(Y-443)/k+464-.5,(X-618)/k+594.5-.5],order=3); F[(abs(X-618)<48)&(abs(Y-443)<46)&(z>.45)]=1
    return F,K
def GCS(o,c,h):
    """the sun and sea badge, shoulders, and side panels breaking into lines"""
    E=affinity.scale(Point(129.4,190.6).buffer(1,96),57.2,33.2); I=Point(129.4,190.6).buffer(29.6,64); ring=E.difference(I); W=lambda a,b,x0=0,x1=300: box(x0,a,x1,b)
    g=unary_union([ring.intersection(W(0,183.3)),ring.intersection(W(183,192.8,0,129.4)),E.intersection(W(188.3,192.8)),ring.intersection(W(192.7,196.4,129.4)),*[ring.intersection(W(a,b)) for a,b in ((198,202.6),(204,208.2),(209.9,213.8),(215.4,218.9))],E.intersection(W(220.9,230))])
    F=flat(0); F[fill(on_cloth(affinity.affine_transform(g,[2.39,0,0,2.45,-129.4*2.39,396-157.3*2.45])))]=1
    F[(Y<240)&(D>60)&(Y<196+(D-86)*.42)]=1
    solid=curve((370,240),(395,226),(440,214),(500,212),(560,206),(600,200),(650,190),(700,182),(760,180),(850,180),(900,181)); out=curve((370,239),(395,225),(440,211),(500,203),(570,175),(620,140),(660,122),(700,111),(760,106),(800,107),(850,112),(900,118))
    a,b=solid(Y),out(Y); K=flat(0)
    for G in (F,K):
        G[(D>a)&(Y>370)]=1
        for i in range(10):
            f=((i+1)/10)**1.18; at=a+(b-a)*f; w=4.6-2.0*f
            G[(Y>370)&(abs(D-at)<w/2)]=1
    return F,K
def GWS(o,c,h):
    """the big G in outline"""
    p=[(233.5,169),(192,228),*smooth((118,228),(109,232),(101,243),(94,256)),(125,256),*smooth((127,256),(133,252.5),(138,246.5)),(179,246.5),(130,314),(123.5,324)]
    top=[(233.5,169),(120,169),*smooth((120,169),(105,170.5),(87,177),(70,189),(57,205),(49,222),(47,245),(49,262),(56,283),(70,300),(88,314),(106,321.5),(123.5,324))]
    ring=LineString(top+p[::-1][1:]); ring=Polygon(ring.coords); w=1.5
    g=ring.buffer(w,join_style='mitre',mitre_limit=3).difference(ring.buffer(-w,join_style='mitre',mitre_limit=3))
    F=flat(0); F[fill(on_cloth(affinity.affine_transform(g,[2.12,0,0,2.13,-137*2.12,400-167.5*2.13])))]=1
    return F,flat(0)
def HAW(o,c,h):
    """the hawk's head on white, brown shoulders, a gold stripe down the wearer's right side; the places read off the photo"""
    head=smooth((378,569),(380,592),(389,621),(405,649),(425,667))+smooth((425,667),(419.5,646),(423,630),(434,619),(450,608),(481,596.5),(522,595.5),(576,601),(608,609))+smooth((608,609),(558,602),(508,600),(468,604.5),(445,615.5))+smooth((445,615.5),(468,611.5),(495,612.5),(526,620),(558,637),(585,667),(605,705),(616,750),(621.5,791),(623,837),(618,909),(612,1024))+[(800,1024),(800,415)]+smooth((760,407),(724,398),(690,390),(650,386.5),(629,387),(585,395),(540,413),(513,436),(492,465))+smooth((492,465),(458,471),(422,487),(396,513),(381,545),(378,569))
    F=flat(0); F[fill(Polygon(head).buffer(0))]=1
    for a,b in (([(682,439),(700,442),(730,449)],[(730,461),(700,449)]),([(689,482),(712,495),(730,503)],[(730,517),(712,506)]),([(694,541),(703,550)],[(703,558)]),([(680,565),(700,584)],[(700,591)]),
                ([(669,600),(695,655),(711,693),(730,735)],[(730,765),(711,718),(688,660)]),([(653.5,633),(681,687),(701,764),(715,837),(721,957),(722,1024)],[(717,1024),(716,957),(708,846),(695,764),(674.5,687)]),
                ([(620,654.5),(643,703),(657,751),(668,809),(677,864),(687,957),(692,1024)],[(675,1024),(671,957),(665.5,864),(660,809),(652,751),(638.5,705)])):
        F[fill(Polygon(smooth(*a)+smooth(*b,a[0])))]=0
    # the beak and the eye from the drawing: its gold, and the white shut in by it
    art=picked(front(o),c,X); lab,k=nd.label(art[::SS,::SS]!=1); keep=np.zeros(k+1,bool)
    for i,b in enumerate(nd.find_objects(lab)):
        if b[0].start>440 and b[0].stop<625 and b[1].start>400 and b[1].stop<642: keep[i+1]=True
    m=nd.binary_dilation(keep[lab],iterations=2).repeat(SS,0).repeat(SS,1)&(art!=1)&(Y<611); F[m]=art[m]
    # brown from the collar down the armhole and the side, the gold outside it to the seam
    F[X<curve((100,405),(115,401),(139,378),(168,367),(200,362),(232,353),(268,342),(300,332),(322,328),(354,330),(395,335),(449,341),(472,344),(556,349),(601,345),(628,344),(660,350),(696,360),(737,367),(769,370),(809,380),(864,405),(955,460))(Y)]=1
    F[(Y>345)&(X<curve((345,305),(382,310),(427,315),(472,319),(556,332),(601,338),(637,338),(669,336),(710,330),(760,325),(791,325),(837,330),(882,334),(924,340))(Y))]=2
    # his left shoulder is brown and fades to nearly white above the head
    right=curve((100,592),(129,609),(144,630),(161,645),(187,657),(232,670),(277,681),(318,686),(359,688),(420,687))
    m=(Y<425)&(X>right(Y))&(F==0); fade=np.interp(np.arange(N)+.5,(285,335,400),(0,.5,.8))[:,None,None]
    new=paint(F,c)+m.reshape(N,SS,N,SS).mean((1,3))[...,None]*(c[1]-c[0])*(1-fade)
    K=flat(0); K[Y<np.interp(D,(0,95,105,120,140,165,188,205,260),(0,120,150,161,177,195,206,213,230))]=1
    return new,paint(K,c)
def MEL(o,c,h):
    F=(Y<417-.573*abs(S)).astype(int)
    q=[LineString(p).buffer(1.7,join_style='mitre') for p in ([(-8.5,12),(-8.5,-11.5),(0,4),(8.5,-11.5),(8.5,12)],[(13.5*np.cos(a),10.5*np.sin(a)) for a in np.linspace(.75,2*np.pi-.75,40)])]
    F[fill(on_cloth(affinity.translate(unary_union(q),228,787)))]=1; return F,(Y<248).astype(int)
def PAD(o,c,h):
    """black and teal Vs and the bib"""
    v=Y+1.85*abs(X-511); F=flat(0); F[(v>522)&(v<638)]=1; F[(v>399)&(v<511)]=2
    F[(Y<229)&(D<38+(229-Y)*.79)]=1
    return F,flat(0)
def WCE(o,c,h):
    """the home wings in blue on gold; the eagle's head from the drawing, moved to the middle"""
    F,K,e,_=R.WCE(np.asarray(h['WCE']),h['cols WCE']); m=picked(front(o),c,X-32)==1; w=(X>378)&(X<660)&(Y>402)&(Y<628)
    lab,n=nd.label(m[::SS,::SS]); s=nd.find_objects(lab); keep=np.zeros(n+1,bool)
    for k,b in enumerate(s):
        if b[0].start>=405 and b[0].stop<=625 and b[1].start>=386 and b[1].stop<=655: keep[k+1]=True
    F[nd.binary_dilation(keep[lab],iterations=1).repeat(SS,0).repeat(SS,1)&m&w]=1
    return F,K
def WBD(o,c,h):
    """the dog across the front on a red, white and blue band; the collar white at the front, blue round the back"""
    F=flat(0); F[Y>=628-.09*S]=2; F[Y>=776-.075*S]=0; F[Y>=809-.05*S]=1
    K=flat(0); K[Y>=628+.09*S]=2; K[Y>=776+.075*S]=0; K[Y>=809+.05*S]=1
    # the drawing's dog was traced side on: its places across, against the photo's
    old=PchipInterpolator([300,452,503,549,590,612,655,677,709,722,800],[230,384,440,487,533,567,628,656,720,760,1000]); art=picked(front(o),c,old(X),soft=1.)
    dark=(art==3)&(Y>425)&(X>440)&(X<727); first=np.where(dark.any(1),dark.argmax(1),9999)[:,None]; last=nd.grey_closing(np.where(dark.any(1),dark.shape[1]-1-dark[:,::-1].argmax(1),-1),size=60*SS)[:,None]; first=-nd.grey_closing(-first[:,0],size=20*SS)[:,None]; right=curve((497,677),(520,686),(545,693),(570,699),(600,704),(625,708),(645,708),(680,704),(712,697),(735,695),(760,700),(775,705),(790,701),(805,695),(1024,695)); last=np.where(Y[:,:1]>497,right(Y[:,:1])*SS,last); j=np.arange(N*SS)[None]
    m=(j>=first)&(j<=last)&(Y>425); F[m]=art[m]; F[m&(Y>560)&(Y<712)&(X>right(Y)-14)&(art==3)]=0; F[(Y>497)&(Y<712)&(abs(X-right(Y))<np.interp(Y,[497,520,690,712],[2.,3.4,3.4,2.]))]=3
    # the collar, 3 cm on the cloth: blue with a red inside edge, round the back and down to the white front
    m=(Y<190)&(D>75+(Y-169)*.48); F[m&(D<512-curve((140,377),(152,380),(157,381),(162,383.5),(167,389),(172,399),(177,409),(182,418),(187,425),(192,432))(Y))]=1
    F[m&(D<512-curve((135,407),(140,408.7),(145,409.8),(150,411),(155,415.1),(160,422),(165,430.5),(170,440.1),(180,468))(Y))]=2
    K[(D<134)&(Y<curve((0,155),(24,154.5),(52,152.5),(84,149.5),(100,149),(108,150),(116,152),(124,154.5),(140,157))(D))]=1
    K[(D<120)&(Y<curve((0,131.4),(36,131),(52,129.3),(76,128),(92,130.5),(100,135),(108,139),(120,142))(D))]=2
    return F,K
def run(pic,orig,home):
    here=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','..','..','data'); A=np.asarray(Image.open(pic).convert('RGB')).copy(); O=np.asarray(Image.open(orig).convert('RGB')).astype(float); H=np.asarray(Image.open(home).convert('RGB')).astype(float)
    cell=lambda P,r: P[int(r['cell'])//4*N:int(r['cell'])//4*N+N,int(r['cell'])%4*2*N:int(r['cell'])%4*2*N+2*N]
    colours=lambda r: [R.rgb(q) for q in r['colours'].split(';')]; h={}
    for r in csv.DictReader(open(os.path.join(here,'kits_today.csv'))): h[r['code']]=cell(H,r); h['cols '+r['code']]=colours(r)
    only=sys.argv[4].split(',') if len(sys.argv)>4 else None
    for r in csv.DictReader(open(os.path.join(here,'kits_clash.csv'))):
        k=r['code']
        if k not in globals() or (only and k not in only): continue
        wear(k); got=globals()[k](cell(O,r),colours(r),h); new=np.concatenate([paint(q,colours(r)) if q.ndim==2 else q for q in got[:2]],1)
        cell(A,r)[:]=new.round().astype('u1'); print(k,flush=True)
    Image.fromarray(A).save(pic,compress_level=6)
if __name__=='__main__': run(*sys.argv[1:4])
