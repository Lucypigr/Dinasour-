"""Original skinned bird and pterosaur models. Each mesh has species-shaped silhouette,
articulated feather or membrane wings, and authored motion. No ripped assets.
Run blender -b -t 4 --python tools/generate_bird_animals.py.
"""
import sys,os,math,json,hashlib,struct
sys.path.insert(0,os.path.dirname(__file__))
from generate_species_models import Animal, ROOT, coord
from mathutils import Vector, Quaternion
from math import sin,cos,pi
# body length, width, body height, head height, bill length, wing half span, tail length, palette
CONFIG={
 'blue_yellow_macaw':(.48,.21,.73,1.02,.20,1.12,.85,['2588ba','f2c747','165d96','282a31','f5f3e3','439347','d19f37']),
 'scarlet_macaw':(.50,.22,.76,1.08,.21,1.18,.96,['c93d36','d84135','275b9b','312b31','f4e4cc','edd44c','9f302d']),
 'sulphur_cockatoo':(.43,.21,.64,.91,.14,.93,.42,['f3f0df','eae7d5','cfccbe','4c4b48','fffbea','f2d349','e9e4d4']),
 'african_grey':(.40,.22,.64,.91,.14,.81,.34,['878d91','b0b5b8','686c73','2c3034','e4e6e2','d4423b','73787e']),
 'toco_toucan':(.49,.25,.70,1.00,.60,1.00,.34,['28282b','f1eedf','22252a','302c32','f9e9d8','f2a028','e7472e']),
 'indian_peafowl':(.67,.26,.96,1.62,.16,1.32,1.62,['227a82','244f77','777943','36373c','e8e1cc','458643','264e9c']),
 'bald_eagle':(.70,.31,.85,1.25,.25,1.91,.52,['614838','6f5644','473b34','2e2926','f1eee2','e0ac37','a48a6f']),
 'snowy_owl':(.51,.28,.73,1.08,.11,1.21,.31,['e4e6e0','f4f3e7','b1b4ae','42474a','f9f8eb','e0bb47','707679']),
 'barn_owl':(.43,.23,.65,1.02,.12,1.09,.28,['ae8255','eee3d0','a38058','322e29','fff3e1','d1a965','715e4b']),
 'great_white_pelican':(.80,.36,.83,1.58,.73,2.08,.39,['e8e5db','e8c4ae','3a3940','bda26d','f6f1e8','e4b548','eab795']),
 'white_stork':(.61,.24,1.25,2.12,.53,1.64,.30,['eae8e1','f3f1ec','30333b','493b37','f7f4e8','c64538','c75542']),
 'north_island_kiwi':(.43,.25,.44,.63,.54,0,.08,['735c43','9b8060','655039','3b2c24','bc9c76','c6af80','8e7459']),
}
PTERO={
 'pteranodon':(.72,.20,.77,1.18,.83,2.45,.17,['527b88','7ea5a9','4b7782','38464a','cbd4c8','ab7e51','7298a4']),
 'quetzalcoatlus':(.73,.23,1.28,2.38,1.0,3.3,.15,['896b57','c0a284','806d5f','45382f','efe2cf','ab5639','a58b74']),
 'rhamphorhynchus':(.48,.18,.55,.72,.39,1.12,1.15,['796452','b29b79','866d59','483a30','dfd2b4','ab6e46','a09478']),
}
def face(a,pts,bones,mat):
    start=len(a.v);a.v.extend(coord(v) for v in pts);a.weights.extend({b:1.} if isinstance(b,str) else b for b in bones)
    a.f.append(tuple(range(start,start+len(pts))));a.mi.append(a.colors.index(mat))
def feather(a,base,tip,width,bone,mat):
    v=Vector(tip)-Vector(base);side=Vector((-v.y,v.x,0)).normalized()*width
    mid=Vector(base)+v*.48;ridge=mid+Vector((0,0,width*.26))
    pts=[base,mid+side,tip,mid-side,ridge]
    for i in range(4):face(a,[pts[i],pts[(i+1)%4],pts[4]],[bone]*3,mat)
    face(a,[pts[3],pts[2],pts[1],pts[0]],[bone]*4,mat)
