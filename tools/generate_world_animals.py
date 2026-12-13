"""Phase 24.2 original species fallback models. Reuses Phase 24.1 loft/skin/GLB pipeline.
Run blender --background --python tools/generate_world_animals.py -- [species ...]
All dimensions and anatomy are independent game art, not scientific measurements.
"""
import os,sys,json,math
sys.path.insert(0,os.path.dirname(__file__))
from generate_species_models import Animal, ROOT, OUT
from math import sin,cos,pi
# body length, leg height, body width, head size, snout, neck, tail, palette
QUADS={
'giant_panda':(1.1,.63,.53,.47,.22,.12,.14,'e8e7df','e8e7df','202323'),
'red_panda':(.78,.39,.25,.30,.23,.08,.86,'ae5433','e7d2b6','57362b'),
'snow_leopard':(1.08,.72,.31,.31,.25,.16,1.14,'c7c8bd','ece9dd','666c6d'),
'sun_bear':(.90,.52,.36,.32,.22,.14,.13,'292c28','e5bf75','695444'),
'bactrian_camel':(1.25,1.4,.39,.30,.43,1.0,.39,'bf935b','dbc092','735a3c'),
'cheetah':(1.07,1.03,.23,.24,.19,.25,.87,'d9a64e','f1dbab','443a2b'),
'cape_buffalo':(1.35,.86,.51,.40,.36,.12,.61,'47443d','655c49','c0b39a'),
'eurasian_lynx':(.87,.76,.28,.30,.18,.13,.20,'a5946c','e8d9bc','534337'),
'thomson_gazelle':(.85,.91,.23,.21,.25,.39,.25,'c89a65','f1e1c5','493c31'),
'meerkat':(.48,.25,.15,.19,.17,.12,.46,'b3a17a','dfd1ab','695444'),
}
def base(key,palette):
 return Animal(key,dict(skin=palette[0],belly=palette[1],accent=palette[2],dark='302b29',eye='181c1b',white='eee9dd'))
def ring(a,x,y,z,r1,r2,bone,mat='accent'):
 a.loft([((x-.035,y,z),r1,r2,bone),((x+.035,y,z),r1,r2,bone)],mat,8)
