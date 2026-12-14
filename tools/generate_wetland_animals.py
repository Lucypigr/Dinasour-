"""Original wetland species meshes with individual rigs; uses existing loft/skinning pipeline."""
import sys,os,math,json
sys.path.insert(0,os.path.dirname(__file__))
from generate_species_models import Animal, ROOT
from math import sin,cos,pi
def animal(k,palette):
 a=Animal(k,dict(zip(['skin','belly','accent','dark','eye','white'],palette)))
 a.water_clips=True
 return a
def head(a,x,z,r,snout):
 a.bone('neck',(x-.35,0,z-.05),(x,0,z),'body')
 a.bone('head',(x,0,z),(x+r,0,z),'neck')
 a.bone('jaw',(x,0,z-r*.25),(x+r+snout,0,z-r*.32),'head')
 a.pod((x,0,z),(r,r*.85,r*.8),'head','skin',10)
 a.pod((x+r*.55+snout*.4,0,z-r*.15),(r*.55+snout*.6,r*.56,r*.40),'jaw','belly',9)
 a.pod((x+r+snout,0,z-r*.08),(r*.15,r*.34,r*.23),'head','dark',7)
 for s in [-1,1]:
  a.pod((x+r*.4,s*r*.78,z+r*.18),(r*.12,r*.065,r*.10),'head','eye',6)
  a.pod((x-r*.3,s*r*.69,z+r*.65),(r*.31,r*.25,r*.33),'head','skin',7)
def limbs(a,l,w,z,thick):
 for s in [-1,1]:
  for front in [False,True]:
   x=l*.58 if front else -l*.52;y=s*w*.76;t=('L' if s>0 else 'R')
   a.limb('leg'+('front' if front else '')+t,(x,y,z),(x+.04,y,z*.58),(x-.06,y,.13),(x+.18,y,.07),thick)
def mammal(k):
 l,w,z,r,tail,snout,palette={
 'eurasian_otter':(.56,.19,.23,.17,.77,.09,['665442','ccb99a','8c765d','302c27','201e1a','e0d0b0']),
 'polar_bear':(.86,.40,.87,.32,.18,.21,['e9e8d9','d9d7c7','c2c4bb','333839','252c31','f5f3e9'])}[k]
 a=animal(k,palette);a.bone('body',(-l*.5,0,z),(.5*l,0,z+.04))
 a.loft([((-l,0,z),w*.52,w*.63,'body'),((-l*.55,0,z),w,w,'body'),((0,0,z+.03),w*.94,w*.95,'body'),((l*.66,0,z+.06),w*.75,w*.75,'body')],'skin',12)
 a.pod((.02,0,z-w*.56),(l*.78,w*.75,w*.36),'body','belly')
 head(a,l*.84,z+.08,r,snout)
 a.bone('tail',(-l*.85,0,z),(-l-tail*.4,0,z*.75),'body');a.bone('tail2',(-l-tail*.4,0,z*.75),(-l-tail,0,.12),'tail')
 a.loft([((-l*.75,0,z),w*.41,w*.37,'tail'),((-l-tail*.3,0,z*.65),w*.28,w*.26,'tail'),((-l-tail*.7,0,.14),w*.17,w*.14,'tail2'),((-l-tail,0,.09),.018,.018,'tail2')],'skin',9)
 limbs(a,l,w,z*.9,w*.51 if k=='polar_bear' else w*.46)
 return a.finish()
