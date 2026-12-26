"""edit a glb in place: Ed(path); .mat(name) material dict; .factor(name,(r,g,b) sRGB); .tex(name) -> PIL image; .settex(name,img,q); .colours(name) list of (accessor index, array Nx4 0..1 linear); .setcol(acc,array); .save(path)"""
import json,struct,io,numpy as np
from PIL import Image
dec1=lambda v:v/255/12.92 if v/255<.04045 else ((v/255+.055)/1.055)**2.4
dec=lambda v:np.where(np.asarray(v,float)/255<.04045,np.asarray(v,float)/255/12.92,((np.asarray(v,float)/255+.055)/1.055)**2.4); enc=lambda v:255*np.where(np.asarray(v)<.0031308,12.92*np.asarray(v),1.055*np.maximum(np.asarray(v,float),1e-9)**(1/2.4)-.055)
class Ed:
    def __init__(s,f):
        b=open(f,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; s.j=json.loads(b[20:20+n]); B=b[28+n:]; s.v=[bytearray(B[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']]) for v in s.j['bufferViews']]; s.f=f
    def mat(s,n): return next(m for m in s.j['materials'] if m['name']==n)
    def names(s): return [m['name'] for m in s.j['materials']]
    def factor(s,n,c): p=s.mat(n).setdefault('pbrMetallicRoughness',{}); a=p.get('baseColorFactor',[1,1,1,1])[3]; p['baseColorFactor']=[round(float(x),5) for x in dec(np.array(c))]+[a]
    def gain(s,n,k): p=s.mat(n).setdefault('pbrMetallicRoughness',{}); o=p.get('baseColorFactor',[1,1,1,1]); p['baseColorFactor']=[round(min(1.,o[i]*k[i]),5) for i in range(3)]+[o[3]]
    def img(s,n):
        q=s.j['textures'][s.mat(n)['pbrMetallicRoughness']['baseColorTexture']['index']]; return s.j['images'][q.get('source',q.get('extensions',{}).get('EXT_texture_webp',{}).get('source'))]
    def tex(s,n): return Image.open(io.BytesIO(bytes(s.v[s.img(n)['bufferView']])))
    def settex(s,n,I,q=90):
        o=io.BytesIO(); m=s.img(n)['mimeType']; I.save(o,'WEBP',quality=q,method=4,exact=True) if m.endswith('webp') else I.save(o,'JPEG',quality=q) if m.endswith('jpeg') else I.save(o,'PNG'); s.v[s.img(n)['bufferView']]=bytearray(o.getvalue())
    def colours(s,n):
        k=s.names().index(n); r=[]
        for m in s.j['meshes']:
            for p in m['primitives']:
                if p.get('material')==k and 'COLOR_0' in p['attributes']: r.append((p['attributes']['COLOR_0'],p['attributes']['POSITION'],p.get('indices'),m.get('name')))
        return r
    def _dt(s,i): a=s.j['accessors'][i]; return a,np.dtype({5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}[a['componentType']]),{'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
    def acc(s,i):
        a,t,c=s._dt(i); o=a.get('byteOffset',0); st=s.j['bufferViews'][a['bufferView']].get('byteStride') or t.itemsize*c; b=np.frombuffer(bytes(s.v[a['bufferView']]),'u1'); x=np.lib.stride_tricks.as_strided(b[o:],(a['count'],t.itemsize*c),(st,1)).copy().view(t).reshape(-1,c)
        return x/np.iinfo(t).max if a.get('normalized') else x
    def setacc(s,i,x):
        a,t,c=s._dt(i); o=a.get('byteOffset',0); st=s.j['bufferViews'][a['bufferView']].get('byteStride') or t.itemsize*c; x=(np.clip(x,0,1)*np.iinfo(t).max).round().astype(t) if a.get('normalized') else x.astype(t); y=x.reshape(-1,c).copy().view('u1').reshape(-1,t.itemsize*c); b=np.frombuffer(s.v[a['bufferView']],'u1').copy()
        k=(o+np.arange(a['count'])[:,None]*st+np.arange(t.itemsize*c)[None]).ravel(); b[k]=y.ravel(); s.v[a['bufferView']]=bytearray(b.tobytes())
    def save(s,f=None):
        o=0; B=bytearray()
        for v,d in zip(s.j['bufferViews'],s.v): B+=b'\0'*(-len(B)%16); v['byteOffset']=len(B); v['byteLength']=len(d); v['buffer']=0; B+=d
        B+=b'\0'*(-len(B)%4); s.j['buffers']=[{'byteLength':len(B)}]; J=json.dumps(s.j,separators=(',',':')).encode(); J+=b' '*(-len(J)%4); open(f or s.f,'wb').write(b'glTF'+struct.pack('<II',2,28+len(J)+len(B))+struct.pack('<I',len(J))+b'JSON'+J+struct.pack('<I',len(B))+b'BIN\0'+B)
