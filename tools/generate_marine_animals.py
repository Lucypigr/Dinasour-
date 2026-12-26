"""Independent original species models for taxa without matching legal assets."""
import sys,os,math,json,struct,hashlib
sys.path.insert(0,os.path.dirname(__file__))
from generate_species_models import Animal,ROOT,coord
from generate_bird_animals import face,feather
from math import sin,cos,pi
from mathutils import Vector
# Length-shape profiles; each silhouette authored by taxon, not another species recoloured.
class Marine(Animal):
 def pose_bird(self,b,clip,p,t):
  n=b.name; swim=clip in ['swim','swim_fast','dive','surface','water_forage','drift','bottom_walk','walk','run']
  a=1.0 if swim else .18
  if clip in ('run','swim_fast'):a=1.45
  if self.key in ('california_sea_lion','sea_otter','hawksbill','plesiosaurus'):
   if n.startswith('flipper'):
    sign=-1 if 'R' in n else 1
    b.rotation_euler.x=sign*a*.48*sin(p+(pi if 'back' in n else 0));b.rotation_euler.z=sign*.18*cos(p)
  if n.startswith('tail'):
   axis=0 if self.key in ('california_sea_lion','sea_otter') else 2
   b.rotation_euler[axis]=a*.37*sin(p-(1 if n=='tail2' else 0))
  if self.key=='reef_manta' and n.startswith('wing'):
   sign=-1 if 'R' in n else 1;b.rotation_euler.x=sign*a*.46*sin(p-(.7 if 'tip' in n else 0))
  if self.key=='moon_jelly':
   if n.startswith('bell'):
    # The local Y axis points radially outward. Local X differs per bone.
    # Uniform radial contraction keeps the bell circular around the apex.
    pulse=(.65 if clip=='drift' else 1.0)*sin(p)
    b.scale=(1,1-.18*pulse,1)
   if n.startswith('tent'):b.rotation_euler.z=.22*sin(p+int(n[4:])*.45);b.rotation_euler.x=.16*cos(p)
  if self.key=='giant_pacific_octopus' and n.startswith('arm'):
   b.rotation_euler.x=a*.42*sin(p+int(n[3])*.7+(1 if 'end' in n else 0))
   b.rotation_euler.z=.25*cos(p+int(n[3]))
  if n=='body' and clip=='surface':b.rotation_euler.x=.16
  if n=='body' and clip=='bask':b.rotation_euler.x=0
  if n=='head' and clip=='water_forage':b.rotation_euler.x=.20+.10*sin(p)
def base(key,skin,belly,accent):
 a=Marine(key,{'skin':skin,'belly':belly,'accent':accent,'dark':'222931','eye':'e6d487','white':'eee8d1'})
 a.extra_clips=['swim','swim_fast','dive','surface','water_forage','bottom_walk','bask','drift'];return a
def eyes(a,x,y,z,sz=.045):
 for s in [-1,1]:
  a.pod((x,s*y,z),(sz,sz*.7,sz),'head','eye',8);a.pod((x+sz*.24,s*(y+sz*.5),z),(sz*.55,sz*.45,sz*.55),'head','dark',7)
def fin(a,n,p,tip,w,mat='accent'):
 a.bone(n,p,tip,'body');feather(a,p,tip,w,n,mat)