def crocodilian(k):
 nile=k=='nile_crocodile';l=1.05;w=.29 if nile else .37;z=.32;r=.24
 a=animal(k,['66734b','c2ba88','445132','302f22','c4ad59','eee5bf'] if nile else ['4c5345','a8a48c','333e34','242b25','bea75b','ded9bb'])
 a.bone('body',(-.65,0,z),(.75,0,z));a.bone('neck',(.75,0,z),(1.04,0,z+.03),'body');a.bone('head',(1.04,0,z+.04),(1.76,0,z),'neck');a.bone('jaw',(1.04,0,z-.08),(1.76,0,z-.08),'head')
 a.loft([((-1.0,0,z),w*.57,.18,'body'),((-.45,0,z),w,.29,'body'),((.3,0,z),w*.93,.26,'body'),((.88,0,z),w*.65,.18,'neck')],'skin',12)
 a.loft([((.88,0,z+.01),w*.67,.16,'head'),((1.13,0,z+.06),w*.70,.16,'head'),((1.60,0,z),w*(.31 if nile else .69),.09,'head'),((1.85,0,z),w*(.20 if nile else .51),.07,'head')],'skin',10)
 a.loft([((1.0,0,z-.09),w*.64,.09,'jaw'),((1.77,0,z-.09),w*(.22 if nile else .48),.055,'jaw')],'belly',9)
 for s in [-1,1]:
  a.pod((1.10,s*w*.51,z+.16),(.09,.08,.08),'head','accent');a.pod((1.15,s*w*.55,z+.18),(.045,.04,.036),'head','eye',6)
  for n in range(5): a.pod((1.15+n*.12,s*w*(.49 if not nile else .38),z-.042),(.028,.025,.045),'jaw','white',5)
 a.bone('tail',(-.9,0,z),(-1.65,0,z*.8),'body');a.bone('tail2',(-1.65,0,z*.8),(-2.65,0,.11),'tail')
 a.loft([((-.85,0,z),w*.62,.23,'tail'),((-1.45,0,z*.8),w*.42,.19,'tail'),((-2.0,0,.20),w*.22,.13,'tail2'),((-2.65,0,.09),.018,.045,'tail2')],'skin',10)
 for n in range(13):
  x=.67-n*.23; b='body' if x>-.85 else 'tail' if x>-1.65 else 'tail2'
  for s in [-1,1]: a.pod((x,s*.09,.56 if x>-.85 else max(.20,.50+(x+.85)*.23)),(.09,.075,.08),b,'accent',5)
 limbs(a,.86,w,.28,.15)
 return a.finish()
def snake():
 a=animal('green_anaconda',['687b45','c7c389','394c27','262d25','c2b359','e8dda2'])
 n=8; centers=[(-2.3+i*.52,.28*sin(i*.88),.21) for i in range(n)]; centers.append((1.92,.14,.33))
 a.bone('body',centers[3],centers[4])
 for i in range(2,-1,-1):a.bone('tail'+str(i),centers[i+1],centers[i],'body' if i==2 else 'tail'+str(i+1))
 for i in range(4,8):a.bone('neck'+str(i),centers[i],centers[i+1],'body' if i==4 else 'neck'+str(i-1))
 a.bone('head',centers[-1],(2.3,.14,.32),'neck7');a.bone('jaw',centers[-1],(2.3,.14,.25),'head')
 rings=[]
 for i,c in enumerate(centers):
  b='tail'+str(i) if i<3 else 'body' if i==3 else 'neck'+str(i) if i<8 else 'head'
  r=.045 if i==0 else .22*min(1,i*.48,(9-i)*.65)
  rings.append((c,r,r*.76,b))
  if i>0:
   for s in [-1,1]:a.pod((c[0],c[1]+s*r*.75,c[2]+r*.33),(r*.58,r*.28,r*.50),b,'accent',6)
 a.loft(rings,'skin',12);a.pod((2.04,.14,.28),(.27,.16,.14),'head','skin',9)
 for s in [-1,1]:a.pod((2.13,.14+s*.12,.36),(.045,.028,.032),'head','eye',6)
 return a.finish()
def turtle():
 a=animal('red_ear_slider',['567149','b6b65e','344c37','302d24','d8c371','e85844'])
 a.bone('body',(-.42,0,.27),(.40,0,.28));a.bone('neck',(.40,0,.28),(.69,0,.29),'body');a.bone('head',(.69,0,.29),(.87,0,.30),'neck');a.bone('jaw',(.73,0,.24),(.88,0,.24),'head')
 a.pod((0,0,.30),(.65,.47,.30),'body','accent',14);a.pod((0,0,.16),(.61,.44,.10),'body','belly',12)
 for i in range(5):a.pod((-.43+i*.21,0,.55-abs(2-i)*.035),(.115,.12,.042),'body','skin',6)
 for s in [-1,1]:
  for i in range(4):a.pod((-.35+i*.23,s*.26,.46-abs(1.5-i)*.025),(.12,.12,.045),'body','skin',6)
  a.pod((.74,s*.101,.34),(.079,.021,.04),'head','white',7)
  a.pod((.83,s*.10,.35),(.028,.023,.024),'head','eye',6)
 a.pod((.73,0,.29),(.20,.12,.12),'head','skin',9)
 a.bone('tail',(-.48,0,.15),(-.82,0,.09),'body');a.loft([((-.48,0,.15),.07,.065,'tail'),((-.82,0,.09),.013,.015,'tail')],'skin',7)
 limbs(a,.59,.42,.18,.095)
 return a.finish()