class Bird(Animal):
 def pose_bird(self,b,clip,phase,t):
    n=b.name
    if n.startswith('wing'):
     sign=1 if 'L' in n else -1
     tip='tip' in n
     flying=clip in ['flap','glide','takeoff','land']
     fold=0 if flying else (1.08 if not tip else .78)
     if clip=='takeoff':fold=(1-t)*fold if not flying else (1-t)*.95
     if clip=='land':fold=t*.95
     flap=(.55*sin(phase) if clip=='flap' else .60*sin(phase)*(.5+t*.5) if clip=='takeoff' else .40*sin(phase)*(1-t) if clip=='land' else .06*sin(phase))
     if not flying:flap=-.18 if not tip else -.38
     if self.key in PTERO:flap*=.78
     if self.key in ['bald_eagle','great_white_pelican','white_stork']:flap*=.92
     if self.key in PTERO and clip in ['walk','run']:
      fold=1.1;flap=-.70+.18*cos(phase+(pi if sign<0 else 0))
     frame=b.bone.matrix_local.to_3x3().inverted()
     axis1=(frame@coord((1,0,0))).normalized();axis2=(frame@coord((0,0,1))).normalized()
     def rotation(axis,angle):
      ss=sin(angle*.5)
      return Quaternion((cos(angle*.5),axis.x*ss,axis.y*ss,axis.z*ss))
     b.rotation_euler=(rotation(axis2,sign*fold)@rotation(axis1,sign*flap*(.8 if tip else 1))).to_euler()
    if n.startswith('train'):
     sign=float(n[5:])-6
     b.rotation_euler.x=(-1.15 if clip=='court' else -.07)+.04*sin(phase)
     b.rotation_euler.z=sign*(.17 if clip=='court' else .012)
    if n.startswith('leg') and clip in ['flap','glide','takeoff','land']:
     b.rotation_euler.x=.58 if not n.endswith('shin') else -.83
    if n in ['neck','head'] and clip=='nest':b.rotation_euler.x=.25+.10*sin(phase)
    if n=='body' and clip=='perch':b.location.z=-.025
    if n=='head' and clip=='court':b.rotation_euler.z=.2*sin(phase)