def quad(key):
 L,H,W,head,snout,neck,T,skin,belly,accent=QUADS[key];a=base(key,(skin,belly,accent));z=H+W*.55;hx=L*.75+neck*.25;hz=z+.15+neck
 a.bone('body',(-L*.6,0,z),(L*.60,0,z),'') 
 a.bone('neck',(L*.49,0,z),(hx,0,hz),'body');a.bone('head',(hx,0,hz),(hx+head,0,hz),'neck');a.bone('jaw',(hx,0,hz-head*.3),(hx+head+snout,0,hz-head*.3),'head')
 a.bone('tail',(-L*.64,0,z),(-L*.75-T*.4,0,z-.13),'body');a.bone('tail2',(-L*.75-T*.4,0,z-.13),(-L*.75-T,0,max(.11,z-.44)),'tail')
 a.loft([((-L*.75,0,z-.03),W*.58,W*.7,'body'),((-L*.47,0,z),W,W*1.13,'body'),((0,0,z),W*.9,W*1.08,'body'),((L*.52,0,z+.04),W*.86,W*.97,'body'),((L*.68,0,z+.07),W*.52,W*.62,'neck')],'skin',12)
 a.pod((0,0,z-W*.65),(L*.59,W*.65,W*.28),'body','belly')
 a.loft([((L*.48,0,z+.08),W*.6,W*.67,'neck'),((hx-.09,0,hz-.1),head*.54,head*.58,'neck'),((hx,0,hz),head*.56,head*.57,'head')],'skin',9)
 a.loft([((hx-head*.32,0,hz),head*.60,head*.62,'head'),((hx+.03,0,hz+.06),head*.92,head*.88,'head'),((hx+head*.45,0,hz),head*.71,head*.62,'head'),((hx+head+snout,0,hz-head*.25),head*.36,head*.31,'head')],'skin',10)
 a.pod((hx+head+snout,0,hz-head*.22),(head*.22,head*.34,head*.24),'head','dark')
 a.pod((hx+head*.4,0,hz-head*.45),(head*.57,head*.58,head*.23),'jaw','belly')
 a.loft([((-L*.68,0,z),W*.37,W*.35,'tail'),((-L*.75-T*.37,0,z-.13),W*.27,W*.27,'tail'),((-L*.75-T*.65,0,max(.2,z-.3)),W*.20,W*.19,'tail2'),((-L*.75-T,0,max(.11,z-.44)),W*.09,W*.08,'tail2')],'skin',9)
 for side in [-1,1]:
  tag='R' if side<0 else 'L';y=side*W*.73
  earx=hx-head*.05;ey=side*head*.68
  if key in ('eurasian_lynx','snow_leopard','cheetah','red_panda','thomson_gazelle','meerkat'):
   a.loft([((earx,ey,hz+head*.45),head*.22,head*.24,'head'),((earx-.04,ey*1.13,hz+head*(1.17 if key=='eurasian_lynx' else .87)),head*.045,head*.06,'head')],'accent',7)
   if key=='eurasian_lynx':a.loft([((earx-.04,ey*1.13,hz+head*1.17),.04,.04,'head'),((earx-.06,ey*1.14,hz+head*1.55),.006,.006,'head')],'dark',5)
  else:a.pod((earx,ey,hz+head*.55),(head*.33,head*.32,head*.37),'head','accent',8)
  if key=='giant_panda':a.pod((hx+head*.35,side*head*.72,hz+head*.18),(head*.30,head*.10,head*.30),'head','dark')
  if key=='red_panda':a.pod((hx+head*.56,side*head*.64,hz-head*.05),(head*.29,head*.11,head*.16),'head','white')
  a.pod((hx+head*.37,side*head*.74,hz+head*.12),(head*.10,head*.052,head*.09),'head','eye',6)
  for front in [False,True]:
   x=L*.51 if front else -L*.48;name='leg'+('front' if front else '')+tag
   thick=W*(.55 if key in ('giant_panda','sun_bear','cape_buffalo') else .39)
   a.limb(name,(x,y,z-W*.30),(x+(.02 if front else .13),y,H*.54),(x-.08,y,H*.15),(x+.13,y,.06),thick)
   if key in ('giant_panda','red_panda','thomson_gazelle'):
    a.pod((x,y,H*.27),(thick*.85,thick*.81,H*.22),name+'shin','accent')
  if key in ('cape_buffalo','thomson_gazelle'):
   start=(hx-.02,side*head*.48,hz+head*.54)
   if key=='cape_buffalo':r=[(start,.15,.13,'head'),((hx-.1,side*head*1.45,hz+head*.31),.11,.11,'head'),((hx+.11,side*head*1.77,hz+head*.93),.028,.032,'head')]
   else:r=[(start,.055,.055,'head'),((hx-.18,side*head*.66,hz+.43),.045,.05,'head'),((hx-.12,side*head*.72,hz+.76),.012,.012,'head')]
   a.loft(r,'accent',7)
  if key in ('cheetah','snow_leopard','eurasian_lynx'):
   for row in range(3):
    for col in range(5):
     angle=(row+.5)*.56;xx=-L*.45+col*L*.21;zz=z+sin(angle)*W*.84;yy=side*cos(angle)*W*.91
     a.pod((xx,yy,zz),(W*.15,W*.06,W*.12),'body','accent',5)
   if key=='cheetah':a.loft([((hx+head*.32,side*head*.74,hz+head*.1),.022,.024,'head'),((hx+head*.83,side*head*.47,hz-head*.32),.021,.023,'head')],'dark',5)
 if key=='bactrian_camel':
  for x in [-L*.36,L*.23]:a.pod((x,0,z+W*.88),(L*.30,W*.70,W*.92),'body','skin',10)
 if key=='sun_bear':a.pod((L*.56,0,z-W*.16),(W*.10,W*.64,W*.50),'body','belly')
 if key=='red_panda':
  for n in range(5):ring(a,-L*.75-T*(.18+n*.14),0,max(.11,z-.08-n*.075),W*(.28-n*.033),W*(.26-n*.03),'tail' if n<2 else 'tail2')
 return a.finish()