def standard(key):
 # fusiform body plus caudal peduncle, distinct head profile, dorsal and pectoral fins
 cfg={
 'whale_shark':(1.30,.47,.42,.75,1.32,'698899','d9e2d7','4c7287'),
 'ocellaris_clownfish':(.66,.13,.39,.29,.50,'e88924','df7622','303234'),
 'ichthyosaurus':(1.06,.36,.40,1.03,1.05,'547d96','d1dae2','39596d'),
 'mosasaurus':(1.40,.40,.43,1.18,1.75,'667e6d','c0c3a2','466453'),
 'plesiosaurus':(.80,.50,.42,1.90,.72,'688884','d0caae','426e71'),
 'california_sea_lion':(1.20,.37,.48,.58,.72,'926547','b68d60','5a4133'),
 'sea_otter':(1.12,.33,.40,.43,.82,'775b47','bb9e76','4e3d32'),
 'hawksbill':(.78,.57,.34,.50,.30,'6d6541','ddc58b','ab8142')
 }[key]
 l,w,h,head,tail,skin,belly,accent=cfg;a=base(key,skin,belly,accent);z=h+.13
 a.bone('body',(-l*.7,0,z),(l*.65,0,z));a.bone('head',(l*.52,0,z),(l*.75+head,0,z),'body');a.bone('jaw',(l*.7,0,z-.15),(l*.70+head,0,z-.14),'head')
 a.bone('tail',(-l*.65,0,z),(-l-tail*.38,0,z),'body');a.bone('tail2',(-l-tail*.38,0,z),(-l-tail,0,z),'tail')
 a.loft([((-l,0,z),w*.46,h*.42,'body'),((-l*.45,0,z),w*.93,h*.96,'body'),((.12*l,0,z),w,h,'body'),((l*.67,0,z),w*.69,h*.73,'body'),((l*.82,0,z),w*.45,h*.60,'head')],'skin',16)
 a.pod((-.05,0,z-h*.59),(l*.85,w*.83,h*.35),'body','belly',12)
 if key=='whale_shark':
  a.loft([((l*.55,0,z),w*.68,h*.55,'head'),((l*.92,0,z+.02),w*.95,h*.50,'head'),((l+head*.52,0,z+.02),w*.83,h*.38,'head'),((l+head,0,z),w*.67,h*.23,'head')],'skin',12)
  a.loft([((l+.23,0,z-.22),w*.75,.08,'jaw'),((l+head,0,z-.13),w*.60,.045,'jaw')],'dark',10)
  for i in range(7):
   x=-l*.76+i*l*.22
   for k in range(7):
    angle=k*pi/6
    # spots on surface
    p=(x,w*(.88 if abs(x)<l*.5 else .69)*cos(angle),z+h*.85*sin(angle))
    a.pod(p,(.055,.038,.038),'body','white',7)
  eyes(a,l+head*.40,w*.83,z+.09)
 elif key=='plesiosaurus':
  a.bone('neck',(l*.6,0,z),(l+.6,0,z+.23),'body');a.bone('neck2',(l+.6,0,z+.23),(l+head*.84,0,z+.35),'neck')
  a.bones.pop("head");a.bones.pop("jaw");a.bone("head",(l+head*.84,0,z+.35),(l+head+.21,0,z+.35),"neck2");a.bone("jaw",(l+head*.9,0,z+.23),(l+head+.21,0,z+.23),"head")
  a.loft([((l*.57,0,z),w*.54,h*.55,'neck'),((l+.38,0,z+.18),.25,.23,'neck'),((l+1.10,0,z+.31),.19,.17,'neck2'),((l+head*.84,0,z+.35),.15,.15,'neck2')],'skin',10)
  a.pod((l+head*.94,0,z+.35),(.34,.21,.19),'head','skin',10);eyes(a,l+head*.95,.17,z+.43)
 elif key in ('california_sea_lion','sea_otter'):
  a.pod((l*.85,0,z+.16),(.50,w*.78,h*.85),'head','skin',14)
  a.pod((l+.39,0,z+.07),(.20,w*.60,h*.34),'head','belly',10)
  a.pod((l+.54,0,z+.12),(.09,w*.36,.075),'head','dark')
  eyes(a,l+.20,w*.66,z+.29)
  for sign in (-1,1):
   a.pod((l*.70,sign*w*.75,z+.42),(.11,.07,.12),'head','accent',10)
 elif key=='hawksbill':
  a.pod((-.13,0,z+.17),(l*1.05,w*1.1,.40),'body','accent',18)
  for i in range(4):
   for j in (-1,0,1):a.pod((-.57+i*.29,j*.29,z+.39-(abs(j)*.1)),(.16,.18,.055),'body','skin',8)
  a.pod((l*.94,0,z+.08),(.31,.23,.22),'head','skin',12)
  a.loft([((l+head*.12,0,z+.02),.22,.14,'head'),((l+head*.69,0,z+.01),.12,.09,'head'),((l+head,0,z-.10),.035,.04,'head')],'belly',10);eyes(a,l+.21,.20,z+.16)
 else:
  a.loft([((l*.58,0,z),w*.68,h*.6,'head'),((l*.92,0,z),w*.53,h*.49,'head'),((l+head*.65,0,z-.07),w*.30,h*.22,'head'),((l+head,0,z-.10),w*.19,h*.13,'head')],'skin',12)
  a.loft([((l*.70,0,z-h*.4),w*.43,.10,'jaw'),((l+head*.65,0,z-.17),w*.22,.055,'jaw'),((l+head,0,z-.18),w*.12,.035,'jaw')],'belly',10);eyes(a,l*.96,w*.47,z+.11)
 a.loft([((-l*.65,0,z),w*.61,h*.58,'tail'),((-l-tail*.35,0,z),w*.30,h*.31,'tail'),((-l-tail*.75,0,z),w*.17,h*.20,'tail2'),((-l-tail,0,z),.04,.05,'tail2')],'skin',12)
 if key in ('whale_shark','ichthyosaurus','mosasaurus','ocellaris_clownfish'):
  fin(a,'dorsal',(0,0,z+h*.65),(-l*.50,0,z+h*2.0),w*.63)
  for sign in (-1,1):feather(a,(-l-tail*.68,0,z),(-l-tail*1.11,0,z+sign*h*(1.70 if key!='mosasaurus' else 1.18)),h*.50,'tail2','accent')
 if key in ('california_sea_lion','sea_otter','hawksbill','plesiosaurus','mosasaurus'):
  for s in (-1,1):
   for part,x in [('front',l*.42),('back',-l*.65)]:
    fin(a,'flipper'+part+('L' if s>0 else 'R'),(x,s*w*.62,z-.14),(x-l*.50,s*w*(2.8 if key=='plesiosaurus' else 1.8),z-.20),w*.38)
 elif key=='ocellaris_clownfish':
  for x in [-l*.47,l*.03,l*.52]:
   a.loft([((x-.045,0,z),w*.88,h*.88,'body'),((x+.055,0,z),w*.89,h*.89,'body')],'white',16)
 else:
  for s in (-1,1):fin(a,'flipper'+('L' if s>0 else 'R'),(l*.34,s*w*.68,z-.10),(l*.02,s*w*2.7,z-h*.58),w*.57)
 return a.finish()
