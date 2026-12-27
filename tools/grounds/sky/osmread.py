import glob,json,math,sys,numpy as np
from pathlib import Path; sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'backdrop'))
import xml.etree.ElementTree as ET, osm_skyline as O
LAT,LON=-41.27301,174.7858677; p=math.radians(LAT); KY=111132.92-559.82*math.cos(2*p); KX=111412.84*math.cos(p)-93.5*math.cos(3*p)
N={};W={};Rl={}
for f in glob.glob('sky/osm/t_*.xml'):
    r=ET.parse(f).getroot()
    for n in r.iter('node'): N[n.get('id')]=((float(n.get('lon'))-LON)*KX,-(float(n.get('lat'))-LAT)*KY,{t.get('k'):t.get('v') for t in n.iter('tag')})
    for w in r.iter('way'): W[w.get('id')]=([d.get('ref') for d in w.iter('nd')],{t.get('k'):t.get('v') for t in w.iter('tag')})
    for q in r.iter('relation'): Rl[q.get('id')]=([(m.get('ref'),m.get('role')) for m in q.iter('member') if m.get('type')=='way'],{t.get('k'):t.get('v') for t in q.iter('tag')})
P=lambda ids:[N[i][:2] for i in ids if i in N]