def flamingo():
 a=animal('flamingo',['e9a9b1','f5dce0','cc7787','302f32','e9d5a0','e4a4ac'])
 a.bone('body',(-.42,0,1.16),(.28,0,1.23))
 a.bone('neck',(.24,0,1.25),(.50,0,1.82),'body')
 a.bone('neck2',(.50,0,1.82),(.25,0,2.13),'neck')
 a.bone('head',(.25,0,2.13),(.56,0,2.18),'neck2')
 a.bone('jaw',(.56,0,2.13),(.72,0,1.98),'head')
 a.pod((-.16,0,1.21),(.57,.28,.33),'body','skin',12)
 a.loft([((.24,0,1.28),.115,.11,'neck'),((.50,0,1.60),.089,.085,'neck'),((.50,0,1.82),.07,.074,'neck'),((.25,0,2.13),.09,.08,'neck2')],'belly',10)
 a.pod((.34,0,2.13),(.17,.12,.13),'head','belly',10)
 a.loft([((.45,0,2.13),.095,.10,'jaw'),((.61,0,2.09),.081,.075,'jaw'),((.71,0,1.98),.04,.035,'jaw')],'dark',9)
 for sign in [-1,1]:
  t='L' if sign>0 else 'R'
  a.bone('leg'+t,(-.08,sign*.12,1.07),(.10,sign*.131,.55),'body')
  a.bone('leg'+t+'shin',(.10,sign*.131,.55),(-.10,sign*.14,.10),'leg'+t)
  a.bone('leg'+t+'foot',(-.10,sign*.14,.10),(.13,sign*.14,.055),'leg'+t+'shin')
  a.loft([((-.08,sign*.12,1.07),.056,.06,'leg'+t),((.10,sign*.131,.55),.045,.043,'leg'+t+'shin'),((-.10,sign*.14,.10),.036,.035,'leg'+t+'foot'),((.13,sign*.14,.055),.07,.025,'leg'+t+'foot')],'accent',8)
  a.pod((.34,sign*.10,2.17),(.044,.025,.038),'head','eye',6)
  a.pod((-.20,sign*.23,1.25),(.43,.075,.20),'body','accent',8)
 return a.finish()
def platypus():
 a=animal('platypus',['86705b','c6ac89','a79a85','635e56','262722','ddd2b9'])
 a.bone('body',(-.42,0,.24),(.35,0,.24));a.bone('neck',(.35,0,.24),(.52,0,.28),'body');a.bone('head',(.52,0,.28),(.77,0,.25),'neck');a.bone('jaw',(.67,0,.22),(1.0,0,.19),'head')
 a.pod((0,0,.28),(.57,.25,.23),'body','skin',12)
 a.pod((.48,0,.27),(.27,.22,.18),'head','skin',10)
 a.loft([((.64,0,.24),.14,.075,'jaw'),((.83,0,.21),.20,.05,'jaw'),((1.04,0,.21),.17,.035,'jaw')],'dark',10)
 a.bone('tail',(-.46,0,.24),(-.81,0,.14),'body');a.bone('tail2',(-.81,0,.14),(-1.18,0,.12),'tail')
 a.loft([((-.46,0,.24),.15,.09,'tail'),((-.81,0,.14),.24,.045,'tail'),((-1.03,0,.12),.18,.036,'tail2'),((-1.18,0,.12),.04,.018,'tail2')],'skin',10)
 for sign in [-1,1]:
  a.pod((.61,sign*.18,.32),(.036,.025,.025),'head','eye',6)
 limbs(a,.44,.26,.23,.11)
 return a.finish()
if __name__=='__main__':
 stats=[flamingo(),platypus(),mammal('eurasian_otter'),crocodilian('nile_crocodile'),crocodilian('american_alligator'),snake(),turtle(),mammal('polar_bear')]
 with open(os.path.join(ROOT,'tools','wetland_original_stats.json'),'w') as f:json.dump(stats,f,indent=2)