def manta():
 a=base('reef_manta','496c7d','d9e5df','375b6e');z=.45
 a.bone('body',(-.7,0,z),(.8,0,z));a.bone('head',(.55,0,z),(1.0,0,z),'body');a.bone('tail',(-.65,0,z),(-1.6,0,z),'body');a.bone('tail2',(-1.6,0,z),(-2.2,0,z),'tail')
 a.loft([((-.95,0,z),.19,.10,'body'),((-.3,0,z),.63,.24,'body'),((.4,0,z),.60,.26,'body'),((.95,0,z),.40,.16,'head')],'skin',16)
 a.pod((.3,0,z-.15),(.75,.50,.10),'body','belly',14)
 for s in (-1,1):
  label='L' if s>0 else 'R';b='wing'+label;t=b+'tip';a.bone(b,(.16,s*.40,z),(-.14,s*1.3,z), 'body');a.bone(t,(-.14,s*1.3,z),(-.45,s*2.5,z),b)
  pts=[(.65,s*.40,z),(.15,s*1.35,z+.07),(-.47,s*2.5,z),(-.9,s*1.15,z),(-.82,s*.32,z)]
  for j in range(1,len(pts)-1):
   face(a,[pts[0],pts[j],pts[j+1]],['body',t if j==2 else b,t if j==1 else b],'skin')
   face(a,[pts[0],pts[j+1],pts[j]],['body',b,b],'belly')
  a.loft([((.84,s*.33,z),.095,.10,'head'),((1.14,s*.37,z+.07),.09,.10,'head'),((1.32,s*.30,z+.16),.04,.055,'head')],'accent',9)
 a.loft([((-.66,0,z),.08,.07,'tail'),((-1.6,0,z),.04,.04,'tail2'),((-2.2,0,z),.012,.012,'tail2')],'dark',8);eyes(a,.86,.38,z+.08)
 return a.finish()
