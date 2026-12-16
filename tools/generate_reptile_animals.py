"""Original V1.1 reptile models: independent anatomy, rig, authored animation.
Run: blender -b -t 4 --python tools/generate_reptile_animals.py
"""
import os,sys,math,json
sys.path.insert(0,os.path.dirname(__file__))
from generate_species_models import Animal,ROOT,pi,sin,cos
class Reptile(Animal):
 def pose_bird(self,b,clip,phase,t):
  n=b.name
  if n.startswith('tail') and 'python' in self.key:
   b.rotation_euler.z=(.22 if clip in ('walk','run','slither') else .035)*sin(phase+int(n[4:] or '0')*.75)
  if clip in ('climb','hop') and n.startswith(('leg','arm')):
   b.rotation_euler.x=(.35 if clip=='climb' else .58)*cos(phase+ (pi if 'R' in n and clip=='climb' else 0))
  if clip=='bask' and n=='head':b.rotation_euler.x=-.12
  if clip=='hide' and n=='head':b.rotation_euler.x=.32
  if clip=='hop' and n=='body':b.location.y=.11*sin(phase)**2
def make(key,skin,belly,accent,kind):
 a=Reptile(key,{'skin':skin,'belly':belly,'accent':accent,'dark':'252927','eye':'d9a849','white':'f0e5cb'})
 a.extra_clips=['climb','hop','slither','bask','hide']
 snake=kind in ['ball','tree']; frog=kind=='frog'; turtle=kind=='turtle'; chameleon=kind=='chameleon'
 if snake:
  w=.15 if kind=='ball' else .095
  points=[(.77,0,.16),(.42,0,.14),(.12,.06,.12),(-.2,.20,.13),(-.52,.12,.13),(-.74,-.15,.13),(-.64,-.43,.13),(-.32,-.54,.13),(-.03,-.42,.13),(-.04,-.20,.12),(-.24,-.11,.11),(-.38,-.18,.10)]
  if kind=='tree':points=[(.76,0,.23),(.45,0,.18),(.12,.10,.13),(-.22,.1,.12),(-.55,-.08,.13),(-.91,-.12,.13),(-1.25,.02,.12),(-1.56,.13,.12),(-1.80,.07,.11),(-2.00,-.06,.09),(-2.16,-.08,.06),(-2.24,-.04,.045)]
  a.bone('body',points[1],points[2]);a.bone('head',points[1],points[0],'body');a.bone('jaw',(.51,0,.12),(.81,0,.12),'head')
  a.pod((.64,0,.18 if kind=='ball' else .24),(.21,w*1.1,w*.75),'head','skin',12)
  a.pod((.70,0,.11 if kind=='ball' else .17),(.15,w*.85,w*.27),'jaw','belly',10)
  rings=[]
  for j in range(1,len(points)):
   n='body' if j<3 else 'tail'+str(j-3)
   if j>=3:a.bone(n,points[j-1],points[j],'body' if j==3 else 'tail'+str(j-4))
   rr=w*(1 if j<7 else max(.16,(12-j)/5))
   rings.append((points[j],rr,rr*.74,n))
  a.loft(rings,'skin',12)
  for j in range(1,len(rings)-1):
   p,r,_,n=rings[j]
   if kind=='ball':
    for s in [-1,1]:a.pod((p[0],p[1]+s*r*.56,p[2]+r*.47),(r*.68,r*.37,r*.31),n,'accent',8)
   else:a.pod((p[0],p[1],p[2]+r*.69),(r*.36,r*.32,r*.15),n,'white',6)
  for s in [-1,1]:a.pod((.73,s*w*.85,.22 if kind=='ball' else .28),(.039,.024,.033),'head','eye',8);a.pod((.744,s*w*.98,.22 if kind=='ball' else .28),(.012,.012,.025),'head','dark',6)
 else:
  l,w,z=(.48,.29,.30) if frog else (.61,.36,.37) if turtle else (.49,.20,.49) if chameleon else (.53,.21,.26) if kind=='tokay' else (.64,.17,.21)
  a.bone('body',(-l*.7,0,z),(l*.55,0,z));a.bone('head',(l*.55,0,z),(l*1.16,0,z+.07),'body');a.bone('jaw',(l*.73,0,z-.04),(l*1.35,0,z-.04),'head')
  a.pod((0,0,z),(l,w,z*.63),'body','skin',14)
  a.pod((.08,0,z*.69),(l*.78,w*.8,z*.25),'body','belly',12)
  if turtle:
   a.pod((-.05,0,z+.22),(l*1.06,w*1.13,.43),'body','dark',16)
   for j in range(7):
    th=j*2*pi/7
    a.pod((-.05+l*.61*cos(th),w*.72*sin(th),z+.38),(.19,.15,.055),'body','accent',6)
   a.pod((-.05,0,z+.66),(.21,.18,.044),'body','accent',6)
  hx=l*.83
  a.pod((hx,0,z+.07),(l*.43,w*(1.02 if frog else .77),z*(.52 if chameleon else .38)),'head','skin',12)
  a.pod((hx+.12,0,z-.035),(l*.29,w*.68,.048),'jaw','belly',10)
  if chameleon:
   a.loft([((hx-.15,0,z+.10),.10,.13,'head'),((hx-.22,0,z+.42),.025,.04,'head')],'accent',6)
  if not frog and not turtle:
   pts=[(-l*.79,0,z),(-l*1.18,0,z*.7),(-l*1.76,.03,z*.36),(-l*2.21,.12,z*.24),(-l*2.45,.3,z*.26)]
   if chameleon:pts=[(-l*.77,0,z),(-l*1.35,0,z*.72),(-l*1.67,.02,z*.3),(-l*1.45,.05,.08),(-l*1.07,.08,.17),(-l*1.09,.09,.38),(-l*1.31,.09,.36)]
   a.bone('tail',pts[0],pts[1],'body');rings=[]
   for j,p in enumerate(pts):
    if j>1:a.bone('tail'+str(j),pts[j-1],p,'tail' if j==2 else 'tail'+str(j-1))
    n='tail' if j<=1 else 'tail'+str(j);rr=(w*.70 if kind=='leopard' else w*.42)*(1-j/len(pts))+.015
    rings.append((p,rr,rr*.83,n))
   a.loft(rings,'skin',10)
  for s in [-1,1]:
   label='L' if s>0 else 'R'
   for front in [False,True]:
    x=l*(.52 if front else -.53)
    k=(x+(.12 if front else -.22),s*w*1.32,z*.44)
    ankle=(x+(.05 if front else .13),s*w*1.65,.06)
    foot=(ankle[0]+.14,s*w*1.72,.04)
    a.limb(('armfront' if front else 'leg')+label,(x,s*w*.70,z*.88),k,ankle,foot,w*(.61 if frog and not front else .34))
    if kind=="tokay":
     for toe in [-.09,0,.09]:a.pod((foot[0]+.07,foot[1]+toe,.035),(.075,.044,.024),('armfront' if front else 'leg')+label+'foot','belly',8)
    if kind=="leopard":
     a.pod((x,s*w*.81,z*.69),(.085,.065,.08),('armfront' if front else 'leg')+label,'accent',7)
    if frog:
     a.pod((foot[0],foot[1],.045),(.12,.13,.045),('armfront' if front else 'leg')+label+'foot','belly',8)
     if not front:a.pod((k[0],k[1],k[2]),(.15,.12,.07),'leg'+label,'belly',10)
    if turtle:
     for off in [-.05,.06]:a.pod((ankle[0]+off,ankle[1],.11),(.055,.055,.05),('armfront' if front else 'leg')+label+'foot','accent',6)
   eye_y=s*w*(.81 if frog or chameleon else .62);eye_z=z+(.18 if frog or chameleon else .1)
   a.pod((hx,eye_y,eye_z),(.12,.11,.13) if chameleon else (.085,.07,.08),'head','skin' if chameleon else 'eye',10)
   a.pod((hx+.045,eye_y+s*.055,eye_z),(.045,.03,.045),'head','dark',8)
  if kind in ['tokay','leopard','frog']:
   for j in range(15):
    x=l*(.8-1.6*(j//3)/4);th=(j%3-1)*.65
    zz=z+z*.61*cos(th)*math.sqrt(max(.1,1-(x/l)**2));yy=w*sin(th)*.85
    a.pod((x,yy,zz),(.053 if not frog else .07,.036,.024),'body','accent',7)
  if chameleon:
   for j in range(5):
    a.pod((l*(.70-j*.32),0,z+.3),(.075,w*.48,.05),'body','accent',6)
 return a.finish()
if __name__=='__main__':
 cfg={'panther_chameleon':('36a976','e1c759','d85d39','chameleon'),'tokay_gecko':('6a8da5','c0cbd0','d86d40','tokay'),'leopard_gecko':('e6c66d','eee5c8','45382d','leopard'),'ball_python':('77512c','e1c58c','362b26','ball'),'green_tree_python':('55ad45','c9d871','d8e5a1','tree'),'red_foot_tortoise':('6c6947','bda568','c74731','turtle'),'dyeing_dart_frog':('e7c92f','3f548a','272b3f','frog')}
 stats=[make(k,*v) for k,v in cfg.items()]
 with open(os.path.join(ROOT,'tools','reptile_original_stats.json'),'w') as f:json.dump(stats,f,indent=2)