# Independent primate anatomy: torso, shoulder, arm span, snout, tail and characteristic features.
PRIM={
'japanese_macaque':(.63,.38,.40,.47,.20,.11,'8f8070','b5a397','b97e75'),
'gorilla':(1.02,.64,.48,1.04,.31,.19,'43433f','6e6c64','32332f'),
'chimpanzee':(.81,.38,.57,.77,.27,.23,'3b322c','886756','615149'),
'orangutan':(.88,.42,.46,1.22,.30,.18,'a6502a','cb7941','654539'),
'ring_tailed_lemur':(.47,.20,.49,.44,.20,.32,'9a9992','e3e0d3','49413b'),
'proboscis_monkey':(.68,.34,.55,.68,.23,.18,'ac7953','dfc2a0','bd825e'),
'tufted_capuchin':(.48,.23,.47,.53,.19,.14,'785e40','dfc1a1','3e352e'),
}
def primate(k):
 h,w,leg,arm,head,muzzle,skin,belly,face=PRIM[k];a=base(k,(skin,belly,face))
 z=leg+h*.55;top=z+h*.53;hx=.38 if k in ['gorilla','chimpanzee'] else .21;hz=top+head*.45
 a.bone('body',(-.16,0,z-h*.25),(.12,0,top));a.bone('neck',(.12,0,top),(hx,0,hz),'body');a.bone('head',(hx,0,hz),(hx+head*.8,0,hz),'neck');a.bone('jaw',(hx,0,hz-head*.3),(hx+head+muzzle,0,hz-head*.3),'head')
 a.loft([((-.23,0,leg),w*.52,w*.45,'body'),((-.19,0,z-h*.22),w,w*.64,'body'),((-.04,0,z+h*.16),w*.83,w*.70,'body'),((.13,0,top),w*.78,w*.42,'neck')],'skin',11)
 a.pod((.10,0,z),(w*.55,w*.67,h*.42),'body','belly')
 a.pod((hx,0,hz),(head*.88,head*.94,head),'head','skin',11)
 a.pod((hx+head*.58,0,hz-head*.06),(head*.59+muzzle*.4,head*.73,head*.71),'head','accent',10)
 a.pod((hx+head+muzzle*.36,0,hz-head*.35),(muzzle*.55,head*.55,head*.24),'jaw','accent',8)
 for s in [-1,1]:
  tag='L' if s>0 else 'R';y=s*w*.76
  a.limb('leg'+tag,(-.18,y,leg+h*.12),(.07,y,leg*.58),(-.03,y,.14),(.20,y,.06),w*.42)
  a.limb('armfront'+tag,(.12,s*w*.76,top),(.24,s*w*1.13,max(.23,top-arm*.54)),(.37,s*w*1.16,max(.12,top-arm*.94)),(.52,s*w*1.16,max(.07,top-arm)),w*.42)
  a.pod((hx,s*head*.87,hz+head*.04),(head*.27,head*.18,head*.37),'head','accent',7)
  a.pod((hx+head*.75,s*head*.49,hz+head*.23),(head*.13,head*.13,head*.105),'head','eye',6)
  if k=='orangutan':a.pod((hx+head*.35,s*head*.84,hz-head*.08),(head*.46,head*.25,head*.47),'head','accent')
  if k=='tufted_capuchin':a.loft([((hx,s*head*.51,hz+head*.64),.10,.10,'head'),((hx-.06,s*head*.59,hz+head*1.3),.02,.02,'head')],'dark',7)
 if k=='proboscis_monkey':a.pod((hx+head*1.08,0,hz-head*.28),(head*.30,head*.30,head*.61),'head','accent',10)
 if k not in ('gorilla','chimpanzee','orangutan'):
  T=.94 if k=='ring_tailed_lemur' else .64 if k!='japanese_macaque' else .16
  a.bone('tail',(-.25,0,leg+.15),(-.35-T*.5,0,leg+.28),'body');a.bone('tail2',(-.35-T*.5,0,leg+.28),(-.35-T,0,leg+.5),'tail')
  rings=[]
  for n in range(9):rings.append(((-.25-T*n/8,0,leg+.15+T*(n/8)**2*.5),w*.26*(1-n*.086),w*.26*(1-n*.086),'tail' if n<4 else 'tail2'))
  for n in range(8):a.loft(rings[n:n+2],'dark' if k=='ring_tailed_lemur' and n%2==0 else 'belly' if k=='ring_tailed_lemur' else 'skin',8)
 return a.finish()