def cephalopod(key):
 jelly=key=='moon_jelly';a=base(key,'9fc5d9' if jelly else 'b76f4e','d4dfed' if jelly else 'd4a078','799ebf' if jelly else '864734')
 a.bone('body',(0,0,.6),(0,0,1.4));a.bone('head',(0,0,1.2),(.3,0,1.4),'body')
 if jelly:
  # Shared vertices around each ring prevent the bell splitting as it pulses.
  # Each sector interpolates adjoining radial bones, including the 11 -> 0 seam.
  for j in range(12):
   p=j*pi/6
   a.bone('bell'+str(j),(0,0,1.2),(.82*cos(p),.82*sin(p),1.03),'body')
  def weights(i,influence):
   sector=(i//4)%12
   t=(i%4)/4
   return {'body':1-influence,'bell'+str(sector):influence*(1-t),'bell'+str((sector+1)%12):influence*t}
  def point(i,r,z):
   p=i*pi/24
   return (r*cos(p),r*sin(p),z)
  rings=[(.16,1.57),(.36,1.54),(.56,1.48),(.74,1.39),(.90,1.27),
         (1.02,1.13),(1.078,1.01),(1.09,.947),(1.075,.92),(1.046,.95),(.99,1.07),(.8,1.25),(.52,1.36),(.23,1.4)]
  a.v.append(coord((0,0,1.58)));a.weights.append({'body':1})
  for k,(r,z) in enumerate(rings):
   for i in range(48):
    scallop=.019*cos(i*pi/3) if 6<=k<=9 else 0
    a.v.append(coord(point(i,r,z+scallop)))
    a.weights.append(weights(i,min(1,r*r)))
   for i in range(48):
    u=1+k*48+i;v=1+k*48+(i+1)%48
    a.f.append((0,u,v) if k==0 else (u-48,u,v,v-48))
    a.mi.append(a.colors.index('belly' if k in (7,8) else 'skin'))
  a.v.append(coord((0,0,1.41)));a.weights.append({'body':1})
  for i in range(48):
   a.f.append((len(a.v)-1,1+k*48+(i+1)%48,1+k*48+i));a.mi.append(0)
  # Fine marginal fringe, plus four folded oral arms under the bell.
  for j in range(12):
   p=j*pi/6
   t='tent'+str(j)
   a.bone(t,point(j*4,1.07,.94),point(j*4,.96,.6),'bell'+str(j))
   for i in range(j*4,j*4+4):
    prev=None
    for k in range(5):
     f=k/4;r=1.076-.08*f+.035*sin(i+5*f);z=.96-(.31+.04*cos(i*3))*f
     pair=[point(i+d,r,z) for d in (-.095,.095)]
     w=weights(i,1) if k==0 else t
     if prev:face(a,prev+pair[::-1],[last,last,w,w],'belly')
     prev=pair;last=w
  for j in range(4):
   t='tent'+str(j*3)
   for k in range(14):
    f=k/13
    p=j*pi/2+f*.8
    r=.15+.22*f
    z=1.4-1.34*f
    w={'body':1-f*.48,t:f*.48}
    row=[((r+d)*cos(p+q),(r+d)*sin(p+q),z) for d,q in [(-.08,.19*cos(k*2)),(0,0),(.14+.045*sin(k*2),.33*sin(k*2))]]
    if k:
     for m in range(2):
      face(a,prior[m:m+2]+row[m:m+2][::-1],[last,last,w,w],'belly' if m else 'accent')
    prior=row;last=w
 else:
  a.pod((-.35,0,.88),(.68,.50,.65),'body','skin',16);a.pod((.30,0,.65),(.42,.37,.38),'head','skin',14);eyes(a,.45,.32,.87,.09)
  for j in range(8):
   th=j*pi/4;n='arm'+str(j);p=(.22*cos(th),.22*sin(th),.48);mid=(.80*cos(th),.80*sin(th),.22);end=(1.58*cos(th+.21),1.58*sin(th+.21),.20)
   a.bone(n,p,mid,'body');a.bone(n+'end',mid,end,n)
   a.loft([(p,.17,.17,n),((.53*cos(th),.53*sin(th),.28),.14,.12,n),(mid,.11,.11,n+'end'),((1.24*cos(th+.12),1.24*sin(th+.12),.18),.06,.07,n+'end'),(end,.014,.015,n+'end')],'skin',10)
   for k in range(8):
    f=.26+k*.14;a.pod((f*cos(th),f*sin(th),.12),(.07,.07,.025),n if f<.8 else n+'end','belly',8)
 return a.finish()
if __name__=='__main__':
 # Keep the V2 assets and their inventory rows when rebuilding legacy models.
 manifest=os.path.join(ROOT,'tools','marine_original_stats.json')
 with open(manifest) as f:stats=json.load(f)
 with open(os.path.join(ROOT,'tools','marine_model_stats.json')) as f:
  retained={r['species'] for r in json.load(f) if r['source'].startswith('Pond Journal original ') and r['source']!='Pond Journal original Blender'}
 for k in ['whale_shark','ocellaris_clownfish','ichthyosaurus','mosasaurus','plesiosaurus','california_sea_lion','sea_otter','hawksbill','reef_manta','giant_pacific_octopus','moon_jelly']:
  if k in retained:continue
  import bpy
  bpy.ops.wm.read_factory_settings(use_empty=False)
  stat=cephalopod(k) if k in ('giant_pacific_octopus','moon_jelly') else manta() if k=='reef_manta' else standard(k)
  stats=[r for r in stats if r['species']!=k]
  stats.append(stat);print('DONE',k,flush=True)
 with open(os.path.join(ROOT,'tools','marine_original_stats.json'),'w') as f:json.dump(stats,f,indent=2)
