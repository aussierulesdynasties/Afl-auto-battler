# Optus Stadium exterior from measured geometry (geom.json). Usage: python3 build.py -- OUTGLB OUTBLEND (pip bpy)
# The model's source, moved here from .claude/review/optus/scripts/build.py (#1867) for the rebuild to the MCG standard
# (docs/MCG_STANDARD.md). It still reads that folder's geom.json and hand-painted tex/. Changed for the rebuild:
#  - the bronze ribbon's top (facade.json `top`), measured from 12 Google Earth facade views: tall north and south,
#    dipping to 22 m over the east entrance's tall glass, 29 m in the west (#1867 had it low from south-east to west);
#  - the bronze bows out 1.2 m at mid-height, as it does;
#  - the name signs where the real ones are (facade.json `signs`), each a 32 m drop from the bronze's top, letters near it;
#  - the export leaves the 3D seats out (they ship as seats_*.bin, checked by tools/grounds/seat_check.gd).
import bpy,bmesh,sys,math,json,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from mathutils import Vector
A=sys.argv[sys.argv.index('--')+1:];dst,blend=A[0],A[1]
me_dir=os.path.dirname(os.path.abspath(__file__))
here=os.path.join(me_dir,'..','..','..','.claude','review','optus','scripts')
J=json.load(open(os.path.join(here,'geom.json')));TX=os.path.join(here,'..','tex');TI=json.load(open(os.path.join(TX,'info.json')));BH=TI['bronze_h_m'];GH=30.0   # glass UV height: one 30 m drop (bronze.py draws the glass), no repeat over the east dip
FJ=json.load(open(os.path.join(me_dir,'facade.json')))
def _paint_names_once():
    """Guard (13 Dec): every paint index name (M + a capital or digit) is assigned once at this file's top level, loops
    included. Twice, a new paint took a name already in use and a later step drew the wrong paint (upper treads in the
    tunnel room's paint; the suite slabs with the roof slot's leaned normals)."""
    import ast,collections,re
    seen=collections.defaultdict(list)
    def names(t):
        if isinstance(t,ast.Name):yield t.id
        elif isinstance(t,(ast.Tuple,ast.List)):
            for e in t.elts:yield from names(e)
    class V(ast.NodeVisitor):
        def visit_FunctionDef(self,n):pass
        def visit_Lambda(self,n):pass
        def visit_Assign(self,n):
            for t in n.targets:
                for nm in names(t):
                    if re.match(r'^M[A-Z0-9][A-Za-z0-9_]*$',nm):seen[nm].append(n.lineno)
            self.generic_visit(n)
    V().visit(ast.parse(open(os.path.abspath(__file__),encoding='utf-8').read()))
    dup={k:v for k,v in seen.items() if len(v)>1}
    assert not dup,'paint index names assigned more than once (name: lines): %s'%dup
_paint_names_once()
import numpy as _np0
bpy.ops.wm.read_factory_settings(use_empty=True)
me=bpy.data.meshes.new('optus');ob=bpy.data.objects.new('optus',me);bpy.context.scene.collection.objects.link(ob)
def mat(name,rough=0.8,metal=0.0,mr=None,tex=None):
    m=bpy.data.materials.new(name);m.use_nodes=True;nt=m.node_tree;b=nt.nodes['Principled BSDF']
    t=nt.nodes.new('ShaderNodeTexImage');t.image=bpy.data.images.load(os.path.join(TX,(tex or name)+'.png'))
    nt.links.new(t.outputs['Color'],b.inputs['Base Color']);b.inputs['Roughness'].default_value=rough;b.inputs['Metallic'].default_value=metal
    if mr:   # a metal-roughness map (glTF: green roughness, blue metalness), bronze.py
        q=nt.nodes.new('ShaderNodeTexImage');q.image=bpy.data.images.load(os.path.join(TX,mr+'.png'));q.image.colorspace_settings.name='Non-Color'
        sp=nt.nodes.new('ShaderNodeSeparateColor');nt.links.new(q.outputs['Color'],sp.inputs['Color'])
        nt.links.new(sp.outputs['Green'],b.inputs['Roughness']);nt.links.new(sp.outputs['Blue'],b.inputs['Metallic'])
    m.use_backface_culling=False;me.materials.append(m);return len(me.materials)-1
MB=mat('bronze',0.55,0.3,'bronze_mr');MG=mat('glass',0.3,0.0);MS=mat('seats');MR=mat('roof',0.6);MW=mat('white',0.5);MU=mat('under')
MC=mat('concrete');MT=mat('terrace');MP=mat('plaza');MD=mat('deck');MK=mat('clad',0.4,0.4);MKL=mat('clad',0.85,0.0);MX=mat('dark')
MPW=mat('podwall');MLV=mat('louvre',0.5);MBN=mat('bench');MAI=mat('aisle');MRS=mat('riser')
bm=bmesh.new();uv=bm.loops.layers.uv.new('UVMap');LEDGE=bm.faces.layers.int.new('ledge')   # fin ledges: shaded as the facade (below)

import shape as SH
V2=lambda p:Vector((p[0],p[1],0))
def face(vs,mi,uvs=None,want=None):
    f=bm.faces.new(vs);f.material_index=mi;f.normal_update()
    if want is not None and f.normal.dot(want)<0:f.normal_flip()
    if uvs:
        for l in f.loops:l[uv].uv=uvs[vs.index(l.vert)]
    return f
def P(v,z):return bm.verts.new((v.x,v.y,z))
def arcs(R):
    s=[0.0]
    for i in range(N):s.append(s[-1]+(R[(i+1)%N]-R[i]).length)
    return s
def wall(R,z0f,z1f,mi,um,vm,outward=True,ctr=Vector((0,0,0)),sel=None):
    s=arcs(R);lo=[P(R[i],z0f(i)) for i in range(N)];hi=[P(R[i],z1f(i)) for i in range(N)]
    for i in range(N):
        if sel and not sel(i):continue
        j=(i+1)%N;cc=(R[i]+R[j])/2-ctr;w=Vector((cc.x,cc.y,0)).normalized()*(1 if outward else -1)
        face([lo[i],lo[j],hi[j],hi[i]],mi,[(s[i]/um,z0f(i)/vm),(s[i+1]/um,z0f(j)/vm),(s[i+1]/um,z1f(j)/vm),(s[i]/um,z1f(i)/vm)],w)
def flat(Ra,za,Rb,zb,mi,sc=10.0,up=True,sel=None):
    a=[P(Ra[i],za(i)) for i in range(N)];b=[P(Rb[i],zb(i)) for i in range(N)]
    for i in range(N):
        if sel and not sel(i):continue
        j=(i+1)%N;vs=[a[i],a[j],b[j],b[i]];face(vs,mi,[(v.co.x/sc,v.co.y/sc) for v in vs],Vector((0,0,1 if up else -1)))
def tube(a,b,r,mi):
    d=(b-a);L=d.length
    if L<1e-3:return
    d.normalize();up=Vector((0,0,1)) if abs(d.z)<0.9 else Vector((1,0,0));x=d.cross(up).normalized()*r;y=d.cross(x).normalized()*r
    ca=[bm.verts.new(a+x*sx+y*sy) for sx,sy in((1,1),(-1,1),(-1,-1),(1,-1))];cb=[bm.verts.new(b+x*sx+y*sy) for sx,sy in((1,1),(-1,1),(-1,-1),(1,-1))]
    for q in range(4):
        r2=(q+1)%4;w=((ca[q].co+ca[r2].co)/2-a).normalized()
        face([ca[q],ca[r2],cb[r2],cb[q]],mi,[(q/4,0),((q+1)/4,0),((q+1)/4,L/4),(q/4,L/4)],w)
def cyl(cx,cy,z0,z1,r,mi,n=12,smooth=False):
    ring=[(cx+r*math.cos(2*math.pi*k/n),cy+r*math.sin(2*math.pi*k/n)) for k in range(n)]
    if smooth:   # round (13 Dec, 43fdc94f 15:13: the columns were faceted, each face lit flat): shared corners, smooth shading
        lo_=[bm.verts.new((x_,y_,z0)) for x_,y_ in ring];hi_=[bm.verts.new((x_,y_,z1)) for x_,y_ in ring]
        for k in range(n):
            q=(k+1)%n;w=Vector(((ring[k][0]+ring[q][0])/2-cx,(ring[k][1]+ring[q][1])/2-cy,0)).normalized()
            face([lo_[k],lo_[q],hi_[q],hi_[k]],mi,[(k/n,0),((k+1)/n,0),((k+1)/n,1),(k/n,1)],w).smooth=True
        return
    for k in range(n):
        a_,b_=ring[k],ring[(k+1)%n];w=Vector(((a_[0]+b_[0])/2-cx,(a_[1]+b_[1])/2-cy,0)).normalized()
        face([bm.verts.new((a_[0],a_[1],z0)),bm.verts.new((b_[0],b_[1],z0)),bm.verts.new((b_[0],b_[1],z1)),bm.verts.new((a_[0],a_[1],z1))],mi,[(k/n,0),((k+1)/n,0),((k+1)/n,1),(k/n,1)],w)
MST=mat('steel',0.6,0.0)   # steel.png (bronze.py): light grey; metallic picked up the sky and turned them blue
# ---------------------------------------------------------------------------------------------------------------
# The plan (2026-11-22 rebuild): every ring is an exact offset of ONE smooth curve, the roof's outer edge as traced
# from six calibrated Google Earth nadir shots (shape.py, fit 0.09 m RMS). The ring is cut at the 50 trusses
# (LSAA: fifty cantilevers; found on Google Earth square to the edge) and each bay into K equal arcs, so the
# trusses, the bays and every ring's vertices line up radially. No vertex comes from a hand-traced polygon.
# Heights: the roof edge from Google Earth's own height readout (41-43 m; published "42m-high"), the facade from
# 1,080 Google Earth hover points on 12 oblique views (survey/fac_coef.npy: offset from the edge by height and
# bearing, 0.55 m RMS), the bronze's top from 60 readings off those views (facade.json).
NB=SH.NBAY;K=16;N=NB*K
_ss=[];_ts=[float(SH.truss_s(b)) for b in range(NB)]+[float(SH.truss_s(0))+SH.PERIMETER]
for b in range(NB):
    for k in range(K):_ss.append(_ts[b]+(_ts[b+1]-_ts[b])*k/K)
TH=[float(SH.th_at_s(s)) for s in _ss]
EP=SH.edge_xy(_np0.array(TH));EN=SH.edge_normal(_np0.array(TH))
CP=[(90.0-math.degrees(t))%360.0 for t in TH]   # compass bearing of each vertex
def CI(c):
    """index of the vertex nearest compass bearing c"""
    d=[min(abs(x-c),360-abs(x-c)) for x in CP];return int(_np0.argmin(d))
def ARC(c0,c1):
    """vertex indices from bearing c0 round to c1, in index order (bearing falling, clockwise seen from above)"""
    i=CI(c0);j=CI(c1);out=[i]
    while i!=j:i=(i+1)%N;out.append(i)
    return out
def CIN(c,a,b):
    """bearing c inside the clockwise arc from a down to b (a > b in falling order)"""
    return ((a-c)%360.0)<=((a-b)%360.0)
def RING(d):
    """ring of N points d(i) m outside the roof edge along its normal (negative: inside)"""
    return [Vector((EP[i][0]+d(i)*EN[i][0],EP[i][1]+d(i)*EN[i][1],0.0)) for i in range(N)]
def per(table):
    """periodic linear interpolation of {bearing: value}"""
    k=_np0.array(sorted((float(a),float(v)) for a,v in table.items()));x=_np0.concatenate([k[:,0]-360,k[:,0],k[:,0]+360]);y=_np0.tile(k[:,1],3)
    return lambda c:float(_np0.interp(c,x,y))
# roof edge height and the facade offset surface
ZEDGE=[float(SH.edge_z(t)) for t in TH]
ZF_=[z+0.2 for z in ZEDGE];ZS_=[z-1.2 for z in ZF_];ZGT_=[z-3.4 for z in ZS_]   # fascia top, soffit, glass head
_FC=_np0.load(os.path.join(me_dir,'survey','fac_coef.npy'));_FK=_np0.array([0,5,9,13,17,21,25,29,33,37,41.0])
def FAC(i,h):
    t=TH[i];hat=_np0.clip(1-abs(h-_FK)/4.0,0,None);fs=[1.0]
    for n in range(1,4):fs+=[math.cos(n*t),math.sin(n*t)]
    return float(min(6.0,max(-2.0,(hat[:,None]*_np0.array(fs)[None,:]).ravel()@_FC)))
def FP(i,h,dd=0.0):
    d=FAC(i,h)+dd;return Vector((EP[i][0]+d*EN[i][0],EP[i][1]+d*EN[i][1],h))