def roo(k):
 tree=k=='tree_kangaroo';h=.66 if tree else 1.0;w=.27 if tree else .34;T=.86 if tree else 1.25
 a=base(k,('99714c','d8b692','725337') if tree else ('ad674a','e8c9aa','8f6b54'))
 a.bone('body',(-.25,0,h*.8),(.18,0,h*1.4));a.bone('neck',(.18,0,h*1.4),(.32,0,h*1.67),'body');a.bone('head',(.32,0,h*1.67),(.63,0,h*1.67),'neck');a.bone('jaw',(.44,0,h*1.56),(.70,0,h*1.54),'head')
 a.loft([((-.37,0,h*.77),w*.63,w*.67,'body'),((-.19,0,h),w,w*1.2,'body'),((.12,0,h*1.38),w*.64,w*.75,'neck'),((.30,0,h*1.63),w*.46,w*.50,'neck')],'skin',10)
 a.pod((.07,0,h*1.06),(w*.59,w*.75,h*.41),'body','belly')
 a.pod((.42,0,h*1.69),(.28,w*.73,.25),'head','skin');a.pod((.68,0,h*1.59),(.19,w*.48,.12),'jaw','belly');a.pod((.82,0,h*1.61),(.06,.10,.07),'head','dark')
 a.bone('tail',(-.32,0,h*.8),(-.40-T*.5,0,h*.35),'body');a.bone('tail2',(-.40-T*.5,0,h*.35),(-.40-T,0,.09),'tail')
 a.loft([((-.32,0,h*.8),w*.55,w*.49,'tail'),((-.4-T*.35,0,h*.41),w*.40,w*.36,'tail'),((-.4-T*.7,0,h*.14),w*.24,w*.23,'tail2'),((-.4-T,0,.09),.035,.04,'tail2')],'skin',9)
 for s in [-1,1]:
  t='L' if s>0 else 'R'
  a.limb('leg'+t,(-.26,s*w*.75,h*.91),(.19,s*w*.84,h*.52),(-.18,s*w*.78,.12),(.46,s*w*.78,.06),w*.65)
  a.limb('arm'+t,(.17,s*w*.66,h*1.40),(.35,s*w*.83,h*1.04),(.45,s*w*.81,h*.91),(.56,s*w*.8,h*.85),w*.27)
  a.loft([((.27,s*w*.5,h*1.84),.07,.09,'head'),((.17,s*w*.6,h*1.84+(.18 if tree else .39)),.025,.055,'head')],'accent',7)
  a.pod((.53,s*w*.59,h*1.74),(.055,.035,.055),'head','eye',6)
 return a.finish()
def cassowary():
 a=base('cassowary',('272d2e','2e7ca9','a93528'))
 a.bone('body',(-.38,0,1.12),(.36,0,1.2));a.bone('neck',(.32,0,1.25),(.54,0,1.79),'body');a.bone('head',(.54,0,1.79),(.73,0,1.89),'neck');a.bone('jaw',(.72,0,1.79),(1.02,0,1.76),'head')
 a.pod((-.15,0,1.15),(.66,.42,.53),'body','skin',12)
 a.loft([((.32,0,1.23),.20,.21,'neck'),((.48,0,1.51),.135,.15,'neck'),((.54,0,1.82),.12,.13,'head')],'belly',10)
 a.pod((.65,0,1.85),(.23,.15,.20),'head','belly');a.loft([((.75,0,1.83),.11,.09,'jaw'),((1.03,0,1.77),.015,.025,'jaw')],'dark',7)
 a.loft([((.53,0,1.96),.12,.12,'head'),((.58,0,2.24),.075,.14,'head'),((.77,0,2.02),.045,.07,'head')],'accent',7)
 for s in [-1,1]:
  t='L' if s>0 else 'R';a.limb('leg'+t,(-.10,s*.22,.98),(.08,s*.25,.53),(-.01,s*.26,.13),(.26,s*.26,.05),.125)
  a.pod((.47,s*.09,1.46),(.065,.06,.16),'neck','accent');a.pod((.73,s*.13,1.89),(.045,.025,.045),'head','eye')
 return a.finish()
def make(k):
 return quad(k) if k in QUADS else primate(k) if k in PRIM else roo(k) if k in ('red_kangaroo','tree_kangaroo') else cassowary()
if __name__=='__main__':
 keys=[k for k in list(QUADS)+list(PRIM)+['red_kangaroo'] if k not in ['cheetah','cape_buffalo','eurasian_lynx','thomson_gazelle','tufted_capuchin']]
 if '--' in sys.argv:keys=sys.argv[sys.argv.index('--')+1:] or keys
 stats=[make(k) for k in keys]
 with open(os.path.join(ROOT,'tools','world_model_stats.json'),'w') as f:json.dump(stats,f,indent=2);f.write('\n')