def generate(key,cfg):
 l,w,z,h,bill,span,tail,palette=cfg
 a=Bird(key,dict(zip(['skin','belly','accent','dark','white','beak','pattern'],palette)))
 ptero=key in PTERO;kiwi=key=='north_island_kiwi';owl='owl' in key;parrot=key in list(CONFIG)[:4]
 a.extra_clips=['court','nest']+(['takeoff','flap','glide','land','perch'] if not kiwi else [])
 a.water_clips=key in ['great_white_pelican','white_stork']
 a.bone('body',(-l*.65,0,z),(l*.45,0,z+.04))
 a.loft([((-l,0,z-.09),w*.22,w*.34,'body'),((-l*.55,0,z),w*.86,w*1.08,'body'),((.04,0,z+.03),w,w*1.14,'body'),((l*.66,0,z+.06),w*.75,w*.77,'body')],'skin',14)
 a.pod((l*.12,0,z-w*.47),(l*.65,w*.86,w*.67),'body','belly',12)
 hx=l*.62 if key not in ['great_white_pelican','white_stork','quetzalcoatlus'] else l*.42
 nk=(l*.43,0,z+.06);mid=(hx+.03,0,(z+h)*.5);hd=(hx,0,h)
 a.bone('neck',nk,mid,'body');a.bone('neck2',mid,hd,'neck')
 a.bone('head',hd,(hx+w*.8,0,h),'neck2')
 a.bone('jaw',(hx+w*.28,0,h-w*.25),(hx+w+bill,0,h-w*.25),'head')
 a.loft([(nk,w*.68,w*.67,'neck'),(mid,w*(.37 if h-z>.5 else .62),w*.46,'neck'),(hd,w*.55,w*.49,'neck2')],'white' if key in ['bald_eagle','white_stork','great_white_pelican'] else 'skin',10)
 r=w*(1.03 if owl else .77 if ptero else .86)
 a.pod((hx,0,h),(r*1.04,r,r*.94),'head','white' if key in ['bald_eagle','barn_owl','snowy_owl','white_stork'] else 'skin',14)
 if owl:
  for s in [-1,1]:
   a.pod((hx+r*.55,s*r*.44,h-r*.04),(r*.56,r*.62,r*.77),'head','white',12)
 elif parrot:
  for s in [-1,1]:a.pod((hx+r*.40,s*r*.82,h),(r*.48,r*.21,r*.48),'head','white',10)
 for s in [-1,1]:
  a.pod((hx+r*(.80 if owl else .39),s*r*(.48 if owl else .86),h+r*.21),(r*.19,r*.16,r*.18),'head','beak' if owl or key=='bald_eagle' else 'dark',8)
  a.pod((hx+r*(.92 if owl else .48),s*r*(.52 if owl else .93),h+r*.21),(r*.105,r*.11,r*.11),'head','dark',7)
 a.loft([((hx+r*.62,0,h),r*.53,r*.47,'head'),((hx+r+bill*.48,0,h-(.055 if parrot else 0)),r*(.43 if not kiwi else .14),r*(.43 if key=='toco_toucan' else .21),'jaw'),((hx+r+bill,0,h-(r*.47 if parrot or key=='bald_eagle' else .06)),.012,.012,'jaw')],'beak' if not parrot or key=='scarlet_macaw' else 'dark',10)
 if key=='toco_toucan':
  a.pod((hx+r+bill*.83,0,h-.01),(bill*.10,r*.37,r*.33),'jaw','dark',8)
 if key=='great_white_pelican':
  a.loft([((hx+r*.43,0,h-.09),r*.58,.08,'jaw'),((hx+r+bill*.53,0,h-.13),r*.69,.20,'jaw'),((hx+r+bill,0,h-.06),.025,.025,'jaw')],'pattern',10)
 if key in ['sulphur_cockatoo','indian_peafowl']:
  for j in range(5):feather(a,(hx-.02,0,h+r*.75),(hx-.08-j*.035,(j-2)*.035,h+r+.23-j*.017),.026,'head','beak' if key=='sulphur_cockatoo' else 'skin')
 if ptero:
  if key!='rhamphorhynchus':
   tip=(hx-(.83 if key=='pteranodon' else .31),0,h+(.55 if key=='pteranodon' else .36))
   for s in [-1,1]:face(a,[(hx+r*.35,s*.035,h+r*.72),(hx-r*.46,s*.045,h+r*.65),tip],['head']*3,'beak')
  else:
   for s in [-1,1]:
    for j in range(6):face(a,[(hx+r*.65+j*.055,s*.065,h-.055),(hx+r*.68+j*.055,s*.065,h-.055),(hx+r*.68+j*.055,s*.065,h-.11)],['jaw']*3,'white')
 a.bone('tail',(-l*.67,0,z),(-l-tail*.40,0,z-.05),'body')
 a.bone('tail2',(-l-tail*.40,0,z-.05),(-l-tail,0,z-.15),'tail')
 if ptero:
  a.loft([((-l*.68,0,z),w*.45,w*.37,'tail'),((-l-tail*.4,0,z-.03),.035,.034,'tail'),((-l-tail,0,z-.13),.009,.009,'tail2')],'skin',8)
  if key=='rhamphorhynchus':face(a,[(-l-tail*.60,0,z-.09),(-l-tail*.88,0,z+.13),(-l-tail,0,z-.13),(-l-tail*.87,0,z-.33)],['tail2']*4,'pattern')
 elif not kiwi:
  if key=='indian_peafowl':
   for j in range(13):
    n='train'+str(j);base=(-l*.68,0,z);end=(-l-tail, (j-6)*.045,z-.18)
    a.bone(n,base,end,'body');feather(a,base,end,.065,n,'pattern')
    a.pod((end[0]+.12,end[1],end[2]+.008),(.11,.05,.018),n,'beak',8)
    a.pod((end[0]+.12,end[1],end[2]+.026),(.061,.032,.013),n,'accent',8)
  else:
   for j in range(7):feather(a,(-l*.66,(j-3)*w*.18,z),(-l-tail*(.82+.18*(1-abs(j-3)/3)),(j-3)*w*.24,z-.12),w*.25,'tail','pattern' if key=='african_grey' else 'accent')
 for sign in [-1,1]:
  s='L' if sign>0 else 'R';y=sign*w*.56;top=(-l*.19,y,z-w*.34);knee=(.04,y,z*.49);ank=(-.12,y,.10);end=(.12,y,.06)
  a.bone('leg'+s,top,knee,'body');a.bone('leg'+s+'shin',knee,ank,'leg'+s);a.bone('leg'+s+'foot',ank,end,'leg'+s+'shin')
  th=w*(.32 if kiwi else .22)
  a.loft([(top,th,th,'leg'+s),(knee,th*.70,th*.70,'leg'+s),(ank,th*.45,th*.45,'leg'+s+'shin'),(end,th*.5,.035,'leg'+s+'foot')],'beak' if key in ['white_stork','great_white_pelican','bald_eagle'] else 'dark',8)
  for j in [-1,0,1]:
   a.loft([(ank,th*.42,.026,'leg'+s+'foot'),((.18,y+j*th*1.25,.04),th*.23,.017,'leg'+s+'foot')],'dark',5)
  if kiwi:continue
  root=(l*.36,sign*w*.65,z+.14);elbow=(l*.02,sign*span*.52,z+.11);wrist=(l*.10,sign*span*.72,z+.035);tip=(-l*.26,sign*span,z-.06)
  wing='wing'+s;outer=wing+'tip'
  a.bone(wing,root,elbow,'body');a.bone(outer,elbow,tip,wing)
  if ptero:
   # Shoulder/elbow and elongated digit support a continuous wing membrane.
   a.loft([(root,.09,.09,wing),(elbow,.059,.06,wing),(wrist,.038,.041,outer),(tip,.008,.009,outer)],'skin',8)
   points=[root,elbow,wrist,tip,(-l*.42,sign*span*.77,z-.16),(-l*.71,sign*span*.46,z-.14),(-l*.59,sign*w*.7,z-.18)]
   center=(-l*.31,sign*span*.43,z-.09);bs=[wing,wing,outer,outer,outer,wing,'body']
   for j in range(len(points)):
    verts=[points[j],points[(j+1)%len(points)],center];weights=[bs[j],bs[(j+1)%len(bs)],{wing:.62,outer:.38}]
    face(a,verts,weights,'pattern');face(a,verts[::-1],weights[::-1],'pattern')
  else:
   # Sculpted coverts plus individually tapered interlocking secondary/primary feathers.
   a.pod((l*.08,sign*span*.30,z+.1),(l*.38,span*.24,w*.22),wing,'skin',12)
   for j in range(11):
    f=j/10.;y0=sign*(w*.7+f*(span*.67-w*.7));b=wing if f<.62 else outer
    y1=sign*(span*(.49+f*.51));x1=-l*(.85-.48*f)
    feather(a,(l*.16-f*l*.10,y0,z+.07),(x1,y1,z-.04),span*.064,b,'accent' if j>3 else 'skin')
   for j in range(8):
    f=j/7.;feather(a,(l*.26,sign*(w*.7+f*span*.46),z+.14),(-l*.25,sign*(span*(.34+f*.48)),z+.08),span*.052,wing if j<5 else outer,'pattern' if key=='scarlet_macaw' and j>3 else 'skin')
 return a.finish()
if __name__=='__main__':
 stats=[]
 for key,cfg in (CONFIG|PTERO).items():
  stat=generate(key,cfg)
  file='art/species/'+key+'.glb'
  with open(os.path.join(ROOT,file),'rb') as src:raw=src.read()
  gltf=json.loads(raw[20:20+struct.unpack_from('<I',raw,12)[0]])
  access=[gltf['accessors'][prim['attributes']['POSITION']] for mesh in gltf['meshes'] for prim in mesh['primitives']]
  bounds=[round(max(a['max'][i] for a in access)-min(a['min'][i] for a in access),4) for i in range(3)]
  stat.update(sha256=hashlib.sha256(raw).hexdigest(),bounds_m=bounds,file=file,license='Pond Journal original, no external model input',animation_source='authored Blender rig, every listed clip',animation_count=len(stat['animations']))
  stats.append(stat)
  print('DONE',key,flush=True)
 with open(os.path.join(ROOT,'tools','bird_model_stats.json'),'w') as f:json.dump(stats,f,indent=2)