RF=RING(lambda i:0.0)
# the bronze's top (facade.json `top`, 60 Google Earth readings) and foot
_top=per(FJ['top']);HB=[_top(c) for c in CP]
# the bronze's foot (Google Earth facade views): low on the street side north and north-east, lifted over the
# east lobby's tall glass, over a dark glazed storey on the podium west and south
_zv=per({0:6.0,30:6.5,46:7.0,100:7.5,130:8.5,160:9.0,190:10.0,220:10.5,250:11.0,280:13.0,300:13.0,320:10.0,340:7.0})
_lb=FJ['lobby'];LOB=[max(0.0,min(1.0,(_lb['half_deg']+_lb['ramp_deg']-min(abs(c-_lb['centre']),360-abs(c-_lb['centre'])))/_lb['ramp_deg'])) for c in CP]
ZV=[_zv(c)+(_lb['top_m']-_zv(c))*LOB[i] for i,c in enumerate(CP)]
# podium: deck edge and height by bearing from 784 Google Earth hovers (survey/podium.json): ~7 m from the
# south-east (100) round the south and west, 6 m north-west, falling to 3.5 m at 340; the north and east stand at
# street level
PJ=json.load(open(os.path.join(me_dir,'survey','podium.json')))
PODB,PODA=float(PJ['arc'][0]),float(PJ['arc'][1])
_pe=per({k:v[0] for k,v in PJ['edge'].items()});_zd=per({k:v[1] for k,v in PJ['edge'].items()})
ZD=[_zd(c) if CIN(c,PODA,PODB) else 0.0 for c in CP]
POD=RING(lambda i:_pe(CP[i]))
INPOD=[CIN(c,PODA,PODB) for c in CP]
NAMES=FJ['signs']
def _sign_at(c,w):
    i0=CI(c);return (i0-w//2)%N,(i0-w//2)%N+w
SG={'sign_a_%d'%k:_sign_at(float(c),FJ['sign_segments']*2) for k,c in enumerate(NAMES)}
TI['signs']=SG
c=lambda z:(lambda i:z)
MEN=mat('entrance',0.12,0.1);MCO=mat('column',0.5);MXG=mat('storey',0.2,0.1);SMA=mat('sign_a',0.55,0.3,'sign_a_mr')
# S3 (photo 2a): the decks inside the bowl are dark recesses (70/65/61) under pale grey concrete fronts (180/171/160),
# not blue glass under white (storey and white stay on the outer podium, which shares them). The big screens: a black
# face (material "screen": the match lays the game's own scoreboard over it, Oval3DScreens) in a dark grey frame.
MRC=mat('optus_recess',0.9);_msu=bpy.data.materials['optus_recess'].copy();_msu.name='optus_suite';me.materials.append(_msu);MSU=len(me.materials)-1   # the suites' back walls: the recess paint, lit after dark (GroundModels NIGHT_GLOW)
MPS=mat('optus_slab',0.75);MSCR=mat('screen',0.4);MSF=mat('screen_frame',0.6)
# S3 r2b, each paint = photo 2a's measured median / the shaded stand's measured response (2.35 in 8-bit, s3/r2b):
# (MBG: MGT is the gantry's, line ~571)
# under each screen a dark void (2a 74/71/72) and two dark grey supports (102/97/100); the glazed band above the upper
# tier's top seats (143/173/189) and beside each screen (172/191/203), their grey frames (81/91/95), grey V struts.
MVD=mat('screen_void',0.95);MPR=mat('screen_pier',0.7);MBG=mat('optus_bandglass',0.3);MGW=mat('optus_wingglass',0.3,tex='optus_wing')
MOR=mat('optus_rail',0.5);MSG=mat('optus_strut',0.5)
# S3 r2: the upper tier's treads and risers, plain dark (photo 2a: dark row gaps between the seat rows, 78-99 grey-brown;
# the photo stand texture there showed pale between rows)
MTR=mat('optus_tread',0.9)
def quad_strip(A,B,mi,uvA,uvB,want,sel=None):
    """faces between two rows of verts A[i], B[i] (closed ring)"""
    for i in range(N):
        if sel and not sel(i):continue
        j=(i+1)%N;face([A[i],A[j],B[j],B[i]],mi,[uvA(i),uvA(j,True),uvB(j,True),uvB(i)],want(i))
OUT=lambda i:Vector((EN[i][0]+EN[(i+1)%N][0],EN[i][1]+EN[(i+1)%N][1],0)).normalized()
sF=arcs([FP(i,20.0) for i in range(N)]);BAY2=2*sF[N]/NB
# --- podium: wall from the ground to the deck, deck out to the facade's foot
podsel=lambda i:INPOD[i] and INPOD[(i+1)%N]
wall(POD,c(0.0),lambda i:ZD[i],MPW,TI['podwall_m'][0],TI['podwall_m'][1],sel=podsel)
flat(POD,lambda i:ZD[i],[FP(i,ZD[i]) for i in range(N)],lambda i:ZD[i],MT,TI['terrace_m'],sel=podsel)
for e in (CI(PODA),CI(PODB)):   # end walls where the podium stops
    t=Vector((-EN[e][1],EN[e][0],0));a_=POD[e];b_=FP(e,0.0)
    face([P(a_,0),P(b_,0),P(b_,ZD[e]),P(a_,ZD[e])],MPW,[(0,0),(1,0),(1,1.6),(0,1.6)],t)
# --- the storey under the bronze: dark glazing with white posts from the deck (or street) to the bronze's foot,
# set 0.6 m back; on the east lobby the tall entrance glass, 1.1 m back (Google Earth hover: -1.1 m)
BASE=[ZD[i] for i in range(N)]
GLb=[P(FP(i,BASE[i],-0.6-0.5*LOB[i]),BASE[i]) for i in range(N)]
GLt=[P(FP(i,ZV[i],-0.6-0.5*LOB[i]),ZV[i]) for i in range(N)]
for i in range(N):
    j=(i+1)%N;mi=MEN if LOB[i]>0.5 else MXG;h0,h1=(16.0,0.0) if mi==MEN else (6.0,0.0)
    face([GLb[i],GLb[j],GLt[j],GLt[i]],mi,[(sF[i]/BAY2,BASE[i]/h0),(sF[i+1]/BAY2,BASE[j]/h0),(sF[i+1]/BAY2,ZV[j]/h0),(sF[i]/BAY2,ZV[i]/h0)],OUT(i))
# soffit under the bronze's foot, from the storey glass out to the bronze
BF=[P(FP(i,ZV[i]),ZV[i]) for i in range(N)]
for i in range(N):
    j=(i+1)%N;face([GLt[i],GLt[j],BF[j],BF[i]],MX,[(0,0),(1,0),(1,1),(0,1)],Vector((0,0,-1)))
for i in range(0,N,K//2):   # posts every half bay in the storey (Google Earth: white posts under the bronze)
    o_=-0.6-0.5*LOB[i]+(0.22 if LOB[i]<0.5 else 0.3)   # in front of the glass all the way up: the facade leans
    tube(FP(i,BASE[i],o_),FP(i,ZV[i],o_),0.18 if LOB[i]<0.5 else 0.25,MCO)
# --- bronze: BROWS rows from its foot to its top, each vertex on the measured facade surface
BROWS=14
BR=[[P(FP(i,ZV[i]+(HB[i]-ZV[i])*k/BROWS),ZV[i]+(HB[i]-ZV[i])*k/BROWS) for i in range(N)] for k in range(BROWS+1)]
BR[0]=BF
_inside=lambda a0,a1,i:(a0<=i<a1) or (a0<=i+N<a1)
# The bronze's horizontal anodised fins, as geometry: one fin every FIN_P down from the bronze's top (the texture's
# rows, bronze.py ROWS), each a blade leaning FIN_D out to its top edge with a level ledge back to the wall, so every
# fin throws its own shadow line. Every second facade vertex (3.1 m chords, 9 mm sag on the drum), plus the signs' ends.
FIN_P=BH/66;FIN_D=0.07
_fi=sorted(set(range(0,N,2))|{a%N for ab in SG.values() for a in ab})
NFR=int(math.ceil(max(HB[i]-ZV[i] for i in range(N))/FIN_P))+1
_fz=lambda m,i:max(ZV[i],HB[i]-m*FIN_P)
FIN=[{i:(P(FP(i,_fz(m,i)),_fz(m,i)),P(FP(i,_fz(m,i),FIN_D),_fz(m,i))) for i in _fi} for m in range(NFR+1)]
def _fuv(i,z,sg):
    if not sg:return (sF[i]/BAY2 if i or sg else 0.0,1-(HB[i]-z)/BH)
    a0,a1=SG[sg];ii=i if i>=a0 else i+N;return ((ii-a0)/(a1-a0),1-(HB[i]-z)/FJ['sign_drop_m'])
for q in range(len(_fi)):
    i=_fi[q];j=_fi[(q+1)%len(_fi)];jn=j if j>i else N   # arclength index for the wrap
    sg=[k for k,(a0,a1) in SG.items() if _inside(a0,a1,i)];sg=sg[0] if sg else None
    w=OUT(i);mi=SMA if sg else MB
    def uv_(ix,z):
        u,v=_fuv(ix%N,z,sg)
        if not sg and ix==N:u=sF[N]/BAY2
        return (u,v)
    for m in range(NFR):
        zli,zlj,zhi,zhj=_fz(m+1,i),_fz(m+1,j),_fz(m,i),_fz(m,j)
        if zhi-zli<1e-4 and zhj-zlj<1e-4:continue
        lo,hi=FIN[m+1],FIN[m]
        _b=face([lo[i][0],lo[j][0],hi[j][1],hi[i][1]],mi,[uv_(i,zli),uv_(jn,zlj),uv_(jn,zhj),uv_(i,zhi)],w)
        _b[LEDGE]=i+1
        # The ledge's UVs sit inside its own fin's row (not on the row boundary, where half its pixels took the row
        # above), with a real height so the texture's mip level is chosen right.
        _l=face([hi[i][1],hi[j][1],hi[j][0],hi[i][0]],mi,[uv_(i,zhi-0.06*FIN_P),uv_(jn,zhj-0.06*FIN_P),uv_(jn,zhj-0.25*FIN_P),uv_(i,zhi-0.25*FIN_P)],Vector((0,0,1)))
        _l[LEDGE]=i+1   # which facade segment, for its outward normal
# --- glass band from the bronze's top to the glass head, on the same surface
GROWS=10
GR=[BR[BROWS]]+[[P(FP(i,HB[i]+(ZGT_[i]-HB[i])*k/GROWS),HB[i]+(ZGT_[i]-HB[i])*k/GROWS) for i in range(N)] for k in range(1,GROWS+1)]
sGL=arcs([FP(i,30.0) for i in range(N)]);BAYG=2*sGL[N]/NB
for i in range(N):
    j=(i+1)%N;w=OUT(i)
    for k in range(GROWS):
        za=lambda q,kk:HB[q]+(ZGT_[q]-HB[q])*kk/GROWS
        face([GR[k][i],GR[k][j],GR[k+1][j],GR[k+1][i]],MG,[(sGL[i]/BAYG,1-(ZS_[i]-za(i,k))/GH),(sGL[i+1]/BAYG,1-(ZS_[j]-za(j,k))/GH),(sGL[i+1]/BAYG,1-(ZS_[j]-za(j,k+1))/GH),(sGL[i]/BAYG,1-(ZS_[i]-za(i,k+1))/GH)],w)
# --- the dark open strip under the fascia: glass head ledge back to a dark wall 5 m behind the roof's edge,
# white posts at the trusses (Google Earth: slim white posts in a dark strip between the glass and the fascia).
# Depth: 53 oblique hover hits at 37-41 m inside the strip read d -2.5 to -7.3 m, median -4.8 (2026-11-22).
REC=RING(lambda i:-5.0)
# The strip's wall and its ledge have their own materials ("strip", "ledge"): the game draws them, and the glass, from
# outside only (Oval3DTurf.ONE_SIDED), so from inside the bowl the sky shows under the roof as in photo 2a.
MSTR=mat('strip',tex='dark');MLDG=mat('ledge',0.5,tex='white')
ga=GR[GROWS];ra=[P(REC[i],ZGT_[i]) for i in range(N)];rb=[P(REC[i],ZS_[i]) for i in range(N)]
for i in range(N):
    j=(i+1)%N
    face([ga[i],ga[j],ra[j],ra[i]],MLDG,[(0,0),(1,0),(1,1),(0,1)],Vector((0,0,1)))
    face([ra[i],ra[j],rb[j],rb[i]],MSTR,[(0,0),(1,0),(1,1),(0,1)],OUT(i))
# (no ceiling over the strip: from inside, photo 2a shows sky up to the roof's arched lower edge, and the fabric's
# underside covers it from outside below)
# Under each arch foot a white V and a post: two struts from the truss strip's outer corners and one from its middle
# meet in front of the glass ~3.7 m lower (photo 2a far end at 3x: the legs drop ~30 px, converging, to the stand's back)
for b in range(NB):
    i=b*K;sd=Vector((-EN[i][1],EN[i][0],0));zb=max(HB[i]+0.3,ZGT_[i]-2.8);q=FP(i,zb,-0.8);bot=Vector((q.x,q.y,zb))
    zf=ZF_[i]-3.67;ft=Vector((EP[i][0]-0.4*EN[i][0],EP[i][1]-0.4*EN[i][1],zf))
    for sg in(-1,1):tube(bot,ft+sd*sg*2.2,0.16,MSG)   # r2b: grey, as 2a's (white in r2)
    tube(bot,ft,0.13,MSG)
MFAS=mat('fascia',0.5,tex='white')   # drawn from outside only (Oval3DTurf.ONE_SIDED): from inside it would close the arches
wall(RF,lambda i:ZS_[i],lambda i:ZF_[i],MFAS,1e6,1e6)
# --- glazing frames as geometry; the glass textures (bronze.py glass, storey, entrance) carry only the glass's tone.
# Glass band over the bronze: a white head rail under the glass head, a pale louvre band at the foot of each 2.2 m
# floor and mullions every 1.63 m (Google Earth 060/000), all standing proud of the glass. Storey under the bronze:
# a head rail and mullions every 2.0 m in front of the dark glass. East lobby: transoms every 2.5 m.
import bisect as _bis
def _mullions(zlo,zhi,off,step,r,mi,sel=lambda i:True,nseg=3):
    t=step/2
    while t<sF[N]:
        i=min(N-1,_bis.bisect(sF,t)-1);j=(i+1)%N;f=(t-sF[i])/max(1e-9,sF[i+1]-sF[i])
        if sel(i):
            pts=[]
            for q in range(nseg+1):
                z=(zlo(i)+(zhi(i)-zlo(i))*q/nseg)*(1-f)+(zlo(j)+(zhi(j)-zlo(j))*q/nseg)*f
                pts.append(FP(i,z,off(i)).lerp(FP(j,z,off(j)),f))
            for a_,b_ in zip(pts,pts[1:]):tube(a_,b_,r,mi)
        t+=step
def _hband(z0f,z1f,back,front,mi,sel):
    """A band between z0f(i) and z1f(i) standing from offset back(i) out to front(i): face, top and underside."""
    fb=[P(FP(i,z0f(i),front(i)),z0f(i)) for i in range(N)];ft=[P(FP(i,z1f(i),front(i)),z1f(i)) for i in range(N)]
    bb=[P(FP(i,z0f(i),back(i)),z0f(i)) for i in range(N)];bt=[P(FP(i,z1f(i),back(i)),z1f(i)) for i in range(N)]
    for i in range(N):
        j=(i+1)%N
        if not sel(i):continue
        face([fb[i],fb[j],ft[j],ft[i]],mi,[(0,0),(1,0),(1,1),(0,1)],OUT(i))
        face([ft[i],ft[j],bt[j],bt[i]],mi,[(0,0),(1,0),(1,1),(0,1)],Vector((0,0,1)))
        face([bb[i],bb[j],fb[j],fb[i]],mi,[(0,0),(1,0),(1,1),(0,1)],Vector((0,0,-1)))
_g0=lambda i:0.0;_gf=lambda i:0.12
_hband(lambda i:ZGT_[i]-0.4,lambda i:ZGT_[i],_g0,_gf,MW,lambda i:True)                 # head rail
for m in range(1,12):                                                                   # louvre band at each floor foot
    zf=lambda i,m=m:ZGT_[i]-0.4-2.2*m
    _hband(zf,lambda i,m=m:ZGT_[i]-0.4-2.2*m+0.44,_g0,_gf,MST,lambda i,m=m:zf(i)>HB[i]+0.15 and zf((i+1)%N)>HB[(i+1)%N]+0.15)
_mullions(lambda i:HB[i],lambda i:ZGT_[i]-0.4,lambda i:0.05,1.625,0.05,MST)
_st=lambda i:LOB[i]<=0.5 and LOB[(i+1)%N]<=0.5
_sb=lambda i:-0.6-0.5*LOB[i]
_hband(lambda i:ZV[i]-0.25,lambda i:ZV[i],_sb,lambda i:_sb(i)+0.1,MW,_st)              # storey head rail
_mullions(lambda i:BASE[i],lambda i:ZV[i]-0.25,lambda i:_sb(i)+0.05,2.03,0.04,MST,_st,1)
for m in range(1,7):                                                                    # east lobby transoms
    _hband(lambda i,m=m:2.5*m-0.06,lambda i,m=m:2.5*m+0.06,_sb,lambda i:_sb(i)+0.1,MW,
           lambda i,m=m:not _st(i) and 2.5*m+0.1<ZV[i] and 2.5*m+0.1<ZV[(i+1)%N] and 2.5*m>BASE[i]+0.1)
# --- west canopy (Google Earth views 180/210: a white ledge at ~25 m over a terrace, bearings 238-280)
# --- the west bronze volume (survey/west_volume.json, 720 Google Earth hovers): bronze face out to 16 m from the roof
# edge between 12.5 m and its flat top at 24.2 m, white canopy round the top edge, a glazed storey 2.5 m back below
WJ=json.load(open(os.path.join(me_dir,'survey','west_volume.json')))
_wf=per({k:v for k,v in WJ['face'].items()});_wk=sorted(float(k) for k in WJ['face'])
_wsi=per({k:v for k,v in WJ['storey_in_by_bearing'].items()})   # the storey's set-back, measured by bearing
ZW0,ZW1=WJ['z_storey'],WJ['z_top']
WSEL=[CIN(c,_wk[-1],_wk[0]) and _wf(c)>FAC(i,18.0)+0.3 for i,c in enumerate(CP)]
WV=[i for i in ARC(_wk[-1],_wk[0]) if WSEL[i]]
def _wp(i,d,z):return Vector((EP[i][0]+d*EN[i][0],EP[i][1]+d*EN[i][1],z))
_ws=_np0.concatenate([[0.0],_np0.cumsum([(_wp(a,_wf(CP[a]),0)-_wp(b,_wf(CP[b]),0)).length for a,b in zip(WV,WV[1:])])])
for k,(a,b) in enumerate(zip(WV,WV[1:])):
    da,db=_wf(CP[a]),_wf(CP[b]);ua,ub=_ws[k]/BAY2,_ws[k+1]/BAY2   # bronze texture at the facade's scale (BAY2 wide, BH high)
    n_=OUT(a)
    face([P(_wp(a,da,0),ZW0),P(_wp(b,db,0),ZW0),P(_wp(b,db,0),ZW1),P(_wp(a,da,0),ZW1)],MB,[(ua,0),(ub,0),(ub,(ZW1-ZW0)/BH),(ua,(ZW1-ZW0)/BH)],n_)
    sa,sb=_wsi(CP[a]),_wsi(CP[b]);za,zb=ZD[a],ZD[b]
    face([P(_wp(a,da-sa,0),za),P(_wp(b,db-sb,0),zb),P(_wp(b,db-sb,0),ZW0),P(_wp(a,da-sa,0),ZW0)],MXG,[(ua,0),(ub,0),(ub,1),(ua,1)],n_)
    face([P(_wp(a,da-sa,0),ZW0),P(_wp(b,db-sb,0),ZW0),P(_wp(b,db,0),ZW0),P(_wp(a,da,0),ZW0)],MX,[(0,0),(1,0),(1,1),(0,1)],Vector((0,0,-1)))
    fa,fb=FP(a,ZW1),FP(b,ZW1)
    face([P(fa,ZW1),P(_wp(a,da,0),ZW1),P(_wp(b,db,0),ZW1),P(fb,ZW1)],MD,[(0,0),(1,0),(1,1),(0,1)],Vector((0,0,1)))
    co,ct=WJ['canopy_out'],WJ['canopy_t']
    A0,B0,A1,B1=_wp(a,da-0.3,0),_wp(b,db-0.3,0),_wp(a,da+co,0),_wp(b,db+co,0)
    face([P(A0,ZW1+ct),P(B0,ZW1+ct),P(B1,ZW1+ct),P(A1,ZW1+ct)],MW,[(0,0),(1,0),(1,1),(0,1)],Vector((0,0,1)))
    face([P(A1,ZW1-0.1),P(B1,ZW1-0.1),P(B0,ZW1-0.1),P(A0,ZW1-0.1)],MW,[(0,0),(1,0),(1,1),(0,1)],Vector((0,0,-1)))
    face([P(A1,ZW1-0.1),P(B1,ZW1-0.1),P(B1,ZW1+ct),P(A1,ZW1+ct)],MW,[(0,0),(1,0),(1,1),(0,1)],n_)
for e in (WV[0],WV[-1]):   # end returns back to the facade
    d=_wf(CP[e]);f0=FAC(e,18.0);t=Vector((-EN[e][1],EN[e][0],0))
    face([P(_wp(e,f0,0),ZW0),P(_wp(e,d,0),ZW0),P(_wp(e,d,0),ZW1),P(_wp(e,f0,0),ZW1)],MB,[(0,0),(1,0),(1,1),(0,1)],t)
print('west volume',len(WV),'vertices, bearings %.1f-%.1f'%(CP[WV[0]],CP[WV[-1]]))
# --- the two riverside pavilions on the west podium (survey/pavilions.json): outlines traced straight down off Google
# Earth and checked against 180 roof hovers, faces standing vertical from 0 m (river-side hovers), a white roof rim,
# storeys and openings from the low river-side views. Every opening is cut back into the wall, not painted.
PVJ=json.load(open(os.path.join(me_dir,'survey','pavilions.json')))
MPVG=mat('pav_glass',0.12,0.2);MPVD=mat('pav_dark',0.7);MPVB=mat('pav_base',0.8)   # flat colours: every frame and slot is geometry
# the roofs: pale blue-grey with orange paint (Google Earth straight down, lit: roof 126,147,153, paint 177,123,90)
MPVR=mat('pav_roof',0.85);MPVP=mat('pav_paint',0.8)
def _chaikin(L,n=3):
    for _ in range(n):
        M=[]
        for k in range(len(L)):
            a=L[k];b=L[(k+1)%len(L)]
            M+=[(0.75*a[0]+0.25*b[0],0.75*a[1]+0.25*b[1]),(0.25*a[0]+0.75*b[0],0.25*a[1]+0.75*b[1])]
        L=M
    return L
def _resample(L,step,cuts=()):
    """Split every segment longer than step into equal pieces, and add a vertex at each arclength in cuts."""
    out=[]
    for k in range(len(L)):
        a=L[k];b=L[(k+1)%len(L)];m=max(1,int(math.ceil(math.hypot(b[0]-a[0],b[1]-a[1])/step)))
        out+=[(a[0]+(b[0]-a[0])*q/m,a[1]+(b[1]-a[1])*q/m) for q in range(m)]
    if cuts:
        S=[0.0]
        for k in range(len(out)):a=out[k];b=out[(k+1)%len(out)];S.append(S[-1]+math.hypot(b[0]-a[0],b[1]-a[1]))
        res=[];cs=sorted(cuts);ci=0
        for k in range(len(out)):
            res.append(out[k]);a=out[k];b=out[(k+1)%len(out)]
            while ci<len(cs) and cs[ci]<S[k+1]:
                if cs[ci]>S[k]+0.02 and cs[ci]<S[k+1]-0.02:
                    f=(cs[ci]-S[k])/(S[k+1]-S[k]);res.append((a[0]+f*(b[0]-a[0]),a[1]+f*(b[1]-a[1])))
                ci+=1
        out=res
    return out
def _ccw(L):
    a=sum(L[k][0]*L[(k+1)%len(L)][1]-L[(k+1)%len(L)][0]*L[k][1] for k in range(len(L)))
    return L if a>0 else L[::-1]
def _vn(L):   # outward vertex normals of a counter-clockwise loop
    out=[]
    for k in range(len(L)):
        a=L[k-1];b=L[(k+1)%len(L)];t=(b[0]-a[0],b[1]-a[1]);l=math.hypot(*t);out.append((t[1]/l,-t[0]/l))
    return out
def _off(L,d):return [(p[0]+d*n[0],p[1]+d*n[1]) for p,n in zip(L,_vn(L))]
def _clip(L,a,b):   # the part of loop L left of the line a->b (Sutherland-Hodgman)
    s=lambda p:(b[0]-a[0])*(p[1]-a[1])-(b[1]-a[1])*(p[0]-a[0]);out=[]
    for k in range(len(L)):
        p=L[k];q=L[(k+1)%len(L)];sp,sq=s(p),s(q)
        if sp>=0:out.append(p)
        if (sp>=0)!=(sq>=0):t=sp/(sp-sq);out.append((p[0]+t*(q[0]-p[0]),p[1]+t*(q[1]-p[1])))
    return out
def _fill(L,z,mi,up=True,sc=4.0):
    vs=[bm.verts.new((x,y,z)) for x,y in L];es=[bm.edges.new((vs[k],vs[(k+1)%len(vs)])) for k in range(len(vs))]
    r=bmesh.ops.triangle_fill(bm,use_beauty=True,use_dissolve=False,edges=es)
    for f in r['geom']:
        if isinstance(f,bmesh.types.BMFace):
            f.material_index=mi;f.normal_update()
            if (f.normal.z<0)==up:f.normal_flip()
            for l in f.loops:l[uv].uv=(l.vert.co.x/sc,l.vert.co.y/sc)
def _q(a,b,z0,z1,mi,n,s0=0.0,um=4.0):
    l=math.hypot(b[0]-a[0],b[1]-a[1])
    face([bm.verts.new((a[0],a[1],z0)),bm.verts.new((b[0],b[1],z0)),bm.verts.new((b[0],b[1],z1)),bm.verts.new((a[0],a[1],z1))],mi,
         [(s0/um,z0/um),((s0+l)/um,z0/um),((s0+l)/um,z1/um),(s0/um,z1/um)],n)
def _pband(L,z0,z1,mi,sel=None,inset=0.0,solid=None,mull=None,only=None):
    """One horizontal band of a pavilion's wall over the segments only(k) picks (all by default). Segments that sel(k)
    picks are cut back by inset, with a soffit, a sill, side jambs and mullions every mull metres; the rest stay flush."""
    n=len(L);Li=_off(L,-inset) if inset else L;S=[0.0]
    for k in range(n):a=L[k];b=L[(k+1)%n];S.append(S[-1]+math.hypot(b[0]-a[0],b[1]-a[1]))
    on=[bool(only(k)) if only else True for k in range(n)]
    rec=[on[k] and inset>0 and (bool(sel(k)) if sel else True) for k in range(n)]
    for k in range(n):
        if not on[k]:continue
        j=(k+1)%n;nn=Vector((L[j][1]-L[k][1],-(L[j][0]-L[k][0]),0)).normalized();tg=Vector((L[j][0]-L[k][0],L[j][1]-L[k][1],0)).normalized()
        if not rec[k]:_q(L[k],L[j],z0,z1,solid if (solid is not None and sel is not None) else mi,nn,S[k]);continue
        _q(Li[k],Li[j],z0,z1,mi,nn,S[k])
        face([bm.verts.new((L[k][0],L[k][1],z1)),bm.verts.new((L[j][0],L[j][1],z1)),bm.verts.new((Li[j][0],Li[j][1],z1)),bm.verts.new((Li[k][0],Li[k][1],z1))],MPVD,[(0,0),(1,0),(1,1),(0,1)],Vector((0,0,-1)))
        face([bm.verts.new((L[k][0],L[k][1],z0)),bm.verts.new((L[j][0],L[j][1],z0)),bm.verts.new((Li[j][0],Li[j][1],z0)),bm.verts.new((Li[k][0],Li[k][1],z0))],MC,[(0,0),(1,0),(1,1),(0,1)],Vector((0,0,1)))
        if not rec[k-1]:_q(L[k],Li[k],z0,z1,solid if solid is not None else MPVD,tg)
        if not rec[j]:_q(L[j],Li[j],z0,z1,solid if solid is not None else MPVD,-tg)
        if mull:
            for m in range(int(S[k]//mull)+1,int(S[k+1]//mull)+1):
                f=(m*mull-S[k])/max(1e-9,S[k+1]-S[k]);p=(Li[k][0]+f*(Li[j][0]-Li[k][0]),Li[k][1]+f*(Li[j][1]-Li[k][1]))
                tube(Vector((p[0]+0.06*nn.x,p[1]+0.06*nn.y,z0)),Vector((p[0]+0.06*nn.x,p[1]+0.06*nn.y,z1)),0.05,MST)
    return S
def _rim(L,z0,z1,out=0.15):
    Lo=_off(L,out);n=len(L)
    for k in range(n):
        j=(k+1)%n;nn=Vector((L[j][1]-L[k][1],-(L[j][0]-L[k][0]),0)).normalized();_q(Lo[k],Lo[j],z0,z1,MW,nn)
        face([bm.verts.new((L[k][0],L[k][1],z0)),bm.verts.new((L[j][0],L[j][1],z0)),bm.verts.new((Lo[j][0],Lo[j][1],z0)),bm.verts.new((Lo[k][0],Lo[k][1],z0))],MW,[(0,0),(1,0),(1,1),(0,1)],Vector((0,0,-1)))
    return Lo
def _lines(L,p0,d,offs):   # chords of loop L along direction d through p0+o*perp(d), for each offset o
    pr=(-d[1],d[0]);out=[]
    for o in offs:
        c=(p0[0]+o*pr[0],p0[1]+o*pr[1]);ts=[]
        for k in range(len(L)):
            a=L[k];b=L[(k+1)%len(L)];e=(b[0]-a[0],b[1]-a[1]);den=d[0]*e[1]-d[1]*e[0]
            if abs(den)<1e-12:continue
            w=(a[0]-c[0],a[1]-c[1]);t=(w[0]*e[1]-w[1]*e[0])/den;u_=(w[0]*d[1]-w[1]*d[0])/den
            if 0<=u_<1:ts.append(t)
        ts.sort()
        for q in range(0,len(ts)-1,2):out.append(((c[0]+ts[q]*d[0],c[1]+ts[q]*d[1]),(c[0]+ts[q+1]*d[0],c[1]+ts[q+1]*d[1])))
    return out
# north pavilion: solid walls; on the river face south of y 15, a glazed band and two dark slots cut 0.3-0.6 m back
_pn=PVJ['north'];LN=_ccw(_resample(_chaikin([tuple(p) for p in _pn['outline']]),1.0));ZNT=_pn['roof'];ZNR=ZNT-_pn['rim']
_sl=_pn['slots'];_mid=lambda L,k:((L[k][0]+L[(k+1)%len(L)][0])/2,(L[k][1]+L[(k+1)%len(L)][1])/2)
def _nsel(yf):   # segments of the river face south of y yf
    def f(k):
        a=LN[k];b=LN[(k+1)%len(LN)];return (b[1]-a[1])<0 and abs(b[1]-a[1])>0.7*math.hypot(b[0]-a[0],b[1]-a[1]) and _mid(LN,k)[1]<yf
    return f
_sg,(_s1,_s0)=_sl['glass'],sorted(_sl['bands'],key=lambda d:d['z'][0])
_pband(LN,0.0,_pn['base'],MC)
_pband(LN,_sg['z'][0],_sg['z'][1],MPVG,_nsel(_sg['y_from']),0.3,MPW,_sl['pitch'])
_pband(LN,_sg['z'][1],_s1['z'][0],MPW)
_pband(LN,_s1['z'][0],_s1['z'][1],MPVD,_nsel(_s1['y_from']),0.6,MPW)
_pband(LN,_s1['z'][1],_s0['z'][0],MPW)
_pband(LN,_s0['z'][0],_s0['z'][1],MPVD,_nsel(_s0['y_from']),0.6,MPW)
_pband(LN,_s0['z'][1],ZNR,MPW)
LNo=_rim(LN,ZNR,ZNT)
_la=_pn['lattice'];_A,_B=tuple(_la['a']),tuple(_la['b'])
_fill(_clip(LNo,_B,_A),ZNT,MPVR)                      # the open roof deck, south of the lattice
for _pp in _pn.get('roof_paint',[]):_fill([tuple(q) for q in _pp],ZNT+0.02,MPVP)   # its orange paint (survey/roof_paint.py)
_LL=_clip(LNo,_A,_B);_fill(_LL,ZNT-0.25,MPVG)           # the glazed north end, under a grid of steel beams
_d=(_B[0]-_A[0],_B[1]-_A[1]);_dl=math.hypot(*_d);_d=(_d[0]/_dl,_d[1]/_dl);_pr=(-_d[1],_d[0])
_ext=max(((p[0]-_A[0])*_pr[0]+(p[1]-_A[1])*_pr[1]) for p in _LL)
_bw,_bl=_la['bays']
for (_pa,_pb) in _lines(_LL,_A,_d,[_ext*q/_bl for q in range(1,_bl)])+_lines(_LL,_A,_pr,[-_dl*q/_bw for q in range(1,_bw)]):
    tube(Vector((_pa[0],_pa[1],ZNT-0.1)),Vector((_pb[0],_pb[1],ZNT-0.1)),0.15,MST)
_pband(_LL,ZNT-0.25,ZNT,MW)
# south pavilion: a dark ground storey with paired windows, a concrete slab band, an upper storey glazed 0.6 m back
# from the rim (solid with three louvre slots at the north-west end), the white rim
_ps=PVJ['south'];LS=_ccw(_resample(_chaikin([tuple(p) for p in _ps['outline']]),1.0));ZST=_ps['roof'];ZSR=ZST-_ps['rim']
_a0,_a1=_ps['axis'];_t=((_a1[0]-_a0[0]),(_a1[1]-_a0[1]));_tl=math.hypot(*_t);_t=(_t[0]/_tl,_t[1]/_tl);_nsw=(-_t[1],_t[0]) if (-_t[1])<0 else (_t[1],-_t[0])
_Up=lambda p:(p[0]-_a0[0])*_t[0]+(p[1]-_a0[1])*_t[1]
def _snrm(k,L=None):
    L=L or LS;a=L[k];b=L[(k+1)%len(L)];l=math.hypot(b[0]-a[0],b[1]-a[1]);return ((b[1]-a[1])/l,-(b[0]-a[0])/l)
_sw=lambda k,L=None:_snrm(k,L)[0]*_nsw[0]+_snrm(k,L)[1]*_nsw[1]
def _river_at(us,L):   # (segment, fraction, arclength) where the river face crosses each axis position in us
    S=[0.0]
    for k in range(len(L)):a=L[k];b=L[(k+1)%len(L)];S.append(S[-1]+math.hypot(b[0]-a[0],b[1]-a[1]))
    out=[]
    for u in us:
        for k in range(len(L)):
            ua,ub=_Up(L[k]),_Up(L[(k+1)%len(L)])
            if _sw(k,L)>0.7 and min(ua,ub)<=u<max(ua,ub):f=(u-ua)/(ub-ua);out.append((k,f,S[k]+f*(S[k+1]-S[k])));break
    return out
_gw=_ps['ground_windows'];_cp=_ps['column_pitch'];_cu=[_ps['column_u0']+m*_cp for m in range(-4,6)]
_wu=[];_h0=_gw['pair_gap']/2
for _c in _cu:_wu+=[(_c+_cp/2-_h0-_gw['w'],_c+_cp/2-_h0),(_c+_cp/2+_h0,_c+_cp/2+_h0+_gw['w'])]
LS=_resample(LS,1.0,[r[2] for r in _river_at([u for w in _wu for u in w],LS)])
_U=lambda k:_Up(_mid(LS,k))
_sout=lambda k:_sw(k)>-0.3   # every face but the one against the podium
def _win(k):return _sw(k)>0.7 and any(a<_U(k)<b for a,b in _wu)
_pband(LS,0.0,_gw['z'][0],MPVB)
_pband(LS,_gw['z'][0],_gw['z'][1],MPVG,_win,0.25,MPVB)
_pband(LS,_gw['z'][1],_ps['slab'][0],MPVB)
_pband(LS,_ps['slab'][0],_ps['slab'][1],MC)
_gsel=lambda k:_sout(k) and _U(k)>_ps['glass_from_u']
_z7,_z11=_ps['upper']
_pband(LS,_z7,_z11,MPVG,None,0.6,MPW,_ps['mullion_pitch'],only=_gsel)
for _k,_f,_ in _river_at([u for u in _cu if u>_ps['glass_from_u']],LS):   # columns standing in front of the glass
    _j=(_k+1)%len(LS);_p=(LS[_k][0]+_f*(LS[_j][0]-LS[_k][0]),LS[_k][1]+_f*(LS[_j][1]-LS[_k][1]));_nn=_snrm(_k)
    tube(Vector((_p[0]-0.3*_nn[0],_p[1]-0.3*_nn[1],_z7)),Vector((_p[0]-0.3*_nn[0],_p[1]-0.3*_nn[1],_z11)),0.18,MW)
_lsel=lambda k:_sout(k) and _U(k)<=_ps['glass_from_u']
_pband(LS,_z7,_z11,MPW,only=lambda k:not _gsel(k) and not _lsel(k))   # the face against the podium
_zz=[_z7]+[z for zs in _ps['louvre_slots'] for z in zs]+[_z11]
for _qq in range(len(_zz)-1):   # the north-west end: solid, with three louvre slots cut 0.4 m in
    _pband(LS,_zz[_qq],_zz[_qq+1],MPVD if _qq%2 else MPW,(lambda k:True) if _qq%2 else None,0.4 if _qq%2 else 0.0,MPW,only=_lsel)
LSo=_rim(LS,ZSR,ZST);_fill(LSo,ZST,MPVR)
for _pp in _ps.get('roof_paint',[]):_fill([tuple(q) for q in _pp],ZST+0.02,MPVP)
_fill(LN,0.05,MC,False);_fill(LS,0.05,MC,False)
print('pavilions: north',len(LN),'south',len(LS),'segments')
# --- roof: the inner edge is its own measured curve (survey/inner_c.json), met by each truss line square to the edge
_IC=_np0.array(json.load(open(os.path.join(me_dir,'survey','inner_c.json'))));IZ=float(json.load(open(os.path.join(me_dir,'survey','inner_z.json')))['z'])
# The opening (director, 13 Dec 2026: "the curve is not straight, its wobbly, the roof is not consistent all the way
# round"): the edge is ONE smooth closed curve, the fewest harmonics of the traced curve that keep the satellite fit
# p90 under 0.75 m: 4 (p90 0.35 m, max 0.76; 3 gives p90 0.79). Its height is level, the scallop and the per-bay arch
# at the edge are gone, and every part on the edge (truss tips, fabric, rim, lilac line, gantry, lamps) follows it.
_EH=int(os.environ.get('OPTUS_EDGE_H','4'))   # A/B: 12 = the traced curve in full
_IC=_IC[:2*_EH+1]
def _inner_hit(i):
    o=_np0.array(EP[i]);n=_np0.array(EN[i]);t=40.0
    for _ in range(40):
        p=o-n*t;a=math.atan2(p[1]-SH.OC[1],p[0]-SH.OC[0]);r=float(SH.fourier(_IC,a));t+=(_np0.hypot(*(p-SH.OC))-r)*0.9
    p=o-n*t;return Vector((p[0],p[1],0))
IN=[_inner_hit(i) for i in range(N)]
# The rim is not level (S3 round 1): over the south-east, photo 2a's near rim stands up to 1.75 m above the surveyed
# 41 m (2a's camera checked on the fence, the far rim and the upper tier's top rail, all within 7 px), and Google Earth
# hovers there read ~43 m against ~41 m elsewhere (survey/hover_res.json). Per-station rise, knots station:metres.
# The same hovers read 43 m in one more unbroken run, bearings 225-255 (south-west; 41 at 220, 42 at 260): the rim
# rises there too (S3d, 12 Dec 2026): the measured 2 m, full from 225 to 255 and back to 0 at the next readings (220, 260).
# (Lone 42 m readings elsewhere are the hovers' 1 m step, not a rise.) Measured, not fitted: the sun moves all day, and only
# the real rim casts right at every hour. Photo 2a's x 0.70-0.80 (cast from 230-240) land on the photo with it; x 0.45-0.65
# (cast from 244-255) then reach up to 1 deg past it, a separate cause still to find.
_SWR=float(os.environ.get('OPTUS_SW_RISE','2.0'))   # A/B test: 0 = the rim as before
_dzk=[(423,0.0),(435,_SWR),(502,_SWR),(513,0.0),
      (580,0.0),(600,1.0),(617,1.75),(632,1.0),(645,0.6),(655,0.55),(664,0.4),(674,0.1),(690,0.0)]
_dz=_np0.interp(range(N),[k for k,_ in _dzk],[v for _,v in _dzk])
_dz=_np0.convolve(_np0.r_[_dz[-6:],_dz,_dz[:6]],_np0.ones(13)/13,'valid')
# 13 Dec 2026 (orchestrator 63cd0d37, on the director's "not consistent all the way round"): both rises above are gone.
# The 134 hovers 1-6 m outside the edge read 40-42 m all round (median 41), so the edge is level at 41; the 2a rise was a
# fit to one photo and is checked against 2a on the board instead of built. OPTUS_EDGE_Z=old: the rises, for A/B.
if os.environ.get('OPTUS_EDGE_Z','level')!='old':_dz=_np0.zeros(N)
IZL=[IZ+float(_dz[i]) for i in range(N)];GZL=[z+0.2 for z in IZL]

# roof membrane: one barrel vault a bay (LSAA: "a conventional barrel vault supported by three arches"), from the
# fascia to the inner edge, scalloped back a little between the trusses' tips. The scallop is centred on the measured
# curve (its mean offset is zero), so the edge Google Earth traces sits on inner_c. Photo 3a (night, under the near rim)
# reads the edge as a smooth ellipse with only shallow bays: tips 0.16 m in front, mid-bay 0.09 m behind.
SCAL=float(os.environ.get('OPTUS_SCAL','0'))   # 13 Dec 2026: no scallop, the edge is the one smooth curve (was 0.25)
_ro=lambda i:(RF[i]-IN[i]).normalized()
INS=[IN[i]+_ro(i)*SCAL*(math.sin(math.pi*(i%K)/K)-2/math.pi) for i in range(N)]
# The floodlight gantry's front edge is not on the fabric's edge (S3d, 12 Dec 2026). Google Earth height hovers, 24
# radial lines across inner_c (4 each at 6 places round the ground, 0.5 m apart, straight down at 0.095 m a pixel):
# the roof reads 45-47 m ASL, the lamp row 47 m, then the seats 7-13 m. The last roof/lamp reading before the seats lies
# (field-side of inner_c, mean of 4 lines) 1.75 m at bearing 292, 1.9 at 240, 1.75 at 223, 1.1 at 354, 0.0 at 90 and
# 0.4 at 186: one smooth curve, 0.91 m in all round and 1.05 m more on the west, 0.12 m north (fit rms 0.18 m; inner_c is the
# fabric's bright edge, which the dark steel beyond it does not show from above). The rim beam, its white band, the
# lilac line, the chord, the pods and the lamps sit on RIM, RIMW m field-side of the fabric's edge; the walkway deck
# runs from RIM back over the gap (and over the fabric, 1.3 m deep at least, where RIMW is small).
# Applied all round: the turf agrees (S3d re-test, photo 2a, camera fitted to the photo). The 2a lit area's west tips
# (cast from bearings 286-296) and its middle edge x 0.55-0.88 (cast from 219-251) both come nearer the photo: on 13
# columns x 5 samples over one truss period, each on the photo's own mid-penumbra row, the east half's mean sun-degree miss
# goes 1.42 -> 0.77 and its edge-row miss 19.9 -> 10.8 px. (An earlier "overshoot at 219-251" came from test points that
# sat 10-27 px inside the photo's full shade.)
def _rwin(a):
    if os.environ.get('OPTUS_NO_RWIN'):return 0.0   # A/B test: the gantry as on main
    return 1.0
def RIMW(i):
    # a smooth floor at zero (13 Dec 2026): a hard max(0, ...) put a corner in the rim, gantry and lamp lines where the
    # offset reaches zero in the east (0.13-0.16 m off a smooth curve there); 0.1 m at the floor, the measured fit elsewhere
    a=math.atan2(INS[i].y-SH.OC[1],INS[i].x-SH.OC[0]);x=0.911-1.046*math.cos(a)+0.115*math.sin(a);k=0.15
    return _rwin(a)*(x+k*math.log1p(math.exp(-x/k)) if x>0 else k*math.log1p(math.exp(x/k)))
RIM=[INS[i]-_ro(i)*RIMW(i) for i in range(N)]
RIMD=[RIM[i]+_ro(i)*max(1.3,RIMW(i)) for i in range(N)]   # the deck's back edge
T=14;rows=[]
_env=lambda t:min(1.0,t/0.1,(1.0-t)/0.25)
# the membrane's dip below the fascia-to-inner-edge line, along the trusses (DIP) and mid-bay (DIPM), measured by
# 260 straight-down Google Earth hovers (survey/roof_profile.json): it falls ~2 m within 8 m of the edge, and each
# bay's vault rises up to 1 m over the valleys in the inner half
RPJ=json.load(open(os.path.join(me_dir,'survey','roof_profile.json')))
DIP=lambda t:float(_np0.interp(t,RPJ['t'],RPJ['valley']));DIPM=lambda t:float(_np0.interp(t,RPJ['t'],RPJ['mid']))
ZR=lambda i,t:ZF_[i]+(IZL[i]-ZF_[i])*t-DIP(t)
# The lower edge (photo 2a, far end, through its solved camera at ~8.7 px a metre): it rises in an arch over each bay,
# its feet at the trusses ~3.3 m under the fascia's top and its crown ~1.2 m under it, with sky under every arch; it
# eases into the measured profile by t=0.2. Three steel cross arches a bay (LSAA: "a barrel vault supported by three
# arches"), where photo 2a at full resolution shows them through the camera solve: t 0.18, 0.49 and 0.8 of the way in
# (about 13 m apart), and the rim beam at the inner edge. The fabric pillows up between them.
TB=0.2;ARCH=(0.21,0.58,0.87);_PS=ARCH+(1.0,)   # seam positions accepted (12 Dec, 2a + 2022 seam profiles)
def _sm(x):x=min(1.0,max(0.0,x));return x*x*(3-2*x)
# Each truss is a flat lattice strip under the fabric (photo 2a far end, at 3x: ~43 px = ~5 m wide at the arch feet,
# ~25 px = ~3 m further in); the fabric springs from the strip's two edges, so the vault spans edge to edge.
# Build 2 (13 Dec): photo 2022 at 5x, three trusses at the screen end, edge to edge at four heights: the game's strip
# read 1.3-1.8x narrower than the photo's (1.8x at the feet); photo 2a's near trusses, edge-on at the inner edge, read 20 px
# deep against 21 at the old taper: fitted to both, 5.2 m wide at the feet to 1.3 m at the inner edge (2a: ~5 m at the feet).
HWT=lambda t:2.6-1.95*t   # the strip's half-width, a straight taper
_bso=[(RF[(i+1)%N]-RF[i]).length for i in range(N)];_bsi=[(INS[(i+1)%N]-INS[i]).length for i in range(N)]
def _s(i,t):   # 0 on the truss strip, rising to 1 mid-bay
    v=i%K;d=min(v,K-v);wv=HWT(t)/(_bso[i]*(1-t)+_bsi[i]*t)
    return math.sin(math.pi/2*min(1.0,max(0.0,(d-wv)/(K/2-wv))))
# Each valley (truss line) runs straight from its arch foot, 3.3 m under the fascia's top, to the inner edge (photo 2a:
# the trusses read dead straight; the surveyed valley's ~2 m bend made them S-shaped). Mid-bay keeps the survey.
VL=lambda i,t:ZF_[i]-3.3+(IZL[i]-ZF_[i]+3.3)*t
def ZM(i,t):   # the membrane's height at ring vertex i, t of the way from the fascia (0) to the inner edge (1)
    s=_s(i,t)
    # a barrel vault: every cross arch rises over its valley as the lower edge's arch does (photo 2a far end: the ribs
    # arch across each bay like the edge), flattening toward the inner edge, whose rim runs level
    rise=max(ZR(i,t)+DIP(t)-DIPM(t)-VL(i,t),2.6-2.1*max(0.0,(t-TB)/(1-TB)))
    # 13 Dec 2026: no sag or arch at the edge itself (it stood 0.5 m over the truss tips mid-bay, a wave all round the
    # opening seen from below): the vault eases to the edge's level over its last panel, from the outer arch in
    if os.environ.get('OPTUS_EDGE_ARCH')!='1':rise*=1.0-_sm((t-ARCH[2])/(1.0-ARCH[2]))
    zg=VL(i,t)+rise*s**0.6
    for a_,b_ in zip(_PS,_PS[1:]):   # each panel pillows up between its two arches
        if a_<=t<=b_:zg+=0.15*math.sin(math.pi*(t-a_)/(b_-a_))*s**0.6
    if t<TB:   # the lower edge's arch: feet 3.3 m under the fascia's top, crown 0.7 m under it (2a at 3x: rise ~17 px)
        e=VL(i,t)+2.6*s**0.5;w=_sm(t/TB);zg=e*(1-w)+zg*w
    return zg
TT=sorted(set([round(k/40,4) for k in range(41)]+list(ARCH)));T=len(TT)-1   # a row on every arch, so each panel's kink is crisp
rows=[[bm.verts.new((RF[i].lerp(INS[i],t).x,RF[i].lerp(INS[i],t).y,ZM(i,t))) for i in range(N)] for t in TT]
for k in range(T):
    for i in range(N):
        j=(i+1)%N;vs=[rows[k][i],rows[k][j],rows[k+1][j],rows[k+1][i]]
        u0=(i%K)/K;u1=(i%K+1)/K
        face(vs,MR,[(u0,1-TT[k]),(u1,1-TT[k]),(u1,1-TT[k+1]),(u0,1-TT[k+1])],Vector((0,0,1)))
# underside: the fabric seen from below, 0.12 m under its top (the top is drawn from above only, Oval3DTurf.ONE_SIDED).
# "membrane_lit": the game passes the sun through it (MEMBRANE_THROUGH), so by day it glows; its texture is what the
# fabric lets through, per bay (ribs, truss seams, brighter toward the inner edge).
MLU=mat('membrane_lit_under',0.9)
# white by day; after dark the game lights them (GroundModels.NIGHT_GLOW): the floodlight heads, the lilac LED band on
# the inner rim and a thin lilac line under each truss, the speaker pods (photo 3a, night)
# 13 Dec (43fdc94f 15:53): by day the lilac LED line is unlit and photo 2a shows none: the gantry's paint; after dark
# NIGHT_GLOW lights it
MLP=mat('optus_lamp',0.5,tex='white');MLL=mat('optus_lilac',0.5,tex='optus_gantry');MPD=mat('optus_pod',0.5,tex='white')
_ur=[[bm.verts.new((RF[i].lerp(INS[i],t).x,RF[i].lerp(INS[i],t).y,ZM(i,t)-0.12)) for i in range(N)] for t in TT]
for k in range(T):
    for i in range(N):
        j=(i+1)%N;u0=(i%K)/K;u1=(i%K+1)/K
        face([_ur[k][i],_ur[k+1][i],_ur[k+1][j],_ur[k][j]],MLU,[(u0,TT[k]),(u0,TT[k+1]),(u1,TT[k+1]),(u1,TT[k])],Vector((0,0,-1))).smooth=True
# (smooth: the game passes the sun through by each point's tilt to it, Oval3DTurf.THROUGH_TILT, so the pillows' light
# and shade come from their shape; flat facets would stripe it)
oc=Vector((SH.OC[0],SH.OC[1],0))
# the rim (photo 3a, under the near rim): one level ring beam, light grey, tall enough to close each vault's end, so
# from below the opening reads as a smooth ellipse; a thin lilac LED line along its foot, and behind it, on the beam's
# underside, the lamps' warm strip (white by day: photo 2a's thin bright band)
wall(RIM,lambda i:IZL[i]-0.3,lambda i:IZL[i]-0.15,MW,1e6,1e6,outward=False,ctr=oc)
# above that thin pale edge, the floodlight gantry's girder (photo 2a near right, full resolution): a dark slate box,
# ~1 m deep, with a walkway deck on top (2a 60-93 grey against the sky; it was a white band, the biggest rim fault)
MGT=mat('optus_gantry',0.6)
# Round rim+pods 2 (jury: the solid 1 m band read as a flat ribbon; 2a shows an open walkway, sky between its posts):
# a 0.35 m girder, the deck on it, and above the deck only posts and two rails (_gantry_rails below)
# Build 6 (f) (photo 2a, solved camera, far rim x 190/450/750 scaled off round 1's own girder in the same frame; near
# right at full resolution): the gantry is an OPEN truss 0.98 m deep whose foot stands 0.35 m over the white chord's top
# (2a: a blue strip 2-4 px under it far off), its walkway floor at the foot (2a near right: the floor's cross members
# read as a ladder under the truss), top and bottom chords and a diagonal each bay (the truss: _gantry_truss below).
# OPTUS_RIM=old: the round 2 rim, for A/B.
RIMF=os.environ.get('OPTUS_RIM','girder')!='old'
GB=lambda i:IZL[i]-0.15+0.35;GT=lambda i:IZL[i]-0.15+1.33   # truss foot and top
if RIMF:
    for i in range(0,N,6):tube(Vector((RIM[i].x,RIM[i].y,IZL[i]-0.15)),Vector((RIM[i].x,RIM[i].y,GB(i))),0.035,MGT)   # hangers
else:
    wall(RIM,lambda i:IZL[i]-0.15,lambda i:GZL[i],MGT,1e6,1e6,outward=False,ctr=oc)
    flat(RIM,lambda i:GZL[i],RIMD,lambda i:GZL[i],MGT)   # the walkway deck, from the rim beam back
flat(RIM,lambda i:IZL[i]-0.15,INS,lambda i:IZL[i]-0.15,MGT,up=False,sel=lambda i:RIMW(i)>0.05)   # its underside in front of the fabric
_INB=[RIM[i]+_ro(i)*0.2 for i in range(N)];MRB=mat('optus_rimlight',0.5,tex='white')
flat(RIM,lambda i:IZL[i]-0.3,_INB,lambda i:IZL[i]-0.3,MRB,up=False)
_lil=[RIM[i]-_ro(i)*0.06 for i in range(N)]
_ring=lambda R,z,r,m:[tube(Vector((R[i].x,R[i].y,z(i))),Vector((R[(i+1)%N].x,R[(i+1)%N].y,z((i+1)%N))),r,m) for i in range(N)]
_ring(_lil,lambda i:IZL[i]-0.24,0.07,MLL)   # the lilac LED line
# the lilac after dark follows each bay's arch on the fabric's underside (photo 3a: purple arcs from truss to truss at
# the rim's end and on the cross arch behind it; the trusses themselves carry none). By day the tube is lost in the
# fabric. The one at 0.8 runs along the steel arch's underside (below). They are lit as the fabric is and in its
# paint (membrane_lit_lilac, tex 136, 117, 96): white, they showed as white dashes between the trusses once the fabric
# was fitted to photo 2a's tan (render v6). Their lilac after dark is the same glow (GroundModels.NIGHT_GLOW).
MLA=mat('membrane_lit_lilac',0.6)
# The arcs and arches run smooth from truss to truss: each follows its bay as a half sine, VL at the trusses to the
# fabric's height mid-bay, drawn in 4 pieces a ring segment, eased just under the fabric where the sine would pass it.
# (Following the fabric's own rows, which lie flat across each truss strip and then rise steeply, every arc kinked in an
# S where it crossed a beam: render v7u.)
def _arc(t,off,r,m,sub=4):
    def z(i,f):
        j=(i+1)%N;d=(i%K)+f;vl=VL(i,t)*(1-f)+VL(j,t)*f;im=(i//K)*K+K//2
        zs=vl+(ZM(im,t)-VL(im,t))*math.sin(math.pi*d/K)-off
        zc=ZM(i,t)*(1-f)+ZM(j,t)*f-0.12-r-0.02   # the fabric's underside, between its two rows
        k_=0.12;m_=min(zs,zc)   # a smooth min: never above the fabric
        return m_-k_*math.log(math.exp(-(zs-m_)/k_)+math.exp(-(zc-m_)/k_))
    pts=[]
    for i in range(N):
        a=RF[i].lerp(INS[i],t);b=RF[(i+1)%N].lerp(INS[(i+1)%N],t)
        for q in range(sub):
            f=q/sub;p=a.lerp(b,f);pts.append(Vector((p.x,p.y,z(i,f))))
    for k in range(len(pts)):tube(pts[k],pts[(k+1)%len(pts)],r,m)
_arc(0.96,0.2,0.07,MLA)
_arc(ARCH[2],0.12+0.27,0.07,MLA)
# The cross arches (photo 2a at full resolution: faint olive-grey creases in the fabric, a change of shade and no line;
# photo 3a: a rib carrying the lilac), 0.2 m round just under the fabric, in the steel's paint (a shade greyer than the
# fabric; in the fabric's own paint, render v5, each drew a light line with a dark edge). The steel under the fabric
# (below) is lit as the fabric is ("membrane_lit": the light the sheet passes
# by day, the bowl's after dark): photo 2a's beams, sampled along trusses 39-43 through its camera, read pale warm grey
# 143, 139, 117 beside the fabric's 164, 148, 123; as plain shaded steel (render v2) they read near-black 44, 56, 62.
# Paint fitted to those two by the render's own response (render v7, sampled the same way: fabric 145, 142, 123 from tex
# 120, 112, 96; beams 116, 122, 108 from 108, 109, 96): membrane_lit_under 136, 117, 96 and membrane_lit_truss 133, 124, 104.
# Build 2 (12 Dec): ONE paint for the three cross arches, fitted to the MEAN of both photos' seam profiles (detrended,
# c22/seam3c.py): photo 2a +13.4/+1.8/+2.5% and 2022 -2.6/-4.7/-10.3% at the three arches, mean 0.0%; 133, 124, 104
# read +10.3%, x0.85 read +4.7%, x0.725 (96, 90, 75) read -1.1% on main's light but -4.3% on the light update it ships
# with (director, 13 Dec: the two go in together), so x0.835: 111, 104, 87. The 2a-vs-2022 split is the light's.
# Build 2c (13 Dec, the orchestrator's ruling on 2658's light): the fabric and the truss are painted their TRUE colour,
# from photo 2022 (the more neutral light; photo 2a's warm roof is its yellow cricket ground bouncing up, not paint):
# R/G 1.00, B/G 0.91; their level set so both photos' views sit within 10% on luminance. The photos' views differ by
# 18.5% (2022 186, 2a 157) and the game draws 2a 3% brighter than 2022, so about -10% / +10% is the only fit: 2022
# reads 168/169/151 (lum -9.7%), 2a 178/174/150 (+10.2%). Fabric underside: the shipped bay texture (ribs and truss
# seams per bay, membrane_lit_under, 256 x 1024, mean 135, 116, 95) recoloured x0.976, 1.108, 1.210: mean 132, 129, 115.
# Arches keep their ratio to the fabric: 116, 113, 101. Truss panel the photo's own white the same way: 177, 173, 178
# (2022 -6/-7%, 2a +8%); rail box at its old ratio to the panel (0.52): 92, 90, 93; rungs and diagonals at the photo's
# rung dip, 0.77 of the panel: 136, 133, 137 (they were the grey strut paint, read dark).
MTU=mat('membrane_lit_truss',0.6)
for _t in ARCH:_arc(_t,0.12+0.11,0.1,MTU)   # in the steel's paint, a shade greyer than the fabric: 2a's olive-grey crease
# Each truss (photo 2a at full resolution, trusses 40 and 41 straightened into strips through its camera, columns
# aligned; truss 41 read row by row at 43 px a metre up): a dark box beam against the fabric, 0.57 m deep and 0.6 m
# wide, body 91, 84, 70; a dark edge 0.12 m along its top, then on each side a row of bright slots 0.16 m tall, every
# 0.48 m and lit for half of it (207-212, 203-206, 191-195); under the box two near-white tubes: a thin one right under
# it (8 px, 197, 193, 182) and a thick one (14 px, 192, 180, 163) its centre 0.58 m below the box, joined by a V of
# struts every 10 m. No lilac (3a). (Round t1's single tube 0.22 m under the box rendered the fabric's colour and
# vanished; two faint rails, v8, read as see-through strips.) Paint by the steel's response (tex 79, 74, 62 renders
# 76, 77, 70; tex 153, 139, 121 renders 159, 147, 127): box 95, 81, 62; slots 191, 188, 179; tubes 188, 176, 164.
# Build 2 (13 Dec): each truss is a wide ladder, not one centre box (photo 2022 at 2x, the screen end: two dark grey
# rails along the strip's edges HWT, grey rungs and diagonals, and between them white panels, 222-233 neutral against the
# fabric's ~190/192/178, x1.18; photo 2a near right: two slotted rows per truss, the rails' sides, a bright band between).
# Rails: the old box section (0.57 m deep, dark, lit slots every 0.48 m), 0.44 m wide. Panels lit as the fabric
# (membrane_lit), painted the photo's own white (Build 2c, above).
MSL=mat('membrane_lit_slot',0.6);MBX=mat('membrane_lit_box',0.6);MPN=mat('membrane_lit_panel',0.9)
MLT=mat('membrane_lit_lattice',0.6)   # rungs and diagonals, lit as the panel they sit under
for bi in range(NB):
    i=bi*K;o=RF[i];n=INS[i];sd=Vector((-EN[i][1],EN[i][0],0));L_=(n-o).length
    def ub(t,off,dz=0.0,o=o,n=n,sd=sd,i=i):
        p=o.lerp(n,t)+sd*off;return Vector((p.x,p.y,VL(i,t)-0.12-0.12+dz))
    BT,BB,RW=0.12,-0.45,0.22   # rail top (against the fabric), bottom, half width (photo 2022 5x: ~14% of the truss)
    rc=lambda t,sg:sg*(HWT(t)-RW)   # a rail's centre line
    ns=max(8,int(L_/1.0));uvs=[(0,0),(1,0),(1,1),(0,1)]
    for k in range(ns):
        t0,t1=k/ns,(k+1)/ns
        for sg in(-1,1):
            for e in(-1,1):
                face([bm.verts.new(ub(t0,rc(t0,sg)+e*RW,BT)),bm.verts.new(ub(t1,rc(t1,sg)+e*RW,BT)),bm.verts.new(ub(t1,rc(t1,sg)+e*RW,BB)),bm.verts.new(ub(t0,rc(t0,sg)+e*RW,BB))],MBX,uvs,sd*e)
            face([bm.verts.new(ub(t0,rc(t0,sg)-RW,BB)),bm.verts.new(ub(t1,rc(t1,sg)-RW,BB)),bm.verts.new(ub(t1,rc(t1,sg)+RW,BB)),bm.verts.new(ub(t0,rc(t0,sg)+RW,BB))],MBX,uvs,Vector((0,0,-1)))
        # the white panel between the rails, mid-depth, seen from below
        face([bm.verts.new(ub(t0,rc(t0,-1)+RW,-0.15)),bm.verts.new(ub(t1,rc(t1,-1)+RW,-0.15)),bm.verts.new(ub(t1,rc(t1,1)-RW,-0.15)),bm.verts.new(ub(t0,rc(t0,1)-RW,-0.15))],MPN,uvs,Vector((0,0,-1)))
    for k in range(int(L_/0.48)):
        t0=(k*0.48+0.12)/L_;t1=t0+0.24/L_
        for sg in(-1,1):
            for e in(-1,1):
                w=e*(RW+0.005)
                face([bm.verts.new(ub(t0,rc(t0,sg)+w,BT-0.12)),bm.verts.new(ub(t1,rc(t1,sg)+w,BT-0.12)),bm.verts.new(ub(t1,rc(t1,sg)+w,BT-0.28)),bm.verts.new(ub(t0,rc(t0,sg)+w,BT-0.28))],MSL,uvs,sd*e)
    # grey rungs just under the panels, and one diagonal a bay zig-zagging rail to rail (photo 2022 at 5x, down the
    # screen-end truss's centre: a rung every ~12.5 px, seven bays rim to feet; photo 2a near: slate diagonals)
    NBY=7
    for k in range(1,NBY):
        t=k/NBY;tube(ub(t,rc(t,-1)+RW,-0.19),ub(t,rc(t,1)-RW,-0.19),0.05,MLT)
    for k in range(NBY):
        t0,t1=k/NBY,(k+1)/NBY;sg=1 if k%2 else -1
        tube(ub(t0,rc(t0,sg)-sg*RW,-0.19),ub(t1,rc(t1,-sg)+sg*RW,-0.19),0.03,MLT)   # 2022 5x: fainter than the rungs
    # at the inner edge each rail runs into the rim's own chord (below) on a short brace (photo 2a: no square end)
    RC=-0.51   # the rim chord's centre, 0.75 m under the edge (ub adds -0.24)
    _rc=Vector((RIM[i].x,RIM[i].y,ub(1,0,RC).z))   # on the rim beam, RIMW in front of the fabric's edge
    for sg in(-1,1):tube(ub(1,rc(1,sg),BB+0.1),_rc,0.06,MGT)
# the rim's chord (photo 2a near right, full resolution): a pale tube ringing the opening 0.3 m under the rim's white
# edge, hung from it on short brackets every 2 m; every truss's box and thin tube run into it
# Round rim+pods 2: 2a reads this tube grey (112, 104, 80) under a thin pale line, not a thick cream band: thinner,
# in a grey paint (the lit steel's response is near one to one), brackets in the gantry's slate
MRT=mat('membrane_lit_rimtube',0.6)
_ring(RIM,lambda i:IZL[i]-0.75,0.1,MRT)
for i in range(0,N,2):tube(Vector((RIM[i].x,RIM[i].y,IZL[i]-0.75)),Vector((RIM[i].x,RIM[i].y,IZL[i]-0.3)),0.04,MGT)
# between the chord and the edge, the dark rib ladder (2a): slate diagonals zig-zagging from bracket to bracket
for i in range(0,N,2):
    j=(i+2)%N;a_,b_=(IZL[i]-0.68,IZL[j]-0.34) if (i//2)%2 else (IZL[i]-0.34,IZL[j]-0.68)
    tube(Vector((RIM[i].x,RIM[i].y,a_)),Vector((RIM[j].x,RIM[j].y,b_)),0.035,MGT)
def box(q,d,a,b,z0,z1,mi):   # an upright box at q: a half-depth along d, b half-width across it
    sd=Vector((-d.y,d.x,0));pts=[q+d*a_+sd*b_ for a_,b_ in((-a,-b),(a,-b),(a,b),(-a,b))]
    lo=[P(p_,z0) for p_ in pts];hi=[P(p_,z1) for p_ in pts]
    for e in range(4):
        f_=(e+1)%4;face([lo[e],lo[f_],hi[f_],hi[e]],mi,[(0,0),(1,0),(1,1),(0,1)],((pts[e]+pts[f_])/2-q).normalized())
    face(lo[::-1],mi,[(0,0),(1,0),(1,1),(0,1)],Vector((0,0,-1)));face(hi,mi,[(0,0),(1,0),(1,1),(0,1)],Vector((0,0,1)))
# white speaker pods hanging under the inner edge at the trusses photo 2a shows them on (41-49, 1-11, every 2 or 3);
# every other truss where the photo cannot see. Each is a curved louvred shell (photo 3a, near rim): a tall white
# blade bent round the pitch, convex face to the stands, its face a grid of pale louvre panels (two across, four
# down), hung from the rim beam with its back 0.3 m behind the edge.
# Round rim+pods 1 (photo 2a near right, full resolution, 21 px a metre there): the pod is short and wide, 2.2 m tall
# and ~2.7 m across (it was a 3.1 m upright column), its top tight under the rim, its face leaning in toward the pitch
# at the foot (2a sees it as a trapezoid, wider at the top), its concave inside a dark cabinet (2a's dark wing).
# Round rim+pods 2 (2a full resolution, the pod at truss 41): the white CONVEX face is toward the pitch (r1 had it
# backwards, so 2a's camera saw the dark inside), its far wing curving away into shade; narrower at the foot (a "D"
# seen side on); two small dark grilles side by side low in the middle of the face.
def pod(i):
    ro=_ro(i);sd=Vector((-ro.y,ro.x,0));R=2.0;cc=IN[i]+ro*(0.3+R-RIMW(i));A=0.75;na=10;z0,z1=IZL[i]-2.5,IZL[i]-0.3;LEAN=0.5
    def arc(a,r,z):   # the face leans in at the foot (LEAN m nearer the pitch) and narrows to 0.7 of its top width
        aa=a*(0.7+0.3*(z-z0)/(z1-z0))
        return cc-ro*(LEAN*(z1-z)/(z1-z0))+(-ro*math.cos(aa)+sd*math.sin(aa))*r
    ang=[-A+2*A*k/na for k in range(na+1)]
    nrm=lambda a,w:(-ro*math.cos(a)+sd*math.sin(a))*w
    for rr,w,mi in((R,1,MPD),(R-0.14,-1,MGT)):   # the white face and the dark cabinet behind it
        for k in range(na):
            a0,a1=ang[k],ang[k+1]
            face([P(arc(a0,rr,z0),z0),P(arc(a1,rr,z0),z0),P(arc(a1,rr,z1),z1),P(arc(a0,rr,z1),z1)],mi,
                 [(k/na,0),((k+1)/na,0),((k+1)/na,1),(k/na,1)],nrm((a0+a1)/2,w))
    for a in(-A,A):   # its side edges
        face([P(arc(a,R,z0),z0),P(arc(a,R-0.14,z0),z0),P(arc(a,R-0.14,z1),z1),P(arc(a,R,z1),z1)],MPD,None,sd*(1 if a>0 else -1))
    for zz,wz in((z0,-1),(z1,1)):   # bottom and top edges
        for k in range(na):
            a0,a1=ang[k],ang[k+1]
            face([P(arc(a0,R,zz),zz),P(arc(a1,R,zz),zz),P(arc(a1,R-0.14,zz),zz),P(arc(a0,R-0.14,zz),zz)],MPD,None,Vector((0,0,wz)))
    za,zb=z0+0.45,z0+1.05
    for b0,b1 in((-0.28,-0.04),(0.04,0.28)):   # the two grilles, 2 cm proud
        for k in range(2):
            c0,c1=b0+(b1-b0)*k/2,b0+(b1-b0)*(k+1)/2
            face([P(arc(c0,R+0.02,za),za),P(arc(c1,R+0.02,za),za),P(arc(c1,R+0.02,zb),zb),P(arc(c0,R+0.02,zb),zb)],MLV,
                 [(0,0),(1,0),(1,1),(0,1)],nrm((c0+c1)/2,1))
    for sg in(-1,1):   # hung from the girder on two dark straps
        q=arc(sg*0.4,R-0.07,z1);tube(Vector((q.x,q.y,z1)),Vector((q.x,q.y,IZL[i]-0.15)),0.04,MGT)
PODS={41,43,45,47,49,1,3,5,8,11}|set(range(13,40,2))
# the floodlight row on the inner rim: a light grey open gantry with a dense row of lamp heads on posts standing
# clear against the sky, their faces catching the sun (photo 2a near right), over the rim's thin bright band
MCW=mat('catwalk',0.7,tex='steel')
for bi in sorted(PODS):pod(bi*K)
# Round rim+pods 1 (photo 2a near right, full resolution): each floodlight is a pale grey case (2a 150-214) with a
# finned face, ~0.7 m wide and 0.55 m tall, tipped 35 deg down toward the pitch on a dark stalk off the girder's deck;
# two staggered rows (front low, back high), so by day a jumble with sky and dark steel between, after dark (only the
# finned faces glow, optus_lamp) a dense band right round the opening (3a)
MLC=mat('optus_lamp_case',0.5)
def obox(c,f,s,u,hf,hs,hu,mi):   # a box centred at c on the axes f (forward), s (side), u (up), half sizes hf hs hu
    vs=[c+f*a+s*b+u*d for a in(-hf,hf) for b in(-hs,hs) for d in(-hu,hu)];vv=[bm.verts.new(v) for v in vs]
    for ids,n in(((4,6,7,5),f),((0,1,3,2),-f),((2,3,7,6),s),((0,4,5,1),-s),((1,5,7,3),u),((0,2,6,4),-u)):
        face([vv[k] for k in ids],mi,None,n)
# Round rim+pods 2 (jury: one tidy row of identical dark-faced teeth; 2a is a dense, irregular two-tier cluster, a
# bumpy silhouette about twice as tall, pale heads): two heads at most stations, at varied heights and aims, faces
# near upright (tilted 12 deg, so by day they take the sky's light and read pale, as 2a's), slats in the case's paint
# between narrow lit lines (the night glow keeps its lines)
import random as _rd_;_rng=_rd_.Random(202)
_HE0=json.load(open(os.path.join(me_dir,'survey','halo.json')))['end']
def _head(c_,f,so,u,hf,hs,hu):   # a case and its finned face (three lit bands, 0.30 of the face's height each 0.10/0.44)
    obox(c_,f,so,u,hf,hs,hu,MLC)
    for k in range(3):
        z0_=hu*(-0.18+k*0.13)/0.22;fc=c_+f*(hf+0.01);w_=hs*0.24/0.28
        face([bm.verts.new(fc+so*a+u*b) for a,b in((-w_,z0_),(w_,z0_),(w_,z0_+hu*0.10/0.22),(-w_,z0_+hu*0.10/0.22))],MLP,None,f)
# Build 6 (f) (photo 2a far rim, solved camera, three 100 px windows): two staggered rows mounted on the girder, ~12 heads
# per 100 px in 2a v ~16.5 in round 2's (x0.73: 0.65 a row per station); cases 0.49 m wide and 0.48 m tall (2a's blobs
# at half contrast, scaled as the truss). Round 3 (2a, solved camera): the front row straddles the truss top (no sky under
# the cases), the back row 0.71 m higher and set back; pitch, set-back, height and aim vary head to head as 2a's jumble
_HP=1/0.65
def _rimat(s):   # a point and height on RIM at a fractional station
    i=int(math.floor(s))%N;j=(i+1)%N;t=s-math.floor(s);return RIM[i].lerp(RIM[j],t),IZL[i]*(1-t)+IZL[j]*t,i
if RIMF:
  for back in(0,1):
    s=0.5*_HP*back
    while s<N:
        q,iz,i=_rimat(s);s+=_HP*_rng.uniform(0.7,1.3)
        ro=_ro(i);sd=Vector((-ro.y,ro.x,0))
        q=q+ro*((0.15 if not back else 0.65)+_rng.uniform(-0.12,0.12))
        zh=iz-0.15+(1.34 if not back else 2.05)+_rng.uniform(-0.12,0.12)
        tl=math.radians(_rng.uniform(8,35));yw=_rng.uniform(-0.35,0.35)
        if os.environ.get('OPTUS_NO_HALO')!='1' and math.hypot(q.x-_HE0['c'][0],q.y-_HE0['c'][1])<_HE0['r']+0.4 and q.x>_HE0['cut_x']-0.4:continue   # under HALO's lookout floor (42.1 m)
        fo=(-ro*math.cos(yw)+sd*math.sin(yw));so=Vector((-fo.y,fo.x,0))
        f=fo*math.cos(tl)-Vector((0,0,1))*math.sin(tl);u=fo*math.sin(tl)+Vector((0,0,1))*math.cos(tl)
        c_=Vector((q.x,q.y,zh))
        tube(Vector((q.x,q.y,GT(i))),c_-u*0.24,0.04,MGT)   # its short post off the girder's deck
        _head(c_,f,so,u,0.15,0.245,0.24)
  # Round 3's one final change (2a, solved camera): 2a's far rim (x 170-770, rows ray-cast into our model) is a solid dark
  # beam from 0.4 m over the truss foot up to the rail (0.94-1.14 m, median 1.0), the heads on top of it; the near right at
  # full resolution shows the same beam with posts on its face. Set 0.4 m behind the truss face, so the front row and the
  # posts stand in front of it; it hides the roof trusses' white ends, which showed through the open truss. Its paint and
  # the truss members': optus_beam, 2a's beam in-frame (GroundModels).
  MBM=mat('optus_beam',0.6,tex='optus_gantry')
  if os.environ.get('OPTUS_W3','1')=='1':   # 2a window 3 (x 700-800): 15 heads in 2a v 12 in round 3, three more there
    _g3=[Vector((34.29,63.14)),Vector((41.96,58.59))]   # the window's edges, 2a pixels ray-cast into round 3's model
    _i3=sorted(min(range(N),key=lambda i:(RIM[i].xy-p).length) for p in _g3);_r3=_rng.__class__(203)
    for k in range(3):
        back=k%2;st=_i3[0]+(k+0.5)*(_i3[1]-_i3[0])/3;q,iz,i=_rimat(st)
        ro=_ro(i);sd=Vector((-ro.y,ro.x,0))
        q=q+ro*((0.15 if not back else 0.65)+_r3.uniform(-0.12,0.12))
        zh=iz-0.15+(1.34 if not back else 2.05)+_r3.uniform(-0.12,0.12)
        tl=math.radians(_r3.uniform(8,35));yw=_r3.uniform(-0.35,0.35)
        fo=(-ro*math.cos(yw)+sd*math.sin(yw));so=Vector((-fo.y,fo.x,0))
        f=fo*math.cos(tl)-Vector((0,0,1))*math.sin(tl);u=fo*math.sin(tl)+Vector((0,0,1))*math.cos(tl)
        c_=Vector((q.x,q.y,zh));tube(Vector((q.x,q.y,GT(i))),c_-u*0.24,0.04,MGT);_head(c_,f,so,u,0.15,0.245,0.24)
        print('W3 head %d at model %.2f %.2f %.2f'%(k,c_.x,c_.y,c_.z))
  _RIMB=[RIM[i]+_ro(i)*0.4 for i in range(N)]
  # 13 Dec (43fdc94f 15:13, far-rim split): 2a's 6 px pale flange under the beam (x 190/460/750: y 578-583, 623-628,
  # 658-663, medians 1.9/1.0/1.8 x sky) sits on the sight rays at our rim face at +0.14/+0.04/-0.02 to +0.55/+0.50/+0.50 m
  # over the rim's top (su/dc/flange.py), where our open truss's foot chord and the beam's lower part were (dark). A pale
  # flange there, 8 cm in front of the chord; the beam stops at its top (was 0.6 m: GB + 0.4)
  _mfl=bpy.data.materials['white'].copy();_mfl.name='optus_flange';me.materials.append(_mfl);MFLG=len(me.materials)-1
  wall([RIM[i]-_ro(i)*0.08 for i in range(N)],lambda i:IZL[i]+0.04,lambda i:IZL[i]+0.52,MFLG,1e6,1e6,outward=False,ctr=oc)
  wall(_RIMB,lambda i:IZL[i]+0.52,lambda i:GT(i)+0.45,MBM,1e6,1e6,outward=False,ctr=oc)
  _ring(RIM,lambda i:GT(i)+0.45,0.03,MBM)   # the walkway's rail, behind the front row (2a: one thin line through the posts)
  # _gantry_truss: chords at the foot and top, a vertical every 1.02 m with one diagonal each bay, alternating (2a near
  # right at full resolution: the beam's posts 13.6 px apart at 13.35 px/m, our own rail ray-cast in the same frame), and
  # the walkway floor's cross members every 0.6 m back to RIMD
  _ring(RIM,GB,0.06,MBM);_ring(RIM,GT,0.06,MBM)
  _cum=[0.0]
  for i in range(N):_cum.append(_cum[-1]+(Vector((RIM[(i+1)%N].x-RIM[i].x,RIM[(i+1)%N].y-RIM[i].y))).length)
  import bisect as _bs_
  def _atlen(L_):   # the fractional station at arclength L_ round RIM
      k=min(_bs_.bisect_right(_cum,L_)-1,N-1);return k+(L_-_cum[k])/max(_cum[k+1]-_cum[k],1e-6)
  def _rp(st,zf,back=False):
      q,iz,i=_rimat(st);z=zf(i);return Vector((q.x,q.y,z)) if not back else Vector((q.x,q.y,z))+_ro(i)*max(1.3,RIMW(i))
  nb=int(_cum[-1]/1.02);ss=[_atlen(_cum[-1]*k/nb) for k in range(nb+1)]
  for k in range(nb):
      tube(_rp(ss[k],GB),_rp(ss[k],GT),0.04,MBM)
      tube(_rp(ss[k],GB if k%2 else GT),_rp(ss[k+1],GT if k%2 else GB),0.035,MBM)
  nr=int(_cum[-1]/0.6)
  for k in range(nr):
      st=_atlen(_cum[-1]*k/nr);tube(_rp(st,GB),_rp(st,GB,True),0.03,MGT)
  for i in range(0,N,3):tube(Vector((RIM[i].x,RIM[i].y,GT(i))),Vector((RIM[i].x,RIM[i].y,GT(i)+0.45)),0.03,MBM)
for i in range(N if not RIMF else 0):
    ro=_ro(i);sd=Vector((-ro.y,ro.x,0))
    for back in((0,1) if _rng.random()<0.8 else (_rng.randrange(2),)):
        q=RIM[i]+ro*(1.0 if back else 0.4)+sd*_rng.uniform(-0.25,0.25)
        zh=GZL[i]+(2.0 if back else 1.25)+_rng.uniform(-0.25,0.35)
        tl=math.radians(_rng.uniform(5,20));yw=_rng.uniform(-0.25,0.25)
        if os.environ.get('OPTUS_NO_HALO')!='1' and math.hypot(q.x-_HE0['c'][0],q.y-_HE0['c'][1])<_HE0['r']+0.4 and q.x>_HE0['cut_x']-0.4:continue   # under HALO's lookout floor (42.1 m)
        fo=(-ro*math.cos(yw)+sd*math.sin(yw));so=Vector((-fo.y,fo.x,0))
        f=fo*math.cos(tl)-Vector((0,0,1))*math.sin(tl);u=fo*math.sin(tl)+Vector((0,0,1))*math.cos(tl)
        c_=Vector((q.x,q.y,zh))
        tube(Vector((q.x,q.y,GZL[i])),c_-u*0.25,0.04,MGT)   # stalk
        obox(c_,f,so,u,0.15,0.28,0.22,MLC)
        for k in range(3):   # the finned face: three lit bands 1 cm proud of the case's front (round 4, photo 04: every
            # head on the north span reads lit, a near-continuous band; r3's 4 cm lines were under a pixel there, so the
            # heads read as pale cases; now 10 cm each, 0.30 of the face)
            z0_=-0.18+k*0.13;fc=c_+f*0.16
            face([bm.verts.new(fc+so*a+u*b) for a,b in((-0.24,z0_),(0.24,z0_),(0.24,z0_+0.10),(-0.24,z0_+0.10))],MLP,None,f)
# the walkway's open rail (2a: posts and two rails with sky between, no solid band)
if not RIMF:_ring(RIM,lambda i:GZL[i]+1.1,0.04,MGT);_ring(RIM,lambda i:GZL[i]+0.55,0.03,MGT)
for i in range(0,N if not RIMF else 0,3):tube(Vector((RIM[i].x,RIM[i].y,GZL[i])),Vector((RIM[i].x,RIM[i].y,GZL[i]+1.1)),0.035,MGT)
# the lower lamp platform under the roof's back at truss 41-42 (photo 2a near right, full resolution: a 14 m pale grey
# walkway hung under the fabric with a rail and a row of six lamp heads aimed at the pitch; located by marching 2a's
# camera rays through its ends to where they pass ~2 m under the fabric: 39.5, -96.5 to 37.5, -107.0, fabric 38-40 m)
_pa,_pb=Vector((39.5,-96.5,0)),Vector((37.5,-107.0,0));_pz=37.2
_pd=(_pb-_pa).normalized();_pn=Vector((-_pd.y,_pd.x,0))
if _pn.dot(oc-_pa)<0:_pn=-_pn   # toward the pitch
_pc=Vector(((_pa.x+_pb.x)/2,(_pa.y+_pb.y)/2,_pz));_pl=(_pb-_pa).length/2
obox(_pc,_pn,_pd,Vector((0,0,1)),0.8,_pl,0.12,MCW)   # the deck
for sg in(-1,1):
    tube(_pc+_pn*0.8*sg-_pd*_pl+Vector((0,0,1.0)),_pc+_pn*0.8*sg+_pd*_pl+Vector((0,0,1.0)),0.04,MCW)   # rails
    for k in range(5):
        p=_pc+_pn*0.8*sg+_pd*_pl*(-1+k/2);tube(p,p+Vector((0,0,1.0)),0.035,MCW)
for k in range(3):   # hangers to the fabric's steel
    p=_pc+_pd*_pl*(-0.9+k*0.9);tube(p+Vector((0,0,1.0)),p+Vector((0,0,2.8)),0.05,MCW)
for k in range(6):
    p=_pc+_pn*0.45+_pd*_pl*(-0.85+k*0.34)+Vector((0,0,0.55));tl=math.radians(25)
    f=_pn*math.cos(tl)-Vector((0,0,1))*math.sin(tl);u=_pn*math.sin(tl)+Vector((0,0,1))*math.cos(tl)
    obox(p,f,_pd,u,0.15,0.28,0.22,MLC)
    for j in range(3):
        z0_=-0.15+j*0.12;fc=p+f*0.16
        face([bm.verts.new(fc+_pd*a+u*b) for a,b in((-0.24,z0_),(0.24,z0_),(0.24,z0_+0.04),(-0.24,z0_+0.04))],MLP,None,f)
# primary trusses (white, photo 2a): a triangular lattice in each valley, square to the edge, ending at the membrane's tip (Google Earth
# close views: the lattice stops at the gutter line, 2026-11-22 overlay)
for bi in range(NB):
    i=bi*K;o=RF[i];n=INS[i];sd=Vector((-EN[i][1],EN[i][0],0))
    def at(t,dz=0.0,off=0.0,o=o,n=n,sd=sd,i=i):
        p=o.lerp(n,t)+sd*off;return Vector((p.x,p.y,ZM(i,t)+dz))   # on the valley line, arch feet and all
    # 13 Dec (43fdc94f 15:13): the top chord ends 1.2 m over the fabric at the tip (2a x 765: 1.14 m; 04 x 617/706: ~1.3 m), was 0.9
    top=lambda t:(0.6+2.6*min(t/0.3,1.0) if t<0.3 else 3.2-2.0*(t-0.3)/0.7)
    nseg=16;HW=1.2
    for s_ in range(nseg):
        t0,t1=s_/nseg,(s_+1)/nseg;tm=(t0+t1)/2
        for sg in(-1,1):
            tube(at(t0,top(t0),sg*HW),at(t1,top(t1),sg*HW),0.3,MW)
            tube(at(t0,top(t0),sg*HW),at(tm,0.25),0.13,MW);tube(at(tm,0.25),at(t1,top(t1),sg*HW),0.13,MW)
        tube(at(t0,0.25),at(t1,0.25),0.3,MW)
        tube(at(t0,top(t0),-HW),at(t0,top(t0),HW),0.12,MW)
        tube(at(t0,top(t0),-HW if s_%2 else HW),at(t1,top(t1),HW if s_%2 else -HW),0.11,MW)
    # the lattice's end at the rim: 13 Dec (43fdc94f 15:53, photo 2a x 510 and x 764 at 8x, su/ps/_tips.png): no post
    # above the flange; a pale slanted foot from the bottom chord's end down onto the flange's top, ~3 px (0.24 m) wide
    tube(at(1,top(1),-HW),at(1,top(1),HW),0.08,MW)
    tube(at(1,0.25),Vector((RIM[i].x,RIM[i].y,IZL[i]+0.52)),0.12,MW)
    for sg in(-1,1):tube(at(0,0.0,sg*HW),at(0,top(0),sg*HW),0.15,MW)
_ring(RIMD,(lambda i:GB(i)) if RIMF else (lambda i:GZL[i]),0.08,MGT)   # the gantry deck's back edge, dark

# --- HALO, the rooftop climb's platform on the west roof (survey/halo.json, traced off the straight-down Google Earth
# shot): a deck whose outline is the hull of the lean-out ring and the half-round lookout, an open centre in the ring,
# an oval opening in the deck, glass rails round every edge, a lift/stair drum. Its own mesh ('halo'): HALO opened in
# 2021, so a check against an older photo (2a, Jan 2018) builds without it (OPTUS_NO_HALO=1, never shipped).
_NOHALO=os.environ.get('OPTUS_NO_HALO')=='1'
_bmM,_uvM=bm,uv;bm=bmesh.new();uv=bm.loops.layers.uv.new('UVMap')
HJ=json.load(open(os.path.join(me_dir,'survey','halo.json')))
def _circ(c,r,n=48,a0=0.0):return [(c[0]+r*math.cos(a0+2*math.pi*k/n),c[1]+r*math.sin(a0+2*math.pi*k/n)) for k in range(n)]
def _hull(pts):
    pts=sorted(set(pts));cr=lambda o,a,b:(a[0]-o[0])*(b[1]-o[1])-(a[1]-o[1])*(b[0]-o[0]);lo=[];hi=[]
    for q in pts:
        while len(lo)>=2 and cr(lo[-2],lo[-1],q)<=0:lo.pop()
        lo.append(q)
    for q in reversed(pts):
        while len(hi)>=2 and cr(hi[-2],hi[-1],q)<=0:hi.pop()
        hi.append(q)
    return lo[:-1]+hi[:-1]
def _caps(a,b,r,n=24):
    ang=math.atan2(b[1]-a[1],b[0]-a[0])
    return [(b[0]+r*math.cos(ang-math.pi/2+math.pi*k/n),b[1]+r*math.sin(ang-math.pi/2+math.pi*k/n)) for k in range(n+1)]+\
           [(a[0]+r*math.cos(ang+math.pi/2+math.pi*k/n),a[1]+r*math.sin(ang+math.pi/2+math.pi*k/n)) for k in range(n+1)]
_hr=HJ['ring'];_he=HJ['end'];_ho=HJ['opening'];ZH=HJ['deck_top'];ZH0=ZH-HJ['deck_thick']
# The deck west of cut_x keeps its traced outline (hull of the ring and deck_end); east of it the lookout is its own D
# (straight-down Google Earth, 12 Dec 2026): a walk 1.2 m wide on the arms and 2.1 m at the tip round a see-through
# grating, where a solid half-disc had stood 1.9 m too far south and thrown a full shadow on the turf.
_XC=_he['cut_x']
def _clipx(L,xc):   # the part of the closed loop L west of x=xc (Sutherland-Hodgman, one edge)
    o=[]
    for k in range(len(L)):
        a=L[k];b=L[(k+1)%len(L)];ia=a[0]<=xc;ib=b[0]<=xc
        if ia:o.append(a)
        if ia!=ib:t=(xc-a[0])/(b[0]-a[0]);o.append((xc,a[1]+t*(b[1]-a[1])))
    return o
def _arcx(c,r,xc,n=72):   # the arc of circle (c,r) east of x=xc, south end to north end, ends on x=xc
    h=math.acos(max(-1.0,min(1.0,(xc-c[0])/r)));return [(c[0]+r*math.cos(-h+2*h*k/n),c[1]+r*math.sin(-h+2*h*k/n)) for k in range(n+1)]
_w=_clipx(_hull(_circ(_hr['c'],_hr['r_out'],96)+_circ(HJ['deck_end']['c'],HJ['deck_end']['r'],96)),_XC)
_k=[k for k in range(len(_w)) if abs(_w[k][0]-_XC)<1e-9 and abs(_w[(k+1)%len(_w)][0]-_XC)<1e-9][0]   # the cut edge, south->north
_w=_w[_k:]+_w[:_k];_D=_arcx(_he['c'],_he['r'],_XC)
assert _w[0][1]<_D[0][1]-0.5 and _D[-1][1]<_w[1][1]+0.1,'lookout D must sit inside the cut edge'
# the D's north end and the deck's north edge meet within a few cm: drop the deck's cut point when the D's is north of it
_out=[_w[0]]+_D+(_w[1:] if _D[-1][1]<_w[1][1]-0.02 else _w[2:])
print('HALO lookout D: cut %.1f south step %.2f m, north step %.2f m'%(_XC,_D[0][1]-_w[0][1],_w[1][1]-_D[-1][1]))
_grate=_arcx(_he['grate_c'],_he['grate_r'],_XC,48)
_holes=[_circ(_hr['c'],_hr['r_in'],72),_caps(_ho['a'],_ho['b'],_ho['r']),_grate]
def _loopfill(loops,z,up):
    es=[]
    for L in loops:
        vs=[bm.verts.new((x,y,z)) for x,y in L]
        es+=[bm.edges.new((vs[k],vs[(k+1)%len(vs)])) for k in range(len(vs))]
    r=bmesh.ops.triangle_fill(bm,use_beauty=True,use_dissolve=False,edges=es)
    for f in r['geom']:
        if isinstance(f,bmesh.types.BMFace):
            f.material_index=MST;f.normal_update()
            if (f.normal.z<0)==up:f.normal_flip()
_loopfill([_out]+_holes,ZH,True);_loopfill([_out]+_holes,ZH0,False)
def _band(L,z0,z1,mi,inside=False):
    for k in range(len(L)):
        a=L[k];b=L[(k+1)%len(L)];vs=[P(Vector((a[0],a[1],0)),z0),P(Vector((b[0],b[1],0)),z0),P(Vector((b[0],b[1],0)),z1),P(Vector((a[0],a[1],0)),z1)]
        n=Vector((b[1]-a[1],-(b[0]-a[0]),0)).normalized()*(-1 if inside else 1)
        face(vs,mi,[(0,0),(1,0),(1,1),(0,1)],n)
_band(_out,ZH0,ZH,MST)
for L in _holes:_band(L,ZH0,ZH,MST,inside=True)
for L in [_out]+_holes[:2]:   # glass rails on every edge but the grating's (it is floor, walked on)
    _band(L,ZH,ZH+HJ["rail_h"],MG)
    for k in range(len(L)):
        a=L[k];b=L[(k+1)%len(L)];tube(Vector((a[0],a[1],ZH+HJ['rail_h'])),Vector((b[0],b[1],ZH+HJ['rail_h'])),0.05,MST)
# the lookout's grating floor: matt steel bars (no glass sheet), bearing bars north-south at 'pitch', cross bars at
# 'cross'; Google Earth sees the seats through it, so mostly air (94% open). Its own mesh, named nocast_*: the game
# draws no shadow from it (GroundModels). The sun's shadow map drew the 3 cm bars as thick lines, and the turf took
# about half shade from a floor that lets 94% through: a dome on 2a's turf where the real floor throws ~6% (S3d).
_gc,_gr,_gb=_he['grate_c'],_he['grate_r'],_he['bar'];_gz=ZH-_gb
_bm0,_uv0=bm,uv;bm=bmesh.new();uv=bm.loops.layers.uv.new('UVMap')
_x=_XC+_he['pitch']/2
while _x<_gc[0]+_gr:
    _h=math.sqrt(max(0.0,_gr*_gr-(_x-_gc[0])**2));tube(Vector((_x,_gc[1]-_h,_gz)),Vector((_x,_gc[1]+_h,_gz)),_gb,MST);_x+=_he['pitch']
_y=_gc[1]-_gr+_he['cross']/2
while _y<_gc[1]+_gr:
    _h=math.sqrt(max(0.0,_gr*_gr-(_y-_gc[1])**2));tube(Vector((max(_XC,_gc[0]-_h),_y,_gz)),Vector((_gc[0]+_h,_y,_gz)),_gb,MST);_y+=_he['cross']
_gme=bpy.data.meshes.new('nocast_halo_grating')
for _m in me.materials:_gme.materials.append(_m)
bm.to_mesh(_gme);bm.free();bm,uv=_bm0,_uv0
_hd=HJ['drum'];_dc=_circ(_hd['c'],_hd['r'],32);_band(_dc,ZH,ZH+_hd['h'],MW)
face([P(Vector((x,y,0)),ZH+_hd['h']) for x,y in _dc],MW,[(0,0)]*len(_dc),Vector((0,0,1)))
_hme=bpy.data.meshes.new('halo')
for _m in me.materials:_hme.materials.append(_m)
bm.to_mesh(_hme);bm.free();bm,uv=_bmM,_uvM
if not _NOHALO:
    for _n,_me in (('halo',_hme),('nocast_halo_grating',_gme)):bpy.context.scene.collection.objects.link(bpy.data.objects.new(_n,_me))

    # Google Earth (east and north close views): no white Y columns outside the glass, only slim white posts in the
    # dark open strip between the glass's head and the roof's fascia (drawn in the glass texture, bronze.py).
# bowl seating inside, turf
FE=J['fence'];oc=Vector((FE['c'][0],FE['c'][1],0));ang=FE['ang'];U=Vector((math.cos(ang),math.sin(ang),0));Vv=Vector((-math.sin(ang),math.cos(ang),0))   # bowl front = measured fence oval
U=Vector((math.cos(ang),math.sin(ang),0));Vv=Vector((-math.sin(ang),math.cos(ang),0))
def ell(d,a=82.2,b=64.05):
    du,dv=d.dot(U),d.dot(Vv);k=1/math.sqrt((du/a)**2+(dv/b)**2);return oc+d*k
L0=[ell((RF[i]-oc).normalized(),FE['a'],FE['b']) for i in range(N)]
# The bowl's three visible rakes, each an offset of the roof edge that moves out 1.3-2.8 m a metre of height.
# survey/tier_fit.json is fitted to 312 Google Earth hovers from four cameras inside the bowl (tierfit.py):
# d = c0 + c1 cos th + c2 sin th + slope*h, rms 1.1 m (upper), 1.1 m (middle), 1.6 m (lower), 1 m height readouts.
# The upper tier's front overhangs the middle tier by ~6 m. Published: five tiers (worldconstructionnetwork).
TF=json.load(open(os.path.join(me_dir,'survey','tier_fit.json')))
def RT(nm,h):
    c=TF[nm]['c'];return RING(lambda i:c[0]+c[1]*math.cos(TH[i])+c[2]*math.sin(TH[i])+TF[nm]['slope']*h)
ZL0,ZL1,ZM0,ZM1,ZU0,ZU1=2.0,6.5,8.0,17.5,19.5,33.5
LA=RT('lower',ZL0);LB=RT('lower',ZL1);LC=RT('mid',ZM0);LD=RT('mid',ZM1);LE=RT('upper',ZU0);LF=RT('upper',ZU1)
# Photo 2a from its solved spot (item1/fit2.py, round 2): the rings keep the survey's plan, but the middle tier's front
# stands higher (ribbon 8-9 m, a dark overhang under it) and the upper tier's front differs by side: ends 20.7 m,
# south 23.0 m, north 20.0 m (blended over 8 deg inside the side's span).
ZM0=9.0
_gap=[((LA[i]-oc).length-(L0[i]-oc).length) for i in range(N)]
print('bowl front behind the match fence: min %.1f max %.1f m'%(min(_gap),max(_gap)))
# bowl: stand texture = one real seating bay (063), u once per bay along the ring, v by height through the three tiers
SL=arcs(L0);BAYL=SL[N]/NB
SU=[SL[i]/BAYL for i in range(N+1)]
KN=[(0,1.0),(ZL0,0.95),(ZM1,0.71),(ZU0,0.667),(ZU1,0.0)]
def VZ(z):
    for (z0,f0),(z1,f1) in zip(KN,KN[1:]):
        if z<=z1:return 1-(f0+(f1-f0)*(z-z0)/(z1-z0))
    return 1.0
def rake(Ra,za,Rb,zb,rowsn,sel=None,uvza=None,vf=None,mi=None,skip=None):
    """za: a height, or a list of N (front height per vertex); the texture's v then runs from uvza; vf: v of a height
    (default VZ, the three tiers' shared map); mi: material (default the stand texture); skip(i,row): leave that
    station's row out (row 1 = the front row), for cuts (tunnels, the walkway under each screen)"""
    MS_=MS if mi is None else mi
    zl=za if isinstance(za,list) else [za]*N;un=za if not isinstance(za,list) else uvza
    VZ=vf or globals()['VZ']
    pr=None
    for r_ in range(rowsn+1):
        t=r_/rowsn;z=[zl[i]+(zb-zl[i])*t for i in range(N)];zu=un+(zb-un)*t;R_=[Ra[i].lerp(Rb[i],t) for i in range(N)]
        cur=[P(R_[i],z[i]) for i in range(N)]
        if pr is not None:
            low=[P(R_[i],pz[i]) for i in range(N)];zm=pzu+0.6*(zu-pzu)
            for i in range(N):
                if sel and not sel(i):continue
                if skip and skip(i,r_):continue
                j=(i+1)%N;cc=(Ra[i]+Ra[j])/2-oc;cc.z=0;inw=-cc.normalized()
                face([pr[i],pr[j],low[j],low[i]],MS_,[(SU[i],VZ(pzu)),(SU[i+1],VZ(pzu)),(SU[i+1],VZ(zm)),(SU[i],VZ(zm))],Vector((0,0,1)))
                face([low[i],low[j],cur[j],cur[i]],MS_,[(SU[i],VZ(zm)),(SU[i+1],VZ(zm)),(SU[i+1],VZ(zu)),(SU[i],VZ(zu))],inw)
        pr=cur;pz=z;pzu=zu
def swall(R,z0,z1,sel=None):
    lo=[P(R[i],z0) for i in range(N)];hi=[P(R[i],z1) for i in range(N)]
    for i in range(N):
        if sel and not sel(i):continue
        j=(i+1)%N;cc=(R[i]+R[j])/2-oc;cc.z=0
        face([lo[i],lo[j],hi[j],hi[i]],MS,[(SU[i],VZ(z0)),(SU[i+1],VZ(z0)),(SU[i+1],VZ(z1)),(SU[i],VZ(z1))],-cc.normalized())
# The three sides differ (photo 2a from its solved spot, D:/Temp/claude/optus_cam/item1 fit_south.py, fit_suites.py):
#  - north (world bearing 31-149 deg): no middle tier; under the top tier a stack of three suite levels (white slab,
#    a few rows of balcony seats, dark glass) over a concourse behind the lower tier;
#  - south (-149 to -31): a short middle tier to 14.6 m, then two glazed storeys (14.6-15.9, 17.3 up) round a white slab;
#  - the ends: the middle tier to its top, its back a dark glazed storey with white posts; a teal ribbon board along its
#    front, round the south too.
# World bearing of each vertex: the game frame (x along the ground to the east goal, north positive) from the model's
# fit to photo 2a (glTF (bx,bz,-by) less the ground centre (-27.32, 0, 5.16), turned -11.07 deg).
_t=math.radians(-11.07);_ct,_st_=math.cos(_t),math.sin(_t)
def _wa(v):
    qx,qz=v.x+27.32,-v.y-5.16;return math.degrees(math.atan2(_st_*qx-_ct*qz,_ct*qx+_st_*qz))
WA=[_wa(LD[i]) for i in range(N)]
INN=[31.0<a<149.0 for a in WA];INS=[-149.0<a<-31.0 for a in WA];INE=[not(a or b) for a,b in zip(INN,INS)]
nN=lambda i:INN[i];nS=lambda i:INS[i];nE=lambda i:INE[i];nNot=lambda i:not INN[i]
def BK(R,dd):
    """ring R moved dd m away from the field (along the roof edge's normal, as every ring is offset)"""
    return [Vector((R[i].x+dd*EN[i][0],R[i].y+dd*EN[i][1],0.0)) for i in range(N)]
def posts(R,z0f,z1f,sel,r=0.18,step=K//2,mi=None):
    for i in range(0,N,step):
        if sel(i):tube(Vector((R[i].x,R[i].y,z0f(i))),Vector((R[i].x,R[i].y,z1f(i))),r,MPS if mi is None else mi)
_rib=os.path.join(TX,'ribbon.png')
if not os.path.exists(_rib):   # the LED ribbon's teal (photo 2a, medians at y 1012-1026: 16-46, 99-122, 116-133)
    _im=bpy.data.images.new('ribbon_src',64,16);_px=[]
    for y in range(16):
        for x in range(64):
            k=0.92 if x%16==0 else 1.0;_px+=[24/255*k,106/255*k,124/255*k,1.0]
    _im.pixels=_px;_im.filepath_raw=_rib;_im.file_format='PNG';_im.save()
MRIB=mat('ribbon',0.5)   # MRIB: MRB is optus_rimlight's
def _sm(x,e0,e1):
    t=max(0.0,min(1.0,(x-e0)/(e1-e0)));return t*t*(3-2*t)
# the upper tier's front: 20.7 m at the ends and the south (S3: photo 2a's south fascia foot measured 20.1-20.2 m at
# x 2450, 2700 and 2900, so the old 23 m hump there is gone), 20.0 m on the north
ZU0V=[20.7+_sm(a,31,39)*(1-_sm(a,141,149))*(20.0-20.7) for a in WA]
# Suite build (13 Dec, photo 2a ruler from its GPS-spot camera, spread over 25 eyes within 5 m of GPS +-0.25-0.7 m):
# the upper tier's front (its pale fascia's top) stands higher than the rake's foot on the north, 21.5 m (2a: 20.8-21.5).
# The rake keeps its line (ZU0V up to ZU1); the rows under the new front are trimmed (_kt) and a deck at ZUF covers them.
# The south is unchanged: like for like on 2a (same pixels, survey 306-322) its fascia and slab sit within ~2 px of the
# photo's, and the photo's two floors there are storeys A and B below.
# Its two ends (round 2, no step): straight ramps from the ends' 20.7 m, east over bearings 31-51 (2a: the fascia top
# climbs smoothly 20.6 -> 21.1 m over survey 40-51, foot 20.1 -> 20.5), west over 109-149 (04: level within 2 px across
# survey 146-164, so the climb is spread far into the side).
ZUF=[20.7+0.8*max(0.0,min(1.0,(a-31)/20,(149-a)/40)) for a in WA]
def _kt(i):   # upper rows trimmed at station i: every row whose tread starts under the new front
    return max(0,math.ceil((ZUF[i]-ZU0V[i])/((ZU1-ZU0V[i])/24)-0.02))
# S3 r2: two tunnel mouths cut into the lower tier (photo 2a, labelled stations s3/r2/tun_lab.png): white cheek walls
# sloping with the rake, a flat white slab over the back of the big one, a dark inside, the floor at field level.
# (first station, last+1, slab front row line, back row line; the lower tier has 15 rows)
# Round 2 (D): a third on the north (photo 04, x 717-790 of 2016, survey ~146-151: its top 0.66 of the way up the lower
# tier with the new rows, its floor at the field; a first try at stations 328-338 drew it 36 px west)
# Round 3 (photo 04, x 640-880): that north mouth's slab is a thin grey band at its top only (one row deep, 0.35 m),
# its cheeks slope with the rake down to the front rail with a white stair string beside each (one station wide, no
# seats on it), and its inside is pale grey and lit, not dark (TUNLIT)
# Round 5 (photo 04 at 1:1, x 690-810): that mouth's lintel is a bright band at y 586-595 (model: row line 11, 4.1-5.3 m),
# a grey balustrade over it (580-585) with the crowd on, the rows above it seated; its cheeks grey (0.35-0.40), each with
# a grey stair ~2 stations wide (15 px); inside dark (0.04-0.08) down to the back wall at row line 14, a red lit sign on it
# (x 757-770, y 614-621), a dim warm lit patch over that (x 755-775, y 596-608), a dark post at x 740-749, the floor dark
# (0.12). The 2a mouths are other mouths (survey ~50-74, facing ~95 deg away), so they keep their white paint.
TUN=[(112,123,8,11),(162,166,2,4),(322,332,11,11)]
TUNLIT={322};TUNBACK={322:14}
def _intun(i,r):return any(a<=i<b and r<=tr for a,b,ts,tr in TUN)
def _instr(i,r):return _intun(i,r) or any(i in(a-2,a-1,b,b+1) and r<=tr for a,b,ts,tr in TUN if a in TUNLIT)
swall(LA,0.0,ZL0,sel=lambda i:not any(a<=i<b for a,b,ts,tr in TUN))
rake(LA,ZL0,LB,ZL1,15,skip=_intun)
# Round 2 (D, photos 04 and 2a): on the north long side the lower tier runs on 7 more rows (5.6 m, same rake) up to the
# club balcony's front: no open walkway between (04: the crowd runs straight up under the balcony's slab; its lower tier
# spans 39 px v the old model's 28; both cameras put the club front ~7 m nearer the field than the old one, ~0.5 m higher)
NXR=7;ZLX=ZL1+(ZL1-ZL0)*NXR/15;LBX=[LB[i]+(LB[i]-LA[i])*(NXR/15) for i in range(N)]
rake(LB,ZL1,LBX,ZLX,NXR,sel=nN)
_lr=lambda i,t:LA[i].lerp(LB[i],t/15);_lz=lambda t:ZL0+(ZL1-ZL0)*t/15
# Round 4 (photo 04): that slab's grey band is ~8 px, 1.05 m (r3's 0.35 m drew 3 px); its inside a lit warm room
# (optus_tunroom: the concrete, warmed and lit after dark, NIGHT_GLOW)
_mtr=bpy.data.materials['concrete'].copy();_mtr.name='optus_tunroom';me.materials.append(_mtr);MTNR=len(me.materials)-1
_mtf=bpy.data.materials['concrete'].copy();_mtf.name='optus_tunfloor';me.materials.append(_mtf);MTF=len(me.materials)-1
_mts=bpy.data.materials['optus_lamp'].copy();_mts.name='optus_tunsign';me.materials.append(_mts);MTSG=len(me.materials)-1
_mtl=bpy.data.materials['optus_lamp'].copy();_mtl.name='optus_tunlamp';me.materials.append(_mtl);MTLP=len(me.materials)-1
def _tunpanel(s0,s1,t,z0,z1,mi,i0):   # a panel on the back wall (row line t), stations s0..s1 (fractional), 3 cm proud
    q=lambda s:_lr(int(s),t).lerp(_lr(int(s)+1,t),s-int(s))+fw_*0.03
    fw_=-(Vector((LA[i0].x,LA[i0].y,0))-oc).normalized()
    face([P(q(s1),z0),P(q(s0),z0),P(q(s0),z1),P(q(s1),z1)],mi,None,fw_)
for a,b,ts,tr in TUN:
    fwd=lambda i:-(Vector((LA[i].x,LA[i].y,0))-oc).normalized()
    if a in TUNLIT:   # round 5: the north mouth from photo 04 at 1:1
        tb=TUNBACK[a];zt=_lz(tr);zu=zt-1.2
        for i in range(a,b):
            j=i+1
            face([P(LA[i],0.02),P(LA[j],0.02),P(_lr(j,tb),0.02),P(_lr(i,tb),0.02)],MTF,None,Vector((0,0,1)))   # floor
            face([P(_lr(i,tb),0.0),P(_lr(j,tb),0.0),P(_lr(j,tb),zu),P(_lr(i,tb),zu)],MTNR,None,fwd(i))           # back
            face([P(_lr(i,ts),zu),P(_lr(j,ts),zu),P(_lr(j,tb),zu),P(_lr(i,tb),zu)],MTNR,None,Vector((0,0,-1)))   # ceiling
            face([P(_lr(i,ts),zu),P(_lr(j,ts),zu),P(_lr(j,ts),zt),P(_lr(i,ts),zt)],MW,None,fwd(i))               # lintel
            fo=fwd(i)*0.05;face([P(_lr(i,ts)+fo,zt),P(_lr(j,ts)+fo,zt),P(_lr(j,ts)+fo,zt+0.6),P(_lr(i,ts)+fo,zt+0.6)],MPS,None,fwd(i))   # balustrade
        _tunpanel(325.0,327.2,tb,0.4,1.25,MTSG,a)    # the red sign
        _tunpanel(323.2,327.5,tb,2.0,3.5,MTLP,a)     # the dim warm lit patch
        _tunpanel(329.4,331.0,tb,0.0,zu,MX,a)        # the dark post
        for e,sg in ((a,1),(b,-1)):   # the cheeks, grey, 0.15 m thick, tops 0.6 m over the stair; the stair 2 stations wide
            sd=(LA[e+sg]-LA[e]);sd.z=0;sd.normalize();ins=sd*0.15
            face([P(LA[e],0.0),P(_lr(e,ts),0.0),P(_lr(e,ts),zt+0.6),P(LA[e],ZL0+0.6)],MPS,None,-sd)
            q0,q1,q2=LA[e]+ins,_lr(e,ts)+ins,_lr(e,tb)+ins
            face([P(q0,0.0),P(q1,0.0),P(q1,zt+0.6),P(q0,ZL0+0.6)],MPS,None,sd)
            face([P(q1,0.0),P(q2,0.0),P(q2,zu),P(q1,zu)],MTNR,None,sd)
            s0,s1=(e-2,e) if sg==1 else (e,e+2)
            face([P(LA[s0],ZL0+0.03),P(LA[s1],ZL0+0.03),P(_lr(s1,tr),zt+0.03),P(_lr(s0,tr),zt+0.03)],MPS,None,Vector((0,0,1)))
        continue
    zt=_lz(tr);zu=zt-0.6   # the two 2a mouths, as shipped
    TMI,TMS=MRC,MW   # inside paint; slab paint
    for i in range(a,b):
        j=i+1
        face([P(LA[i],0.02),P(LA[j],0.02),P(_lr(j,tr),0.02),P(_lr(i,tr),0.02)],MC,None,Vector((0,0,1)))   # floor
        face([P(_lr(i,tr),0.0),P(_lr(j,tr),0.0),P(_lr(j,tr),zu),P(_lr(i,tr),zu)],TMI,None,fwd(i))           # back
        face([P(_lr(i,ts),zu),P(_lr(j,ts),zu),P(_lr(j,tr),zu),P(_lr(i,tr),zu)],TMI,None,Vector((0,0,-1)))   # slab underside
        face([P(_lr(i,ts),zt),P(_lr(j,ts),zt),P(_lr(j,tr),zt),P(_lr(i,tr),zt)],TMS,None,Vector((0,0,1)))     # slab top
        face([P(_lr(i,ts),zu),P(_lr(j,ts),zu),P(_lr(j,ts),zt),P(_lr(i,ts),zt)],TMS,None,fwd(i))              # slab front
    for e,sg in ((a,1),(b,-1)):   # the cheeks: white outside, dark inside (0.15 m in)
        sd=(LA[e+sg]-LA[e]);sd.z=0;sd.normalize();ins=sd*0.15
        face([P(LA[e],0.0),P(_lr(e,ts),0.0),P(_lr(e,ts),zt),P(LA[e],ZL0+0.6)],MW,None,-sd)
        face([P(_lr(e,ts),0.0),P(_lr(e,tr),0.0),P(_lr(e,tr),zt),P(_lr(e,ts),zt)],MW,None,-sd)
        q=[_lr(e,ts)+ins,_lr(e,tr)+ins]
        face([P(q[0],0.0),P(q[1],0.0),P(q[1],zu),P(q[0],zu)],TMI,None,sd)
# the middle tier's front: the ribbon board (8-9 m) over a dark overhang 3 m deep (photo 2a: a dark band under the
# ribbon the whole way round, the lower tier's walkway in the overhang's shade)
LCk=BK(LC,3.0)
flat(LB,c(ZL1),LCk,c(ZL1),MC,sel=nNot)
wall(LC,c(ZM0-1.0),c(ZM0),MRIB,6.0,1e6,outward=False,ctr=oc,sel=nNot)
flat(LC,c(ZM0-1.0),LCk,c(ZM0-1.0),MX,up=False,sel=nNot)
wall(LCk,c(ZL1),c(ZM0-1.0),MX,1e6,1e6,outward=False,ctr=oc,sel=nNot)
# under the upper tier: its slab follows the rake 1 m below the treads, over the middle tier's back rows
def _zr(i,R):
    """the upper tier's tread height over ring R"""
    e=Vector((EN[i][0],EN[i][1],0));f=(R[i]-LE[i]).dot(e)/max(0.1,(LF[i]-LE[i]).dot(e))
    return ZU0V[i]+(ZU1-ZU0V[i])*max(0.0,min(1.0,f))
ZUB=[_zr(i,LD)-1.0 for i in range(N)]
def zsof(i,R):
    """the upper tier's underside over ring R (straight from LE at its front less 0.9 back to LD at ZUB)"""
    e=Vector((EN[i][0],EN[i][1],0));f=(R[i]-LE[i]).dot(e)/max(0.1,(LD[i]-LE[i]).dot(e))
    return ZU0V[i]-0.9+(ZUB[i]-(ZU0V[i]-0.9))*max(0.0,min(1.0,f))
# ends: the middle tier to its top, then a concourse under the upper tier: a pale grey beam along its front, grey
# columns, a dark recessed back (photo 2a: one dark deck band, ~40 px, at the far end)
MROWS=17
rake(LC,ZM0,LD,ZM1,MROWS,sel=nE)
# S3 r2 (photo 2a's ends: a deep dark gallery behind the top row, thin dark posts; r1's flush back wall read as navy
# glass behind a ring of pale posts and a pale beam): the gallery's floor runs 3 m back to a dark wall, under a dark
# ceiling, with thin dark posts 1.5 m in
# 13 Dec (43fdc94f 15:22, reading (A); rake table su/dc/band.py): on the end block photo 2a shows, ramp to ramp (2a x
# 797-1983, model bearing -28.5..50.7 deg), the photo's shaded seat rows run on back under the slab, 12-16 px above
# the sunlit edge where ours showed bare back wall (every ray in our band hit it); our top rows are 5 px apart there,
# so 3 more rows, same going and rise; the gallery and its thin posts move back behind them
# 43fdc94f 15:33 (i): the photo's own count, 3 rows where its shaded band is 13-16 px, 2 where it is 11-12 px: from 2a's
# column at x 1600 (station 0.88, bearing -1.6 deg; 6x crop su/ps/band_change.png) on to the far ramp, 2 rows
XR=3;ZMX=ZM1+(ZM1-ZM0)*XR/MROWS;ZM2=ZM1+(ZM1-ZM0)*2/MROWS
_bb=lambda i:INE[i] and -28.5<=math.degrees(math.atan2(LD[i].y,LD[i].x))<=50.7
_bb2=lambda i:_bb(i) and _bb((i+1)%N)
_r3=lambda i:_bb(i) and math.degrees(math.atan2(LD[i].y,LD[i].x))>-1.62   # 3 rows
_r32=lambda i:_r3(i) and _r3((i+1)%N)
LD2=[LD[i]+(LD[i]-LC[i])*(2/MROWS) if _bb(i) else LD[i] for i in range(N)]
LDX=[LD[i]+(LD[i]-LC[i])*(XR/MROWS) if _r3(i) else LD2[i] for i in range(N)]
_zx=lambda i:ZMX if _r3(i) else (ZM2 if _bb(i) else ZM1)
rake(LD,ZM1,LD2,ZM2,2,sel=_bb2)
rake(LD2,ZM2,LDX,ZMX,1,sel=_r32)
print('end block: 3 rows on %d stations, 2 on %d'%(sum(map(_r3,range(N))),sum(1 for i in range(N) if _bb(i) and not _r3(i))))
print('end block: %d stations, rows to %.2f m; gallery ceiling over them %.2f-%.2f m'%(sum(map(_bb,range(N))),ZMX,min(ZUB[i] for i in range(N) if _bb(i)),max(ZUB[i] for i in range(N) if _bb(i))))
LDe=BK(LDX,3.0)
flat(LDX,_zx,LDe,_zx,MRC,sel=nE)
wall(LDe,_zx,lambda i:ZUB[i],MRC,1e6,1e6,outward=False,ctr=oc,sel=nE)
flat(LD,lambda i:ZUB[i],LDe,lambda i:ZUB[i],MX,up=False,sel=nE)
posts(BK(LDX,1.5),_zx,lambda i:ZUB[i],nE,r=0.09,step=K,mi=MRC)
# and its ten columns (2a x 813, 948, 1082, 1213, 1343, 1472, 1600, 1728, 1854, 1983: pale, 6-7 px, slab to seats):
# each where its pixel's sight ray (cam2a_pc, model eye -114.50, -48.13; hit on b26's back wall, su/dc/col10.py)
# crosses our old top row's line (LD), standing on that row's tread up to the soffit; round, 6.5 px at its distance
_E=Vector((-114.504,-48.132))
for _h,_mpx in (((60.22,70.37),.1051),((71.26,61.90),.1074),((79.68,50.96),.1085),((86.39,38.87),.1089),((91.22,25.77),.1088),
                ((94.03,12.04),.1080),((94.75,-1.93),.1066),((93.37,-15.85),.1047),((89.96,-29.12),.1022),((84.44,-41.90),.0990)):
    _d=(Vector(_h)-_E).normalized();_best=None
    for i in range(N):
        j=(i+1)%N
        if not _bb2(i):continue
        a_,b_=LD[i].xy,LD[j].xy;e_=a_-b_;r_=a_-_E;dt_=_d.x*e_.y-_d.y*e_.x
        if abs(dt_)<1e-9:continue
        t_=(r_.x*e_.y-r_.y*e_.x)/dt_;w_=(_d.x*r_.y-_d.y*r_.x)/dt_
        if 0<=w_<=1 and t_>0 and (_best is None or t_<_best[0]):_best=(t_,a_.lerp(b_,w_),i,w_)
    if _best is None:print('end block column: sight ray misses the block',_h);continue
    _q=_best[1];_zs=zsof(_best[2],[Vector((_q.x,_q.y,0))]*N)
    cyl(_q.x,_q.y,ZM1,_zs,6.5*_mpx/2,MPS,n=12,smooth=True)
    print('end block column at station %.2f: %.2f %.2f, %.2f-%.2f m, d %.2f m'%(_best[2]+_best[3],_q.x,_q.y,ZM1,_zs,6.5*_mpx))
flat(LD,lambda i:ZUB[i],LE,lambda i:ZU0V[i]-0.9,MU,up=False,sel=nNot)
# south (photo 2a, S3: heights from rays at x 2450, 2700, 2900): the middle tier to 15.3 m; storey B, a thin dark strip
# (the boxes) under a grey concrete front with a low rail and a row of pale balcony seats on it, to 16.8; a grey
# concrete slab to 17.6; storey A, a dark recessed deck (two rows of balcony seats in its shade, grey posts) up to the
# upper tier's pale fascia (20.1-20.7). Two dark bands, as 2a.
ZMS=15.3;LDs=[LC[i].lerp(LD[i],(ZMS-8.0)/(ZM1-8.0)) for i in range(N)];SROWS=13
ZSB,ZSA=16.8,17.6
ZBX=ZMS-0.6   # the middle tier's top row stops here; the boxes' dark strip is the 0.6 m above it
rake(LC,ZM0,LDs,ZBX,SROWS,sel=nS)
LBx=BK(LDs,0.9)
flat(LDs,c(ZBX),LBx,c(ZBX),MC,sel=nS)
wall(LBx,c(ZBX),c(ZMS),MRC,1e6,1e6,outward=False,ctr=oc,sel=nS)
flat(LDs,c(ZMS),LBx,c(ZMS),MRC,up=False,sel=nS)
wall(LDs,c(ZMS),c(ZMS+0.45),MPS,1e6,1e6,outward=False,ctr=oc,sel=nS)   # storey B's concrete front (a parapet)
SBb=BK(LDs,1.9)
rake(LDs,ZMS,SBb,ZMS+0.3,1,sel=nS)   # a row of balcony seats behind it, on the floor (the seat test needs 1.2 m clear)
wall(SBb,c(ZMS+0.3),c(ZSB),MRC,1e6,1e6,outward=False,ctr=oc,sel=nS)
flat(SBb,c(ZSB),LDs,c(ZSB),MRC,up=False,sel=nS)
for i in range(N):   # storey B's low rail (2a: low glass, the seats seen through it)
    if INS[i]:j=(i+1)%N;tube(Vector((LDs[i].x,LDs[i].y,ZMS+1.0)),Vector((LDs[j].x,LDs[j].y,ZMS+1.0)),0.04,MST)
wall(LDs,c(ZSB),c(ZSA),MPS,1e6,1e6,outward=False,ctr=oc,sel=nS)   # the grey slab
SAg=BK(LDs,2.4)
rake(LDs,ZSA,SAg,ZSA+0.9,2,sel=nS)
# S3 r2: storey A runs 2.1 m deeper behind its seats (a dark gallery, not a wall at the seat backs), its posts thin and
# dark at the seats' back (r1: pale posts at the front read as a ring of white blocks)
SAk=BK(LDs,4.5)
flat(SAg,c(ZSA+0.9),SAk,c(ZSA+0.9),MRC,sel=nS)
wall(SAk,c(ZSA+0.9),lambda i:zsof(i,SAk),MRC,1e6,1e6,outward=False,ctr=oc,sel=nS)
flat(SAg,lambda i:zsof(i,SAg),SAk,lambda i:zsof(i,SAk),MX,up=False,sel=nS)
for i in range(N):   # storey A's rail
    if INS[i]:j=(i+1)%N;tube(Vector((LDs[i].x,LDs[i].y,ZSA+1.0)),Vector((LDs[j].x,LDs[j].y,ZSA+1.0)),0.04,MST)
posts(BK(LDs,2.55),c(ZSA+0.9),lambda i:zsof(i,BK(LDs,2.55)),nS,r=0.09,step=K,mi=MRC)
# north: the concourse behind the lower tier (a dark back wall under the stack), then levels C, B and A, each a thin
# white slab front on LE, balcony rows rising back from it, dark glass behind them up to the next slab
NBk=BK(LE,3.0)
# Suite build (13 Dec, photo 2a ruler, survey 46-72; 04 agrees at 100-146 within its +-1 m): the club level's slab edge
# 8.5-9.1 with four club rows to ~12 m, pale slab edges 13.6-14.5 and 17.5-18.4 each with two balcony rows, dark
# suites behind, the top suites up to the fascia (20.6-21.5). Was 7.5-8.1 / 12.4-13.0 / 16.3-16.9.
# Round 2 (D): the club level's front stands on the lower tier's new back row (LBX), its floor 9.6 m, four rows to 11.5
# (2.1 m under the next slab), its dark back at the suites' slab front (LEj).
SUITES=[(9.3,9.6,11.5,3.0,4,13.6),(13.9,14.5,15.6,1.6,2,17.5),(17.8,18.4,19.5,1.2,2,None)]   # slab foot, top, seats' top, depth, rows, glass top (None: the upper tier's front)
# S3 r2 (Sonnet: r1's stack read as scaffolding, posts in front of thin slabs): each slab 0.9 m thick and jutting 0.5 m
# past the seats, a deep dark gallery 2.5 m behind the balcony rows, thin round pale columns set back at the glass
_ceil=NBk;LEj=BK(LE,-0.5)
# Round 4 (photo 04, x 620-760): the stack's west end. The club level stops at survey ~153.6 (04 x 730), the two suite
# levels at ~157.1 (x 680); between them and the end stand a glazed block: at the club level a dark glass panel over a
# grey beam with two warm lamps at its foot, above it a lit two-storey glass box (x 640-680)
WCL,WSU=142.6,146.1
nNc=lambda i:INN[i] and WA[i]<WCL;nNs=lambda i:INN[i] and WA[i]<WSU
# Round 4 (photo 04 at night, x 950-1250): the rooms behind the suite glass lit warm (round 5: station by station, POCK),
# the club level's back lit green-yellow (screens on a lit wall); all after dark only (NIGHT_GLOW)
_mcl=bpy.data.materials['optus_recess'].copy();_mcl.name='optus_clubback';me.materials.append(_mcl);MCB=len(me.materials)-1
_msl=bpy.data.materials['optus_recess'].copy();_msl.name='optus_suitelamp';me.materials.append(_msl);MSLp=len(me.materials)-1
# Round 5 (photo 04, x 680-1300 = survey ~111-157, where its camera holds): each station's room is lit warm when >= 15% of
# its room pixels between the slab bands are warm-lit (L > 0.07, B < 0.62 G, R > G); runs of such stations, by bearing.
# Middle level: photo lit 0.130 (3,703 px) v dark 0.073 (12,151 px); top: 0.068 (946 px) v 0.048 (8,697 px). East of
# bearing 100 the 04 camera misses by 13-23 px (round 3), so no pockets are copied there.
POCK={1:[(100.8,101.7),(103.2,103.7),(105.7,107.2),(108.1,108.6),(117.9,118.9),(122.8,123.3),(124.3,126.2),(131.9,132.8),
         (133.3,134.2),(137.8,138.2),(143.1,143.5),(144.8,146.1)],
      2:[]}   # top: none. Through the room's own pixels (b17: its glow pure green v not, 2,558 px) the photo's "lit"
              # stations read no brighter than its dark ones (0.041 v 0.051, steady over a 3-5 px mask shift)
for k_,(sb_,st_,ss_,dp_,rw_,gt_) in enumerate(SUITES):
    sl_=nNc if k_==0 else nNs
    gtf=c(gt_) if gt_ is not None else (lambda i:ZUF[i]-0.3)   # the top suites' ceiling 0.3 m under the deck (2 m over the back row: the shared seat rule)
    FR,FJ=(LBX,LBX) if k_==0 else (LE,LEj)   # the club level: no jut (it would roof the lower tier's back row)
    if k_!=1:flat(_ceil,c(sb_-0.3),FJ,c(sb_-0.3),MX,up=False,sel=sl_)
    wall(FJ,c(ZLX) if k_==0 else c(sb_-0.3),c(st_),MPS,1e6,1e6,outward=False,ctr=oc,sel=sl_)
    if k_:flat(LEj,c(st_),LE,c(st_),MPS,sel=sl_)
    Gk=BK(FR,dp_);rake(FR,st_,Gk,ss_,rw_,sel=sl_)
    # round 3: the club level runs back under the suites (2a: its columns stand in line under theirs, its dark back behind)
    Gd=BK(LE,SUITES[1][3]+2.5) if k_==0 else BK(LE,dp_+2.5)
    flat(Gk,c(ss_),Gd,c(ss_),MRC,sel=sl_)
    if k_==0:flat(LEj,c(gt_),Gd,c(gt_),MX,up=False,sel=sl_)   # the club's ceiling back to its dark wall
    if k_==0:wall(Gd,c(ss_),gtf,MCB,1e6,1e6,outward=False,ctr=oc,sel=sl_)
    else:   # round 5: no ceiling-light band (no photo twin); the back wall lit warm only where 04 shows a lit room
        pk_=lambda i,k=k_:any(lo-0.05<=WA[i]<hi-0.05 for lo,hi in POCK[k])
        wall(Gd,c(ss_),gtf,MSU,1e6,1e6,outward=False,ctr=oc,sel=lambda i:sl_(i) and not pk_(i))
        wall(Gd,c(ss_),gtf,MSLp,1e6,1e6,outward=False,ctr=oc,sel=lambda i:sl_(i) and pk_(i))
    # Round 3 (photo 2a: the columns ~0.75 m round, pale, floor to ceiling just behind the balcony rows, whose seats hide
    # their feet; r2's were 0.24 m posts)
    Gp=BK(LE,SUITES[1][3]+0.4) if k_==0 else BK(FR,dp_+0.4)
    # Build 6 (photo 2a, x 207/375/530/675 on every level = stations 159/144/128/113 through its camera; the 16-station
    # pitch put two of them at 160 and 112, 12 and 7 px off): those two moved a station; and the two end columns 2a shows
    # that the pitch missed at the middle level's glazed end (x 745, station 105). 2a's ten columns on the end block's top
    # level (x 813-1983) are built with that block (below, after the middle tier's rake)
    for i in [{160:159,112:113}.get(i,i) for i in range(0,N,K)]+{1:[105]}.get(k_,[]):
        if sl_(i):cyl(Gp[i].x,Gp[i].y,ss_,gtf(i),0.375*(0.9 if k_==1 else 1.0),MPS,n=12,smooth=True)   # (b) round 2: middle -10% (2a edges at 6x: photo mean 9.2 px v ours 10.1)
    if k_==0:   # (b) round 2 (photo 2a at 6x, club band y 994-1008): thin pale columns between the main ones, x 121, 296,
        # 457 (3-4 px v the main ones' 6-8 px: 0.19 m round); each where 2a's sight ray (cam2a_pc, model eye -114.50,
        # -48.13) to its pixel's hit in b23 crosses the columns' line
        _E=Vector((-114.504,-48.132))
        # x 121's diameter from the photo's 3 px at its distance (0.0914 m/px: 0.27 m; 43fdc94f 15:13, it read 7 v 3)
        for _h,_rr in ((Vector((4.07,91.97)),0.137),(Vector((16.95,89.11)),0.19),(Vector((29.5,84.96)),0.19)):
            _d=(_h-_E).normalized();_best=None
            for i in range(N):
                j=(i+1)%N
                if not(sl_(i) and sl_(j)):continue
                a_,b_=Gp[i].xy,Gp[j].xy;e_=a_-b_;r_=a_-_E;dt_=_d.x*e_.y-_d.y*e_.x   # E + t d = a + w (b - a)
                if abs(dt_)<1e-9:continue
                t_=(r_.x*e_.y-r_.y*e_.x)/dt_;w_=(_d.x*r_.y-_d.y*r_.x)/dt_
                if 0<=w_<=1 and t_>0 and (_best is None or t_<_best[0]):_best=(t_,a_.lerp(b_,w_),i)
            if _best:cyl(_best[1].x,_best[1].y,ss_,gtf(_best[2]),_rr,MPS,n=10,smooth=True);print('club thin column at station %.2f'%(_best[2]+0.0))
    for i in range(N):   # the balcony's rail (2a: a thin rail over clear glass at each slab edge)
        if sl_(i):j=(i+1)%N;tube(Vector((FJ[i].x,FJ[i].y,st_+1.0)),Vector((FJ[j].x,FJ[j].y,st_+1.0)),0.04,MST)
    _ceil=Gd
    _iend=max(i for i in range(N) if sl_(i))+1   # the level's open west end, closed by a dark side wall
    _zb,_zt=(ZLX,gt_) if k_==0 else (sb_-0.3,gtf(_iend))
    face([P(FJ[_iend],_zb),P(Gd[_iend],_zb),P(Gd[_iend],_zt),P(FJ[_iend],_zt)],MRC,None,-(LA[_iend+1]-LA[_iend]).normalized())
flat(_ceil,lambda i:ZUF[i]-0.3,LE,lambda i:ZUF[i]-0.3,MX,up=False,sel=nNs)
_mgb=bpy.data.materials['optus_recess'].copy();_mgb.name='optus_glassbox';me.materials.append(_mgb);MGBx=len(me.materials)-1
_mbl=bpy.data.materials['optus_lamp'].copy();_mbl.name='optus_blocklamp';me.materials.append(_mbl);MBL=len(me.materials)-1
sbk=lambda i:INN[i] and WA[i]>=WCL;sbx=lambda i:INN[i] and WA[i]>=WSU
wall(LBX,c(ZLX),c(ZLX+1.8),MX,1e6,1e6,outward=False,ctr=oc,sel=sbk)       # the lamps' dark band (04: y 540-555, ~1.9 m)
wall(LBX,c(ZLX+1.8),c(11.6),MPS,1e6,1e6,outward=False,ctr=oc,sel=sbk)     # the grey beam (y 530-540, ~1.2 m)
_mgz=bpy.data.materials['optus_recess'].copy();_mgz.name='optus_glazed';me.materials.append(_mgz);MGZ=len(me.materials)-1
wall(LBX,c(11.6),c(14.5),MGZ,1e6,1e6,outward=False,ctr=oc,sel=sbk)        # the dark glass panel (y 500-530)
flat(LBX,c(14.5),LE,c(14.5),MX,sel=sbk)   # round 5: dark (04 there: 0.13 grey; the slab paint read 0.77 face-up)
wall(LE,c(14.5),lambda i:ZUF[i]-0.9,MGBx,1e6,1e6,outward=False,ctr=oc,sel=sbx)   # the lit glass box (x 640-680, y 460-500)
flat(NBk,c(SUITES[0][0]-0.3),LBX,c(SUITES[0][0]-0.3),MX,up=False,sel=sbk)   # its underside over the concourse, as the club's
for wa_ in (148.2,144.3):   # its two warm lamps (04 x 650 and 707), at the dark band's foot; round 5: 0.9 x 0.8 m (04 core ~7 x 5 px)
    i=min(range(N),key=lambda k:abs(WA[k]-wa_)) ;j=i+1;tg=(LBX[j]-LBX[i]);tg.z=0;tg.normalize();nm_=Vector((-tg.y,tg.x,0))
    if nm_.dot(oc-LBX[i])<0:nm_=-nm_
    q=LBX[i]+nm_*0.05
    face([P(q-tg*0.45,ZLX+0.05),P(q+tg*0.45,ZLX+0.05),P(q+tg*0.45,ZLX+0.85),P(q-tg*0.45,ZLX+0.85)],MBL,None,nm_)
print('glazed block: club from WA %.1f, suites from %.1f; ZLX %.2f'%(WCL,WSU,ZLX))
# white end walls where the middle tier changes: it stops at the north (bearing 31 and 149), it steps down to the south's
# shorter tier (photo 2a: a white sloping end wall at the south-east corner)
for b in range(N):
    a_=(b-1)%N
    if INE[a_]!=INE[b] and (INN[a_] or INN[b]):   # round 2: dark at the west end (04: a dark glazed block at ~157)
        face([P(LC[b],ZL1),P(LD[b],ZL1),P(LD[b],ZM1+1.2),P(LC[b],ZM0+1.2)],MRC if WA[b]>90 else MW,[(0,0),(1,0),(1,1),(0,1)])
        face([P(LB[b],ZL1),P(LBX[b],ZL1),P(LBX[b],ZLX)],MRC if WA[b]>90 else MW,[(0,0),(1,0),(1,1)])   # the new rows' cheek
    if INE[a_]!=INE[b] and (INS[a_] or INS[b]):
        face([P(LDs[b],ZMS),P(LD[b],ZMS),P(LD[b],ZM1+1.2),P(LDs[b],ZMS+1.2)],MW,[(0,0),(1,0),(1,1),(0,1)])
wall(LE,lambda i:ZUF[i]-0.9,lambda i:ZUF[i],MPS,1e6,1e6,outward=False,ctr=oc)   # the upper tier's fascia, pale grey
_LEc=[LE[i].lerp(LF[i],_kt(i)/24) for i in range(N)];_kz=[ZU0V[i]+(ZU1-ZU0V[i])*_kt(i)/24 for i in range(N)]
flat(LE,lambda i:ZUF[i],_LEc,lambda i:ZUF[i],MC,sel=lambda i:_kt(i)>0)   # the deck over the trimmed front rows
wall(_LEc,lambda i:ZUF[i],lambda i:_kz[i],MC,1e6,1e6,outward=False,ctr=oc,sel=lambda i:_kt(i)>0)   # its step up to the first kept row
# the upper tier: 24 rows (2a: a row every 4.5 px over 19.5-33.5 m); the stand texture is laid one painted row (91 px of
# seats.png) per built row, so its rows no longer beat against the built ones (render: twice as many rows as 2a)
UROWS=24;_vup=lambda z:1.0-(ZU1-z)/(ZU1-ZU0)*UROWS*91/4096
# S3 r2: the screens stand back from r1's spot, each moved 3.1 m along photo 2a's ray (scaled 1.0149 about the eye, so
# its outline in 2a holds; s3/r2/scrmove.py), which clears photo 3a's eye (now 1.0 m in front of screen 1's face, r1
# had it 2.1 m behind). Under each: the front two rows, then a walkway (2a: people standing under the screen; 3a is
# taken from it, a rail in front, seats below) back past the frame to a dark wall, the screen on two slim piers.
SCR_ZB,SCR_ZT,SCR_HW,SCR_FR,SCR_D=25.78,36.43,16.24,0.6,1.5
# S3e (Build 1): the face drawn to photo 2a's outline of screen 1 on its plane (rays from 2a's solved spot, c22/tri_scr.py):
# outer edge 32.4 m across, 25.78-35.83 m high, its top on the arch feet' line where r2's rose into the scallops; a thin
# dark edge 0.12 m (2a: the face's own blue rim, no grey frame) and 0.4 m deep (photo 2022 sees no side, under 0.55 m).
# The SCR_ values above stay as the walkway, piers, seat cuts and the open wall's outer edges were laid out from them.
SF_HW,SF_ZB,SF_ZT,SF_FR,SF_D=16.07,25.90,35.71,0.12,0.4
def _near(p):
    """the ring station whose bearing from the bowl's middle is nearest p's"""
    a=math.atan2(p.y-oc.y,p.x-oc.x)
    return min(range(N),key=lambda k:abs(math.remainder(math.atan2(LE[k].y-oc.y,LE[k].x-oc.x)-a,math.tau)))
_S1o=Vector((84.4146,15.9936,0));_i1=_near(_S1o);_d1=(_S1o-LE[_i1]).dot(Vector((EN[_i1][0],EN[_i1][1],0)))
_i2=_near(Vector((-147.28,-28.46,0)));_S2o=LE[_i2]+Vector((EN[_i2][0],EN[_i2][1],0))*_d1
_S1=Vector((87.356,16.917,0))
_n2=(oc-_S2o);_n2.z=0;_n2.normalize();_S2=_S2o-_n2*3.07
def _uf(i,p):
    """p's place on the upper tier at station i, 0 (front) .. 1 (top row)"""
    e=Vector((EN[i][0],EN[i][1],0));return (p-LE[i]).dot(e)/max(0.1,(LF[i]-LE[i]).dot(e))
SCRS=[]
# S3 r2b, the open wall beside each screen (Baggins 6; photo 2a crop x 1180-1680, y 730-900, s3/r2b): the seats stop
# short of the screen, 42 px (4.4 m at the screen's 9.45 px/m) from its left edge, and 28 px at the walkway to 45 px
# at the top (3.0 to 4.8 m) from its right, a slanted edge; between, a glazed steel wall in the screen's plane from its
# bottom to its top, sky through it. Below, the walkway runs on under the wall. 2a looks at screen 1's face with +t to
# its right; screen 2, the mirror of screen 1, has the slanted side on its -t.
def _wgap(k,side,f):
    """the open wall's width beyond the screen face's edge (m), screen k, side +-1 along t, f 0 (walkway) .. 1 (top)"""
    return 3.0+1.8*f if side*(1 if k==0 else -1)>0 else 4.4
for k_,C2_ in enumerate((_S1,_S2)):
    n_=(oc-C2_);n_.z=0;n_.normalize();t_=Vector((-n_.y,n_.x,0));ic=_near(C2_)
    rb=int(math.ceil(_uf(ic,C2_-n_*(SCR_D+0.8))*UROWS))   # the walkway's back row line
    def _lat(i,C2_=C2_,t_=t_):return ((LE[i]+LE[(i+1)%N])/2-C2_).dot(t_)
    gi={i for i in range(N) if min(abs(i-ic),N-abs(i-ic))<N//8 and abs(_lat(i))<SCR_HW+_wgap(k_,1 if _lat(i)>0 else -1,0.0)}
    wi={i:_lat(i) for i in range(N) if min(abs(i-ic),N-abs(i-ic))<N//8 and SCR_HW+SCR_FR-1.0<abs(_lat(i))<SCR_HW+_wgap(k_,1 if _lat(i)>0 else -1,1.0)}
    SCRS.append((C2_,n_,t_,rb,gi,k_,wi));print('screen at (%.2f, %.2f): walkway row lines 4-%d over %d stations'%(C2_.x,C2_.y,rb,len(gi)))
WROW=4   # r2b: the rows kept in front of the walkway (2a: 3-4 seat rows under the screen, 22 px; r2's 2 were too few)
def _inwalk(i,r):return any(i in gi and WROW<r<=rb for C2_,n_,t_,rb,gi,k_,wi in SCRS)
def _inwing(i,r):
    """seats behind the open wall: above the walkway, out to the wall's measured edge at that row"""
    for C2_,n_,t_,rb,gi,k_,wi in SCRS:
        if i in wi and r>rb and abs(wi[i])<SCR_HW+_wgap(k_,1 if wi[i]>0 else -1,(r-rb)/max(1,UROWS-rb)):return True
    return False
# S3 r2b, the upper tier's top edge (Baggins 6; photo 2a's seat top traced against r2's every 40 px, s3/r2b/topedge.py,
# then rows through the camera match, rowpx.py): 2a's top seats end lower, by 13-18 px on the left (bearing over 40 deg
# from the bowl's middle; 2.5-3 rows at 5.0-6.3 px a row), ~5 px by screen 1 and right of it (1 row), 9-20 px further
# right (2 rows). There a glazed band (2a 143/173/189, darker than the open sky) stands on the first empty row, up to
# the old rail's height, with grey rails at its foot, middle and top and grey posts.
def _bo(i):return math.degrees(math.atan2(LE[i].y-oc.y,LE[i].x-oc.x))
_DD=[(-180,2.0),(-25,2.0),(-20,1.0),(22,1.0),(28,2.0),(38,2.0),(44,3.0),(75,3.0),(90,2.0),(180,2.0)]
def _dd(b):
    for (b0,d0),(b1,d1) in zip(_DD,_DD[1:]):
        if b0<=b<=b1:return d0+(d1-d0)*(b-b0)/(b1-b0)
    return 2.0
TG=[(UROWS-_dd(_bo(i)))/UROWS for i in range(N)]   # the glazed band's foot, as a fraction of the tier's depth
def _upskip(i,r):return r<=_kt(i) or _inwalk(i,r) or _inwing(i,r) or r>math.floor(UROWS*TG[i]+1e-6)   # no seat behind the band
def _ingi(i):return any(i in gi for C2_,n_,t_,rb,gi,k_,wi in SCRS)
# r2b render 1: the treads behind the band rose above it as a tan wall; 2a shows sky over the band, so they go
def _rkskip(i,r):return r<=_kt(i) or _inwalk(i,r) or (not _ingi(i) and r>=math.floor(UROWS*TG[i]+1e-6)+2)
rake(LE,ZU0V,LF,ZU1,UROWS,uvza=ZU0,vf=_vup,mi=MTR,skip=_rkskip)
_ur=lambda i,t:LE[i].lerp(LF[i],t/UROWS);_uz=lambda i,t:ZU0V[i]+(ZU1-ZU0V[i])*t/UROWS
for C2_,n_,t_,rb,gi,k_,wi in SCRS:
    zf=lambda i:_uz(i,WROW)
    for i in gi:
        j=(i+1)%N;fw=-(Vector((LE[i].x,LE[i].y,0))-oc).normalized()
        face([P(_ur(i,WROW),zf(i)),P(_ur(j,WROW),zf(j)),P(_ur(j,rb),zf(j)),P(_ur(i,rb),zf(i))],MVD,None,Vector((0,0,1)))   # walkway
        zw=lambda k:max(_uz(k,rb),SF_ZB-SF_FR)   # S3e: up to the thinner frame's foot (the seats behind showed between)
        face([P(_ur(i,rb),zf(i)),P(_ur(j,rb),zf(j)),P(_ur(j,rb),zw(j)),P(_ur(i,rb),zw(i))],MVD,None,fw)   # the dark void's back
        for hz in (0.5,1.0):tube(Vector((_ur(i,WROW).x,_ur(i,WROW).y,zf(i)+hz)),Vector((_ur(j,WROW).x,_ur(j,WROW).y,zf(j)+hz)),0.03,MOR)   # rail
        # the void's dark again 1.2 m in front of its back, 1 m tall (2a: the recess runs straight down to the seat row;
        # the tier's sloping soffit poked up through the walkway's back, z 22.98-23.4, and caught the sun as a white ledge,
        # 200/196/182 in r2b4 at 2a rows 876-877; at 0.2 m it still showed as white dashes, 255, rows 877-882, where the
        # soffit crosses the walkway floor about 0.9 m in front of the back, s3/r2b/pixray.py at x 1209 and 1448)
        face([P(_ur(i,rb)+fw*1.2,zf(i)),P(_ur(j,rb)+fw*1.2,zf(j)),P(_ur(j,rb)+fw*1.2,zf(j)+1.0),P(_ur(i,rb)+fw*1.2,zf(i)+1.0)],MVD,None,fw)
    for e in [k for k in range(N) if (k in gi)!=(((k-1)%N) in gi)]:   # the seat blocks' ends either side, a step above the treads
        sd=(LE[(e+1)%N]-LE[e]);sd.z=0;sd.normalize()
        face([P(_ur(e,WROW),zf(e)),P(_ur(e,rb),zf(e)),P(_ur(e,rb),_uz(e,rb)+0.5),P(_ur(e,WROW),zf(e)+0.5)],MPR,None,sd)
# the glazed band on the top edge: one panel per station from the first empty row's tread, 1.1 m tall (r2b render 1:
# up to ZU1+1.1 it drew 28 px where 2a's band, seat top to top rail, is 12-14 px, ~2 rows), its rails
_gp=lambda i:LE[i].lerp(LF[i],TG[i]);_gz=lambda i:ZU0V[i]+(ZU1-ZU0V[i])*math.floor(UROWS*TG[i]+1e-6)/UROWS;_gt=lambda i:_gz(i)+1.1
for i in range(N):
    j=(i+1)%N;fw=-(Vector((LE[i].x,LE[i].y,0))-oc).normalized()
    if _ingi(i):continue   # behind the screens
    face([P(_gp(i),_gz(i)),P(_gp(j),_gz(j)),P(_gp(j),_gt(j)),P(_gp(i),_gt(i))],MBG,None,fw)
    for fz in (0.0,0.45,1.0):
        za,zb_=_gz(i)+1.1*fz,_gz(j)+1.1*fz
        tube(Vector((_gp(i).x,_gp(i).y,za))+fw*0.05,Vector((_gp(j).x,_gp(j).y,zb_))+fw*0.05,0.05 if fz==1.0 else 0.03,MOR)
for i in range(0,N,4):
    if not _ingi(i):
        fw=-(Vector((LE[i].x,LE[i].y,0))-oc).normalized();tube(Vector((_gp(i).x,_gp(i).y,_gz(i)))+fw*0.05,Vector((_gp(i).x,_gp(i).y,_gt(i)))+fw*0.05,0.06,MOR)
# behind the top row: a deck to the facade (r2's white rail there is gone: the glazed band takes its place)
flat(LF,c(ZU1),[FP(i,ZU1) for i in range(N)],c(ZU1),MD)
# S3: the two big screens, set into the upper tier at each end, 32 x 10.5 m, face 25.55-36.05 m, facing the bowl's
# middle (screen 1: photo 2a's far end, rays from its solved spot, s3/rayscr.py, scrpos.py; screen 2: photos 3a/3b,
# the mirror of screen 1 slid 14.3 m along its face to fit 3a, same height, s3/scr2.py). A dark grey frame 0.6 m round
# the face and 1.5 m deep, standing on a dark base down into the tier. No brands: the match lays the game's own
# scoreboard over the black face.
def _tierz(p):
    """the upper tier's tread height under point p (nearest ring station)"""
    i=min(range(N),key=lambda k:(LE[k]-p).length+(LF[k]-p).length)
    e=Vector((EN[i][0],EN[i][1],0));f=(p-LE[i]).dot(e)/max(0.1,(LF[i]-LE[i]).dot(e))
    return ZU0V[i]+(ZU1-ZU0V[i])*max(0.0,min(1.0,f))
def _box8(q,mi):
    """box from 8 corners (bottom 4 then top 4, counter-clockwise from above), outward normals"""
    v=[bm.verts.new(tuple(p)) for p in q];cc=sum(q,Vector())/8
    for ff in ([0,3,2,1],[4,5,6,7],[0,1,5,4],[1,2,6,5],[2,3,7,6],[3,0,4,7]):
        vs=[v[k] for k in ff];m_=sum((q[k] for k in ff),Vector())/4;face(vs,mi,[(0,0),(1,0),(1,1),(0,1)],m_-cc)
# (screen 2 at the same depth behind its tier's front as screen 1: the 3a fit fixes only its bearing.) r2: no base box;
# two slim dark piers (2a: dark square legs at a quarter and three quarters of the width) from the walkway up.
for C2_,n_,t_,rb,gi,k_,wi in SCRS:
    def _q(hw,z0,z1,d0,d1,s0=0.0):   # corners: across s0+-hw, heights z0..z1, depths d0 (front) .. d1 (back) behind the face
        return [C2_+t_*(s0+s)-n_*d+Vector((0,0,z)) for z in (z0,z1) for s,d in ((-hw,d0),(hw,d0),(hw,d1),(-hw,d1))]
    _box8(_q(SF_HW+SF_FR,SF_ZB-SF_FR,SF_ZT+SF_FR,0.0,SF_D),MSF)
    zw_=_uz(_near(C2_),WROW)
    # r2b (Baggins 3): 2a's supports are dark grey (102/97/100) and wide, 30 px = 3.2 m, at a quarter and three quarters;
    # S3e: set back 0.6-1.3 m behind the face as before, up to the thinner frame's foot
    for s0 in (-SCR_HW/2,SCR_HW/2):_box8(_q(1.6,zw_,SF_ZB-SF_FR,0.6,1.3,s0),MPR)
    # r2b (Baggins 6): the open wall each side, glazed, in a plane 0.3 m behind the screen's face; grey rails across it
    # (2a's mullions every ~13 px = 1.4 m) and a grey post at its outer edge. S3e: clear glass (Oval3DTurf.CLEAR_GLASS),
    # sky through it as in 2a, where r2b's slate sheet read opaque; upright mullions every 3.3 m (2a: ~95 px at 28.7 px/m)
    za,zt=SF_ZB-SF_FR,SF_ZT+SF_FR
    for sg in (-1,1):
        g0,g1=SCR_HW+_wgap(k_,sg,0.0),SCR_HW+_wgap(k_,sg,1.0);si=SF_HW+SF_FR
        W_=lambda s,z,d=0.3:C2_+t_*(sg*s)-n_*d+Vector((0,0,z))
        face([bm.verts.new(tuple(p)) for p in ((W_(si,za),W_(g0,za),W_(g1,zt),W_(si,zt)) if sg>0 else (W_(g0,za),W_(si,za),W_(si,zt),W_(g1,zt)))],MGW,[(0,0),(1,0),(1,1),(0,1)],n_)
        for z_ in _np0.arange(za+1.4,zt-0.3,1.4):
            go=g0+(g1-g0)*(z_-za)/(zt-za);tube(W_(si,z_,0.25),W_(go,z_,0.25),0.04,MOR)
        for s_ in _np0.arange(si+3.3,g0-0.5,3.3):tube(W_(s_,za,0.25),W_(s_,zt,0.25),0.04,MOR)
        tube(W_(g0,za,0.25),W_(g1,zt,0.25),0.10,MOR)
    fc=[C2_+t_*s+n_*0.03+Vector((0,0,z)) for s,z in ((-SF_HW,SF_ZB),(SF_HW,SF_ZB),(SF_HW,SF_ZT),(-SF_HW,SF_ZT))]
    face([bm.verts.new(tuple(p)) for p in fc],MSCR,[(0,0),(1,0),(1,1),(0,1)],n_)
    print('screen at (%.2f, %.2f): walkway at %.2f m, the frame from %.2f m'%(C2_.x,C2_.y,zw_,SF_ZB-SF_FR))
# no turf inside the bowl and no plaza beyond the podium edge: the game draws the turf (director: "Leave field out")
def prism(pts,h,roofmi,wallmi,glassband=False,louvre_from=None):
    pts=[Vector((p[0],p[1],0)) for p in pts];n=len(pts);cc=sum(pts,Vector())/n
    lo=[P(p,0.0) for p in pts];mid=[P(p,h-2.2) for p in pts];mi2=[P(p,h-0.7) for p in pts];hi=[P(p,h) for p in pts]
    s0=0.0
    for i in range(n):
        j=(i+1)%n;w=((pts[i]+pts[j])/2-cc).normalized();L=(pts[j]-pts[i]).length;ua,ub=s0/4,(s0+L)/4;s0+=L
        q=lambda z0,z1,sc=4.0:[(ua,z0/sc),(ub,z0/sc),(ub,z1/sc),(ua,z1/sc)]
        face([lo[i],lo[j],mid[j],mid[i]],wallmi,q(0,h-2.2),w)
        if glassband:face([mid[i],mid[j],mi2[j],mi2[i]],MG,[(s0/BAYR-L/BAYR,1-9.5/GH),(s0/BAYR,1-9.5/GH),(s0/BAYR,1-8.0/GH),(s0/BAYR-L/BAYR,1-8.0/GH)],w)
        else:face([mid[i],mid[j],mi2[j],mi2[i]],wallmi,q(h-2.2,h-0.7),w)
        face([mi2[i],mi2[j],hi[j],hi[i]],MW,q(h-0.7,h),w)
    top=bm.faces.new(hi);top.normal_update()
    if top.normal.z<0:top.normal_flip()
    res=bmesh.ops.triangulate(bm,faces=[top])
    for f in res['faces']:
        f.material_index=roofmi
        if louvre_from is not None and f.calc_center_median().y>louvre_from:f.material_index=MLV
        for l in f.loops:l[uv].uv=((l.vert.co.x-cc.x)/TI['proof_span_m']+0.5,(l.vert.co.y-cc.y)/TI['proof_span_m']+0.5)
# (the two orange-roof riverside pavilions are modelled from survey/pavilions.json, after the west volume above)
S=J['stair'];T1,T2,B1,B2=[Vector((S[k][0],S[k][1],0)) for k in ('T1','T2','B1','B2')]
# True frame (camL on o2, checked on Esri z19): the head is on the deck at 6.4 m to the south, the foot on the plaza
# to the north. T1-B1 is the lift side (east), T2-B2 the curved-building side (west).
def SP(a,t):return T1.lerp(T2,a).lerp(B1.lerp(B2,a),t)
AX=(T2-T1).normalized();DX=(B1-T1).normalized();WD=(T2-T1).length;PWU,PWV=TI['podwall_m']
ws=1.0/WD;ZT=6.4
# o2: 2D FFT of three 32 px patches on the flight gives a slat period of 2.38-2.51 photo px (44 steps rendered 3.0-3.2 px)
# -> 58 steps (0.110 m rise), which renders the photo's period.
# Two light cross walkways, partial as o2: t 0.31-0.36 for a 0.15-0.43 and 0.62-0.88; t 0.70-0.75 for a 0.15-0.80.
ns=58
WALKS=[(0.27,0.33,[(0.10,1.0)]),(0.585,0.645,[(0.0,1.0)])]   # o2 luminance profiles up the flight: upper u 0.10-1, lower full width (dark spot mid = people)
def walk_spans(t):
    for t0,t1,sp in WALKS:
        if t0<=t<t1:return sp
    return []
for s_ in range(ns):
    t0,t1=s_/ns,(s_+1)/ns;z=ZT*(1-t0);z2=ZT*(1-t1);sp=walk_spans((t0+t1)/2)
    cuts=sorted(set([ws,1-ws]+[v for ab in sp for v in ab]))
    for a0,a1 in zip(cuts,cuts[1:]):
        am=(a0+a1)/2;isw=any(lo<=am<hi for lo,hi in sp);ua,ub=a0*WD/2.4,a1*WD/2.4
        face([P(SP(a0,t0),z),P(SP(a1,t0),z),P(SP(a1,t1),z),P(SP(a0,t1),z)],MAI if isw else MBN,[(ua,1),(ub,1),(ub,0),(ua,0)],Vector((0,0,1)))
    ua,ub=ws*WD/2.4,(1-ws)*WD/2.4
    face([P(SP(ws,t1),z),P(SP(1-ws,t1),z),P(SP(1-ws,t1),z2),P(SP(ws,t1),z2)],MRS,[(ua,1),(ub,1),(ub,0),(ua,0)],DX)
def sidewall(edge_in,edge_out,nst,wout):
    # stepped sandstone wall between two lines; each step's top drops with the flight
    for j in range(nst):
        t0,t1=j/nst,(j+1)/nst;zt=ZT*(1-t0);q=[edge_in(t0),edge_out(t0),edge_out(t1),edge_in(t1)]
        face([P(v,zt) for v in q],MPW,[(v.x/PWU,v.y/PWU) for v in q],Vector((0,0,1)))
        L=(q[2]-q[3]).length;face([P(q[3],0),P(q[2],0),P(q[2],zt),P(q[3],zt)],MPW,[(0,0),(L/PWU,0),(L/PWU,zt/PWV),(0,zt/PWV)],DX)
        for pa,pb,w in ((q[0],q[3],-wout),(q[1],q[2],wout)):
            L=(pb-pa).length;s0=(pa-T1).dot(DX)/PWU
            face([P(pa,0),P(pb,0),P(pb,zt),P(pa,zt)],MPW,[(s0,0),(s0+L/PWU,0),(s0+L/PWU,zt/PWV),(s0,zt/PWV)],w)
# o2 + OSM 695799455: the curved-building-side wall widens from the flight's foot corner to the building's north tip
OT=Vector((-186.6,46.4,0));OB=Vector((B2.x,B2.y,0))
def OL(t):return OT.lerp(OB,t)
sidewall(lambda t:SP(ws,t),lambda t:SP(0,t),6,-AX)        # lift side: 6 big steps (o2)
sidewall(lambda t:SP(1-ws,t),OL,6,AX)                      # curved-building side: 6 steps (o2)
# lift: a tall clad box, roof corners read on o2 at 11.3 m (1097,867 / 1120,865 / 1129,878 / 1106,879); rises from the plaza
LZ=11.3;cs=[Vector((-162.02,50.35,0)),Vector((-162.77,47.08,0)),Vector((-166.92,48.04,0)),Vector((-166.17,51.31,0))]  # rectangle fitted to o2 roof corners NW(1097,867) F(1120,864) E(1131,877) N(1114,881), <=2 px
lc=sum(cs,Vector())/4;lx,ly=lc.x,lc.y
lo=[P(v,0.0) for v in cs];hi=[P(v,LZ) for v in cs]
for i in range(4):
    j=(i+1)%4;w=((cs[i]+cs[j])/2-lc);w.z=0;w.normalize();face([lo[i],lo[j],hi[j],hi[i]],MKL,[(i,0),(i+1,0),(i+1,LZ/4),(i,LZ/4)],w)
face(hi,MKL,[(v.co.x/4,v.co.y/4) for v in hi],Vector((0,0,1)))
# deck at 6.4 m from the podium edge out to the stair head, west to the curved building's east wall (OSM 695799455,
# x -181.3), south to y 17.5 (Esri: light paving between the podium and that building). Lamps along the head (o2).
D0,D1=CI(294.8),CI(281.0)   # the stair head's deck, by bearing (was segments 50-66 of the old ring)
dp=[POD[D0],cs[0],cs[2],T1,T2,Vector((-183.4,45.7,0)),Vector((-181.3,43.2,0)),Vector((-181.3,17.5,0))]+[POD[i] for i in range(D1,D0,-1)]
dp=[Vector((v.x,v.y,0)) for v in dp]
dk=bm.faces.new([P(v,ZT) for v in dp]);dk.normal_update()
if dk.normal.z<0:dk.normal_flip()
for f in bmesh.ops.triangulate(bm,faces=[dk])['faces']:
    f.material_index=MT
    for l in f.loops:l[uv].uv=(l.vert.co.x/TI['terrace_m'],l.vert.co.y/TI['terrace_m'])
for a_,b_ in ((POD[D0],cs[0]),(T2,dp[5]),(dp[5],dp[6]),(dp[6],dp[7]),(dp[7],POD[D1])):
    a_=Vector((a_.x,a_.y,0));b_=Vector((b_.x,b_.y,0));L=(b_-a_).length
    if L<1e-3:continue
    w=(b_-a_).cross(Vector((0,0,-1)))
    face([P(a_,0),P(b_,0),P(b_,ZT),P(a_,ZT)],MPW,[(0,0),(L/PWU,0),(L/PWU,ZT/PWV),(0,ZT/PWV)],w)
DECK_I=set(range(D0,D1))
HEADL=[Vector((-167.94,43.51,0)),Vector((-174.21,44.42,0)),Vector((-180.82,46.09,0))]   # o2 lamp bases at 6.4 m
HEADL=[v-DX*0.5 for v in HEADL]
MGR=mat('grille',0.6)
import math as _m
def _ang(v):return _m.atan2(v.y,v.x)
MPL=mat('plouvre',0.5);MPG=mat('pglass',0.15,0.1)
for op in J.get('openings',[]):
    a,b,h,k=op[:4];z0=op[4] if len(op)>4 else 0.02
    a=Vector((a[0],a[1],0));b=Vector((b[0],b[1],0));t0,t1=sorted([_ang(a),_ang(b)])
    mi={'grille':MGR,'dark':MX,'clad':MK,'plouvre':MPL,'pglass':MPG}[k]
    # walk the podium outline between the two angles (wall follows the curve)
    pts=[a if _ang(a)==t0 else b]+[p for p in POD if t0<_ang(p)<t1]+[b if _ang(a)==t0 else a]
    pts.sort(key=_ang);s0=0.0
    for p,q in zip(pts,pts[1:]):
        wp=Vector((p.x,p.y,0)).normalized()*0.25;wq=Vector((q.x,q.y,0)).normalized()*0.25
        pp=Vector((p.x,p.y,0))+wp;qq=Vector((q.x,q.y,0))+wq;L=(qq-pp).length
        if L<1e-3:continue
        face([P(pp,z0),P(qq,z0),P(qq,h),P(pp,h)],mi,[(s0/4,z0/4),((s0+L)/4,z0/4),((s0+L)/4,h/4),(s0/4,h/4)],wp+wq);s0+=L
# --- o2 rails and lamps: balustrade on the podium edge, lamp posts on the terrace, dark railing at the stair foot
MRL=mat('rail',0.45,0.6);MLM=mat('lamp',0.45,0.6)   # MLM: MLP is optus_lamp's
mm=bpy.data.materials.new('mesh');mm.use_nodes=True;nt=mm.node_tree;bs=nt.nodes['Principled BSDF'];tx_=nt.nodes.new('ShaderNodeTexImage')
tx_.image=bpy.data.images.load(os.path.join(TX,'mesh.png'));nt.links.new(tx_.outputs['Color'],bs.inputs['Base Color']);nt.links.new(tx_.outputs['Alpha'],bs.inputs['Alpha'])
bs.inputs['Metallic'].default_value=0.5;bs.inputs['Roughness'].default_value=0.5;mm.use_backface_culling=False
try:mm.surface_render_method='BLENDED'
except Exception:pass
me.materials.append(mm);MMS=len(me.materials)-1
def sweep(pts,z0,z1,w,mi,um=1.0,vm=1.0,sa=None):
    # rectangular rail swept along a polyline: shared verts at every bend, so the pieces meet with no gap
    n=len(pts);rs=[]
    for k in range(n):
        a=pts[max(k-1,0)];b=pts[min(k+1,n-1)];t=(b-a);t.z=0;t.normalize();nn=Vector((-t.y,t.x,0))*(w/2)
        rs.append([P(pts[k]+nn,z0),P(pts[k]-nn,z0),P(pts[k]-nn,z1),P(pts[k]+nn,z1)])
    if sa is None:
        sa=[0.0]
        for a,b in zip(pts,pts[1:]):sa.append(sa[-1]+(b-a).length)
    for k in range(n-1):
        for q in range(4):
            r2=(q+1)%4;c0=(rs[k][q].co+rs[k][r2].co)/2;cm=(rs[k][0].co+rs[k][2].co)/2
            za,zb=rs[k][q].co.z,rs[k][r2].co.z
            if abs(za-zb)<1e-6:za,zb=za,za+w   # top/bottom faces: v runs across the width, not smeared
            face([rs[k][q],rs[k][r2],rs[k+1][r2],rs[k+1][q]],mi,[(sa[k]/um,za/vm),(sa[k]/um,zb/vm),(sa[k+1]/um,zb/vm),(sa[k+1]/um,za/vm)],c0-cm)
    for k,sg in ((0,-1),(n-1,1)):
        t=(pts[min(k+1,n-1)]-pts[max(k-1,0)]);t.z=0;face(rs[k],mi,[(0,0),(1,0),(1,1),(0,1)],t.normalized()*sg)
def boxp(c,hw,z0,z1,mi):
    cs=[c+Vector((sx*hw,sy*hw,0)) for sx,sy in((-1,-1),(1,-1),(1,1),(-1,1))];lo=[P(v,z0) for v in cs];hi=[P(v,z1) for v in cs]
    for q in range(4):
        r2=(q+1)%4;face([lo[q],lo[r2],hi[r2],hi[q]],mi,[(0,0),(1,0),(1,1),(0,1)],(cs[q]+cs[r2])/2-c)
    face(hi,mi,[(0,0),(1,0),(1,1),(0,1)],Vector((0,0,1)))
inw=lambda i:-Vector((POD[i].x,POD[i].y,0)).normalized()
# stair head: the balustrade and lamps stop where the stair leaves the terrace (T1..T2) and round the lift
def near_stair(v):
    d=(v-T1);ax=(T2-T1);s=d.dot(ax.normalized());return -1.0<=s<=ax.length+1.0 and abs(d.cross(ax.normalized()).z)<4.0
runs=[];cur=[]
for i in ARC(PODA,PODB):
    if i in DECK_I:
        if cur:runs.append(cur);cur=[]
        continue
    cur.append(i)
if cur:runs.append(cur)
BZ0,BZ1=6.4,7.5                                            # o2: low see-through mesh balustrade, ~1.1 m, steel top rail
# o2: the west/north edge has the mesh balustrade; past the east pavilion (seg 72 on) it is a solid sandstone parapet
PAR=set(ARC(275.7,PODB))   # bearings 276 round to the podium's south-east end: solid parapet
mruns=[];pruns=[]
for run in runs:
    a_=[i for i in run if i not in PAR];b_=[i for i in run if i in PAR]
    if a_:mruns.append(a_+([b_[0]] if b_ else []))
    if b_:pruns.append(b_)
for run in pruns:
    AR=arcs(POD)   # parapet face shares the podium wall's u, so its block joints run straight up from the wall's
    for a_,b_ in zip(run,run[1:]):sweep([POD[a_]+inw(a_)*0.15,POD[b_]+inw(b_)*0.15],ZD[a_],ZD[a_]+1.1,0.3,MPW,TI['podwall_m'][0],TI['podwall_m'][1],sa=[AR[a_],AR[a_]+(POD[b_]-POD[a_]).length])
for run in mruns:
    pts=[POD[i]+inw(i)*0.12 for i in run];sP=[0.0]
    for a_,b_ in zip(pts,pts[1:]):sP.append(sP[-1]+(b_-a_).length)
    zr=[ZD[i] for i in run];lo=[P(p,z+0.08) for p,z in zip(pts,zr)];hi=[P(p,z+1.05) for p,z in zip(pts,zr)]
    for k in range(len(pts)-1):
        face([lo[k],lo[k+1],hi[k+1],hi[k]],MMS,[(sP[k],0),(sP[k+1],0),(sP[k+1],1.0),(sP[k],1.0)],-inw(run[k]))
    for k in range(len(pts)-1):
        q0=Vector((pts[k].x,pts[k].y,0));q1=Vector((pts[k+1].x,pts[k+1].y,0))
        sweep([q0,q1],zr[k]+1.05,zr[k]+1.1,0.07,MLM);sweep([q0,q1],zr[k],zr[k]+0.08,0.07,MLM)   # top and foot rails
    nxt=0.0
    for k,p in enumerate(pts):                                             # posts every ~1.8 m and at both ends
        if sP[k]>=nxt or k==len(pts)-1:boxp(p,0.035,zr[k],zr[k]+1.1,MLM);nxt=sP[k]+1.8
# lamp posts: o2 measures 3.5-3.75 m poles every ~7.2 m, standing just inside the balustrade (first one at seg 29)
LH=3.7;LS=7.2;s0=0.0;sp=[0.0]
order=ARC(PODA,PODB);NOLAMP=set(ARC(282.7,210.6))
for a_,b_ in zip(order,order[1:]):sp.append(sp[-1]+(POD[b_]-POD[a_]).length)
ph=sp[order.index(CI(313.0))]%LS;t=ph
while t<sp[-1]-1.0:
    k=max(q for q in range(len(sp)) if sp[q]<=t);i=order[k];j=order[min(k+1,len(order)-1)]
    f=(t-sp[k])/max(sp[min(k+1,len(sp)-1)]-sp[k],1e-6);e=POD[i].lerp(POD[j],f);c_=e+inw(i)*0.6
    if i not in DECK_I and j not in DECK_I and (c_-Vector((lx,ly,0))).length>4.0 and i not in NOLAMP:   # o2: no lamps by the west pavilion
        cyl(c_.x,c_.y,ZD[i],ZD[i]+LH,0.07,MLM,8)
        boxp(c_,0.16,ZD[i]+LH,ZD[i]+LH+0.14,MLM)                                # lamp head
    t+=LS
for c_ in HEADL:                                                           # o2: lamps along the stair head
    cyl(c_.x,c_.y,ZT,ZT+LH,0.07,MLM,8);boxp(c_,0.16,ZT+LH,ZT+LH+0.14,MLM)
# o2: handrail down the curved-building edge of the flight, posts every ~2 m
hr=[SP(1-ws*0.5,k/10) for k in range(11)]
for k in range(10):
    a_,b_=hr[k],hr[k+1];za=ZT*(1-k/10)+1.0;zb=ZT*(1-(k+1)/10)+1.0
    tube(Vector((a_.x,a_.y,za)),Vector((b_.x,b_.y,zb)),0.03,MLM)
for k in range(11):
    zt=ZT*(1-k/10);boxp(hr[k],0.03,zt,zt+1.0,MLM)
# dark steel railing on the plaza at the stair foot: posts every ~2.2 m, 1.9 m tall, top/mid/bottom rails (o2 back-projected)
R0=OB;R1=Vector((-178.2,78.9,0));RL=(R1-R0).length;nr=max(1,round(RL/2.2))   # o2 back-projected on the plaza
rp=[R0.lerp(R1,k/nr) for k in range(nr+1)]
for zz in (0.12,0.95,1.86):sweep(rp,zz,zz+0.05,0.05,MRL)
for p in rp:boxp(p,0.035,0.0,1.91,MRL)
bm.to_mesh(me);bm.free()
# The fins' 7 cm ledges face the sky and their blades lean 13 degrees down; at range a fin is a few pixels, and the
# rows of bright ledges and darker blades shimmered into moire rings (2x supersampling removes them; the texture alone
# does not cause them). Ledges first (175b3d4c), then the blades too (rings left in the north view's low sun): both keep
# their shape (silhouette, shadow) but are lit with the facade's own outward, level normal.
# The steel under the fabric (membrane_lit_truss) takes the fabric's light only on faces turned down (the stand shader's
# step on the normal's height): a level side face flipped on rounding and drew a near-black line along every chord and
# rail (render v4, 44, 57, 58 where photo 2a's beams are pale), so its normals lean 0.35 down. Every other face keeps
# its own corner normals (the fabric's smooth shading kept).
_la=me.attributes.get('ledge')
_cn=me.corner_normals
_ln=[]
for _p in me.polygons:
    if _la is not None and _la.data[_p.index].value:_ln+=[tuple(OUT(_la.data[_p.index].value-1))]*_p.loop_total
    elif _p.material_index in (MTU,MLA,MBX,MSL,MPN):
        _n=(_p.normal+Vector((0,0,-0.35))).normalized();_ln+=[tuple(_n)]*_p.loop_total
    else:_ln+=[tuple(_cn[k].vector) for k in range(_p.loop_start,_p.loop_start+_p.loop_total)]
me.normals_split_custom_set(_ln)
if _la is not None:me.attributes.remove(me.attributes['ledge'])
# ---------- real seats: pan + back per seat (0.44 m wide, 0.5 m pitch, 6 cm gap), on every row of both tiers.
# Aisles and the vomitory stay where the stand texture paints them (bay metres 0 and 7.4, upper tier offset 3.7).
# Colours: paint_tex's tier colours, each seat pushed toward grey-blue or tan, half each (Commons 032, 005).
import numpy as np,random as _rnd
_R=_rnd.Random(7)
_TC={'lo':(216,208,203),'mid':(246,221,191),'up':(178,182,188)};_AX=np.array((0.70,0.76,0.82))-np.array((0.86,0.79,0.66));_AX/=np.linalg.norm(_AX)
def _bx(x0,x1,y0,y1,z0,z1):
    return [(x0,y0,z0),(x1,y0,z0),(x1,y1,z0),(x0,y1,z0),(x0,y0,z1),(x1,y0,z1),(x1,y1,z1),(x0,y1,z1)]
_BF=[[0,3,2,1],[4,5,6,7],[0,1,5,4],[1,2,6,5],[2,3,7,6],[3,0,4,7]]
# pan, back, and two side standards from tread to pan (stadium seats stand on side frames, not a centre stalk)
_T=np.array(_bx(-0.22,0.22,-0.22,0.20,0.40,0.46)+_bx(-0.22,0.22,-0.30,-0.24,0.46,0.86)+_bx(-0.25,-0.21,-0.22,0.04,0.0,0.40)+_bx(0.21,0.25,-0.22,0.04,0.0,0.40))
_TF=[[f+o for f in ff] for o in (0,8,16,24) for ff in _BF]
SEAT=[];SMAT=[];_depth=[];AST=[];VOM=[];LOGE=[]
# photo 2a: an aisle every ~120 px at the far end (the game's 7.4 m drew one every ~60 px), so one per 14.8 m bay;
# a vomitory portal per bay midway between aisles, on the middle tier's rows 15-40% up (white-framed, lower-middle)
APITCH=14.8;VOMT=(0.15,0.40)
# photo 2a, south-east middle tier (x 2460-2810): a block of white-framed boxes, bearing -74.5 to -62.5 (blk.py).
# Off: render t1d drew its 0.9 m rails, one per 0.5 m row, as one solid white wall. S3 r2 (Sonnet's fault 3; Baggins:
# in r2, it spoils more of the frame than the north wall): on again as 2a shows it, rows of boxes two seat rows deep,
# each a low white front (0.45 m) every second row, white dividers every 3 m, two white end walls up the rake.
LOGE_ON=True
# S3 r2b (Baggins 4): 2a's block runs 3 degrees further at its right end (photo x 2810 -> the -77.8 bearing)
def inloge(i):return LOGE_ON and INS[i] and -77.8<WA[i]<-62.5
# S3 r2, the upper tier (photo 2a, aisles masked, s3/r2/clus.py: three tones, pale sand 40%, mid 35%, dark 25%, in
# clusters, not single seats): its seats in two plastics, pale and dark. r2b (Baggins 7: r2's diamond lattice read as
# wallpaper, a grid you can see): the dark ones where a smooth random field (two scales: ~3 seats by ~2 rows, and
# single seats) is lowest, the darkest 42% of seats (2a's measured dark + mid share), so the clusters fall without
# a pattern and differ in every block and row.
_UN=np.random.default_rng(11).random((64,4096))
def _vn(u,v):
    i=int(math.floor(u));j=int(math.floor(v));fu=u-i;fv=v-j;fu=fu*fu*(3-2*fu);fv=fv*fv*(3-2*fv)
    g=lambda a,b:_UN[b%64,a%4096]
    return (g(i,j)*(1-fu)+g(i+1,j)*fu)*(1-fv)+(g(i,j+1)*(1-fu)+g(i+1,j+1)*fu)*fv
# The director's call (13 Dec 2026): "Copy the photos". The shipped upper-tier seats are the real stadium's motif,
# dealt seat by seat by seat_classes.py from three real bays (a held-out photo of the empty far upper tier): clustered
# triangles and zig-zags, pale in the top rows and 40-80% dark near the front, about 47% dark overall. It replaces
# every earlier random form here (the blotchy field, then singles and pairs by a coin per seat): don't put one back.
# The coin below only seeds the build's own first deal; seat_classes.py re-deals the shipped files.
_UR=np.random.default_rng(12)
def _upnoise(bm_,r):return float(_UR.random())
UPDARK=0.05
def _seats(Ra,za,Rb,zb,rowsn,tier_of,aoff,vom,sel=lambda i:True,aw=0.6,skip=None,loge=False):
    """aw: an aisle's half width (bay metres); skip(i,row): no seat there (row 1 = the front row)"""
    zl=za if isinstance(za,list) else [za]*N
    for r in range(1,rowsn+1):
        t0=(r-1)/rowsn;t1=r/rowsn;pzv=[zl[i]+(zb-zl[i])*t0 for i in range(N)];rise=[(zb-zl[i])/rowsn for i in range(N)]
        Rf=[Ra[i].lerp(Rb[i],t0) for i in range(N)];Rk=[Ra[i].lerp(Rb[i],t1) for i in range(N)]
        R=[Rf[i]+(Rk[i]-Rf[i])*(1-0.38/max((Rk[i]-Rf[i]).length,0.5)) for i in range(N)];_depth.append((Rk[0]-Rf[0]).length)   # seat back 8 cm off the riser behind
        cs=np.array(arcs(R));sc_=cs[N]/SL[N];tn=tier_of(r-1);bayv=np.array(SU)*14.8
        def at(s):
            i=int(min(N-1,max(0,np.searchsorted(cs,s,side='right')-1)));return i,(s-cs[i])/max(cs[i+1]-cs[i],1e-9)
        # gaps along this row (an aisle every 14.8 bay metres, the vomitory portals), then each block between two gaps
        # is packed edge to edge, centred, so every block ends on the same radial line in every row
        gaps=[]
        for c in np.arange(aoff-APITCH,bayv[-1]+APITCH+0.1,APITCH):gaps.append((np.interp(c-aw,bayv,cs),np.interp(c+aw,bayv,cs)))
        if r>1:   # aisle stairs: a half step on each row's tread (the rows rise ~0.5 m, so a real aisle has two steps per row)
            for c in np.arange(aoff,bayv[-1]-0.1,APITCH):
                i,f=at(float(np.interp(c,bayv,cs)));j=(i+1)%N
                if sel(i) and not (skip and skip(i,r)):AST.append((Rf[i].lerp(Rf[j],f),Rk[i].lerp(Rk[j],f),pzv[i]+f*(pzv[j]-pzv[i]),rise[i],0.5*float(np.interp(c+aw,bayv,cs)-np.interp(c-aw,bayv,cs))-0.02))   # the gap's own local width
        if vom and VOMT[0]<=t0+0.01 and t0<VOMT[1]:
            for b0 in np.arange(0,bayv[-1],14.8):
                ga,gb=np.interp(b0+6.6,bayv,cs),np.interp(b0+8.2,bayv,cs);gaps.append((ga,gb))
                ia,fa=at(float(ga));ib,fb=at(float(gb))
                if sel(ia) and sel(ib) and not inloge(ia):
                    ja,jb=(ia+1)%N,(ib+1)%N
                    VOM.append((Rf[ia].lerp(Rf[ja],fa),Rf[ib].lerp(Rf[jb],fb),Rk[ia].lerp(Rk[ja],fa),Rk[ib].lerp(Rk[jb],fb),pzv[ia],rise[ia],t0<VOMT[0]+0.01+1.0/rowsn))
        if loge:   # the south-east block (seats leave room at the dividers and the end walls)
            li=[i for i in range(N) if sel(i) and inloge(i)]
            if li:
                dv=list(np.arange(cs[li[0]]+3.0,cs[li[-1]+1]-1.0,3.0))
                for s in dv:
                    gaps.append((s-0.12,s+0.12));i,f=at(float(s));j=(i+1)%N
                    LOGE.append(('div',Rf[i].lerp(Rf[j],f),Rk[i].lerp(Rk[j],f),pzv[i]))
                if r%2==1:   # r2b: each box's front its own piece, broken at every divider (2a's white box grid)
                    _pt=lambda s:(lambda i,f:(Rf[i].lerp(Rf[(i+1)%N],f),pzv[i]+f*(pzv[(i+1)%N]-pzv[i])))(*at(float(s)))
                    for a,b in zip([float(cs[li[0]])]+dv,dv+[float(cs[li[-1]+1])]):
                        (A,za_),(B,zb_)=_pt(a+0.15),_pt(b-0.15);LOGE.append(('rail',A,B,min(za_,zb_)))
                for s in (float(cs[li[0]]),float(cs[li[-1]+1])):
                    gaps.append((s-0.25,s+0.25));i,f=at(s);j=(i+1)%N
                    LOGE.append(('end',Rf[i].lerp(Rf[j],f),Rk[i].lerp(Rk[j],f),pzv[i]))
        gaps=sorted((max(0.0,a),min(cs[N],b)) for a,b in gaps if b>0 and a<cs[N])
        edges=[0.0]+[x for g in gaps for x in g]+[cs[N]]
        for a,b in zip(edges[0::2],edges[1::2]):
            L=b-a-0.04;n=int((L+0.06)//0.5)
            for k in range(n):
                s=(a+b)/2+(k-(n-1)/2)*0.5;i,f=at(s)
                if not sel(i) or (skip and skip(i,r)):continue
                j=(i+1)%N;p=R[i].lerp(R[j],f);fw=-(p-oc);fw.z=0;fw.normalize()
                SEAT.append((p.x,p.y,pzv[i]+f*(pzv[j]-pzv[i]),fw.x,fw.y))
                if tn=='up':SMAT.append(('up',_upnoise(float(np.interp(s,cs,bayv)),r)))
                elif tn=='lo':SMAT.append('seat_lo_grey')   # one grey-blue class (seat_classes.py)
                else:SMAT.append('seat_%s_%s'%(tn,'blue' if _R.random()<0.5 else 'tan'))
_seats(LA,ZL0,LB,ZL1,15,lambda r:'lo',0.0,False,skip=_instr)
_seats(LB,ZL1,LBX,ZLX,NXR,lambda r:'lo',0.0,False,nN)   # round 2 (D): the north's 7 more lower rows
# r2b (Baggins 2): the middle tier's aisles as narrow as the upper's (2a: narrow grey stairs that hardly read)
_seats(LC,ZM0,LD,ZM1,MROWS,lambda r:'mid',0.0,True,nE,aw=0.45)
_seats(LC,ZM0,LDs,ZBX,SROWS,lambda r:'mid',0.0,False,nS,aw=0.45,loge=True)   # no portals in the south middle tier (photo 2a)
_seats(LDs,ZMS,SBb,ZMS+0.3,1,lambda r:'mid',0.0,False,nS)
_seats(LDs,ZSA,SAg,ZSA+0.9,2,lambda r:'mid',0.0,False,nS)
# Round 3: the club and suite balcony seats are grey (photo 2a), the lower tier's one grey-blue class; r2 gave them the
# middle tier's blue/tan coin
for k_,(sb_,st_,ss_,dp_,rw_,gt_) in enumerate(SUITES):FR=LBX if k_==0 else LE;_seats(FR,st_,BK(FR,dp_),ss_,rw_,lambda r:'lo',0.0,False,nNc if k_==0 else nNs)
_seats(LE,ZU0V,LF,ZU1,UROWS,lambda r:'up',3.7,False,aw=0.45,skip=_upskip)   # r2: 2a's upper aisles are narrow
_seats(LD,ZM1,LD2,ZM2,2,lambda r:'mid',0.0,False,_bb2,aw=0.45)   # the end block's rows under the slab (last, so every other seat's deal is unchanged)
_seats(LD2,ZM2,LDX,ZMX,1,lambda r:'mid',0.0,False,_r32,aw=0.45)
print('seats',len(SEAT),'tread depth min/max %.2f %.2f'%(min(_depth),max(_depth)))
# drop any seat whose spot is taken by other structure (roof columns, walls): ray down from 1.2 m over the pan's
# back, middle and front must land on the seat's own tread. 8 cm slack: where the upper tier's front changes height
# (the north's 20.0 m to the ends' 20.7 m over 8 degrees) its treads slope along the row, and a 2 cm test once bared
# a wedge of ~500 seats at such a change (render t1d); a column or wall still sits metres off the tread.
from mathutils.bvhtree import BVHTree
_bv=BVHTree.FromObject(ob,bpy.context.evaluated_depsgraph_get());_keep=[]
for x,y,z,fx,fy in SEAT:
    ok=True
    for d in (-0.28,0.0,0.18):
        for sx in (-0.2,0.2):
            q=Vector((x+fx*d+fy*sx,y+fy*d-fx*sx,z+1.2));h=_bv.ray_cast(q,Vector((0,0,-1)),2.0)
            if h[0] is None or abs(h[0].z-z)>0.08:ok=False
    _keep.append(ok)
print('seats dropped (spot taken)',_keep.count(False),'by tier lo/mid/up',[sum(1 for (x,y,z,a_,b_),k in zip(SEAT,_keep) if not k and lo_<=z<hi_) for lo_,hi_ in ((0,ZL1+0.1),(ZM0-0.1,ZM1+0.1),(ZU0-0.1,99))])
_drop=[s for s,k in zip(SEAT,_keep) if not k]
SEAT=[s for s,k in zip(SEAT,_keep) if k];SMAT=[s for s,k in zip(SMAT,_keep) if k]
_uv=[m[1] for m in SMAT if isinstance(m,tuple)];_uq=float(np.quantile(_uv,UPDARK)) if _uv else 0.0
SMAT=['seat_up_'+('dark' if m[1]<_uq else 'pale') if isinstance(m,tuple) else m for m in SMAT]
SE=np.array(SEAT,float)
# the seats themselves ship as instanced .bin files, not in the GLB: seat_export.py writes them from this file
# (with each station's line and whether the suite build changed its seats, so seat_export.py can keep the shipped
# lower/middle seats outside the suite zones)
np.savez(os.path.splitext(os.path.abspath(dst))[0]+'_seats.npz',seat=SE,cls=np.array(SMAT),drop=np.array(_drop,float).reshape(-1,5),
         ld=np.array([(v.x,v.y) for v in LD]),en=np.array([(e[0],e[1]) for e in EN]),zone=np.array(INN))
# six plastics: the lower and middle tiers' colour pushed grey-blue or tan, the upper tier's pale and dark (the game
# sets each one's colour by name, GroundModels.gd; these are only the .blend's preview)
_TL=[];_TLc=[]
_TL.append('seat_lo_grey');_TLc.append(np.array(_TC['lo'])/255+0.075*0.85*_AX)
for tn in ('mid',):
    b=np.array(_TC[tn])/255
    for sgn in (1,-1):_TL.append('seat_%s_%s'%(tn,'blue' if sgn>0 else 'tan'));_TLc.append(b+sgn*0.075*0.85*_AX)
_TL+=['seat_up_pale','seat_up_dark'];_TLc+=[np.array((151,132,115))/255,np.array((89,78,68))/255]
_TLc=np.clip(np.array(_TLc),0,1)
mi=np.array([_TL.index(k) for k in SMAT])
print('seats by plastic',{k:int((mi==n).sum()) for n,k in enumerate(_TL)})
fwd=np.c_[SE[:,3:5],np.zeros(len(SE))];side=np.c_[fwd[:,1],-fwd[:,0],np.zeros(len(SE))]
V=(SE[:,None,:3]+_T[None,:,0,None]*side[:,None,:]+_T[None,:,1,None]*fwd[:,None,:]+_T[None,:,2,None]*np.array([0,0,1.0])).reshape(-1,3)
# block ends: a seat with no neighbour 0.5 m to one side gets that leg moved in 3 cm, flush with the pan
import mathutils as _mu
_kd=_mu.kdtree.KDTree(len(SE))
for i,p in enumerate(SE[:,:3]):_kd.insert(p,i)
_kd.balance();V=V.reshape(len(SE),len(_T),3)
for i in range(len(SE)):
    for sgn,box in ((-1,2),(1,3)):
        q=SE[i,:3]+sgn*0.5*side[i]
        if _kd.find(q)[2]>0.1:V[i,box*8:box*8+8]-=sgn*0.03*side[i]
V=V.reshape(-1,3)
nT=len(_T);F=(np.array(_TF)[None,:,:]+(np.arange(len(SE))*nT)[:,None,None]).reshape(-1,4)
sme=bpy.data.meshes.new('seats3d');sme.vertices.add(len(V));sme.vertices.foreach_set('co',V.ravel())
sme.loops.add(F.size);sme.loops.foreach_set('vertex_index',F.ravel());sme.polygons.add(len(F))
sme.polygons.foreach_set('loop_start',np.arange(0,F.size,4));sme.polygons.foreach_set('material_index',np.where(np.tile(np.arange(len(_TF))>=len(_TF)//2,len(SE)),len(_TL),np.repeat(mi,len(_TF))))
sme.update();sme.validate()
for nm_,c in zip(_TL,_TLc):
    sm=bpy.data.materials.new(nm_);sm.use_nodes=True;sb=sm.node_tree.nodes['Principled BSDF']
    sb.inputs['Base Color'].default_value=(*[float(x)**2.2 for x in c],1);sb.inputs['Roughness'].default_value=0.55;sme.materials.append(sm)
sm=bpy.data.materials.new('seat_legs_steel');sm.use_nodes=True;sb=sm.node_tree.nodes['Principled BSDF'];sb.inputs['Base Color'].default_value=(0.24,0.25,0.26,1);sb.inputs['Metallic'].default_value=0.6;sb.inputs['Roughness'].default_value=0.45;sme.materials.append(sm)
sob=bpy.data.objects.new('seats3d',sme);bpy.context.scene.collection.objects.link(sob)
# aisle half steps: box from mid-tread to the riser, half a riser high, 1.2 m wide (bay scale), concrete
AV=[];AF=[];AM=[]
# r2b3: in the middle tier a thin plate of the step's grey over the tread's front half too (render r2b3: the steps
# matched 2a's 220/205/200, but the bare stand-texture tread between them clipped to 255/244/222 in the sun)
for fr,bk,z0,h,w in AST:
    fw=bk-fr;fw.z=0;d=fw.length;fw.normalize();sd=Vector((fw.y,-fw.x,0))
    mi_=1 if z0>ZU0-0.5 else (2 if z0>ZM0-0.5 else 0)
    for y0,y1,hz in ((d*0.5,d,h*0.5),)+(((0.0,d*0.5,0.02),) if mi_==2 else ()):
        o=len(AV);AV+=[tuple(v) for v in _bx(-w,w,y0,y1,0,hz)]
        for k in range(o,o+8):
            x,y,z=AV[k];q=fr+sd*x+fw*y;AV[k]=(q.x,q.y,z0+z)
        AF+=[[f+o for f in ff] for ff in _BF];AM+=[mi_]*len(_BF)
ame=bpy.data.meshes.new('aisle_steps');ame.from_pydata(AV,[],AF);ame.update()
# S3: the upper tier's aisles in a tone near its seats (2a: they barely show there; ours were pale stripes). r2: 2a's
# upper stairs measure 101/99/97 (aisles' low-chroma pixels); r1's steps rendered ~2x their paint (linear), so ~76.
# r2b: the middle tier's in their own grey (2a behind the goals, low-chroma aisle pixels 236/225/217 against its seats'
# 230/204/183, where r2's 204/192/176 clipped to white): a mid grey, measured against the render after.
# Round 4 (wedges): the lower tier's steps by ratio to their seats (photo 2a, day: aisle line / seats beside 1.09 linear,
# ours 1.67; the photo's treads are the seats' grey with thin pale nosings): x0.45 linear, (204,192,176) -> (142,133,121).
# Refit after the light (fec7e660).
for nm,col in (('aisle_step',(142,133,121)),('aisle_step_up',(76,75,74)),('aisle_step_mid',(131,124,140))):   # r2b2: (160,153,150) rendered (249,237,213) vs 2a's (220,205,200), 8 px wide in both; r2b3 (140,130,138) rendered (234,214,197)
    am=bpy.data.materials.new(nm);am.use_nodes=True;ab=am.node_tree.nodes['Principled BSDF']
    ab.inputs['Base Color'].default_value=(*[(c/255)**2.2 for c in col],1);ab.inputs['Roughness'].default_value=0.85;ame.materials.append(am)
for k,p in enumerate(ame.polygons):p.material_index=AM[k]
bpy.context.scene.collection.objects.link(bpy.data.objects.new('aisle_steps',ame));print('aisle steps',len(AST))
# vomitory portals (white cheeks and front parapet, a shaded inside) and the south-east block's white frames
PV=[];PF=[];PM=[]
def _box(q,mi):   # q: 8 corners, bottom 4 then top 4
    o=len(PV);PV.extend([tuple(v) for v in q]);PF.extend([[f+o for f in ff] for ff in _BF]);PM.extend([mi]*6)
def _wallbox(a,b,z0,z1,th,away,mi=0):
    """thin box along a->b, th thick toward `away` (unit, horizontal)"""
    d=away*th;q=[a,b,b+d,a+d]
    _box([Vector((v.x,v.y,z0)) for v in q]+[Vector((v.x,v.y,z1)) for v in q],mi)
for FA,FB,KA,KB,z,h,first in VOM:
    sd=(FB-FA);sd.z=0;sd.normalize()
    _wallbox(FA,KA,z,z+h+1.0,0.15,-sd);_wallbox(FB,KB,z,z+h+1.0,0.15,sd)
    if first:
        fw=(KA-FA);fw.z=0;fw.normalize();_wallbox(FA-sd*0.15,FB+sd*0.15,z,z+1.0,0.12,fw)
    o=len(PV);PV.extend([(v.x,v.y,z+0.01) for v in (FA,FB,KB,KA)]);PF.append([o,o+1,o+2,o+3]);PM.append(1)
    bk=(FA-KA);bk.z=0;bk.normalize();bk*=0.02;o=len(PV);PV.extend([(v.x,v.y,zz) for v,zz in ((KA+bk,z),(KB+bk,z),(KB+bk,z+h),(KA+bk,z+h))]);PF.append([o,o+1,o+2,o+3]);PM.append(1)
for it in LOGE:
    if it[0]=='rail':   # a box front: low white wall at the front edge of every second row
        _,A,B,z=it;fw=-(A-oc);fw.z=0;fw.normalize();_wallbox(A,B,z,z+0.8,0.08,fw,2)   # r2b: 0.8 m (2a's boxes read as a white grid)
    elif it[0]=='div':  # a divider between two boxes, front to back of the row
        _,A,B,z=it;sd=(B-A).cross(Vector((0,0,1)));sd.z=0;sd.normalize();_wallbox(A-sd*0.03,B-sd*0.03,z,z+0.8,0.06,sd,2)
    else:               # the block's end wall, one piece per row (1.0 m tall over a ~0.5 m rise: reads as one stepped wall)
        _,A,B,z=it;sd=(B-A).cross(Vector((0,0,1)));sd.z=0;sd.normalize();_wallbox(A-sd*0.075,B-sd*0.075,z,z+1.0,0.15,sd,2)
pme=bpy.data.meshes.new('portals');pme.from_pydata(PV,[],PF);pme.update()
for k,m in enumerate(pme.polygons):m.material_index=PM[k]
# S3: photo 2a shows the end tier's portals as dark openings (101/94/94), not white blocks
for nm,col in (('portal_white',(120,113,110)),('portal_inside',(101,94,94)),('loge_white',(205,201,195))):
    pm=bpy.data.materials.new(nm);pm.use_nodes=True;pb=pm.node_tree.nodes['Principled BSDF']
    pb.inputs['Base Color'].default_value=(*[(c_/255)**2.2 for c_ in col],1);pb.inputs['Roughness'].default_value=0.8;pme.materials.append(pm)
bpy.context.scene.collection.objects.link(bpy.data.objects.new('portals',pme));print('portals',len(VOM),'block pieces',len(LOGE))
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(blend))
for o in bpy.data.objects:o.select_set(o.name!='seats3d')
bpy.ops.export_scene.gltf(filepath=os.path.abspath(dst),export_format='GLB',use_selection=True)
print('tris',sum(len(p.vertices)-2 for p in me.polygons))
