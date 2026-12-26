"""Original wetland residents, rig coordinates in adult body lengths, +Z forward."""
import hashlib,json
from pathlib import Path
from math import pi,sin,cos,atan2,acos,hypot,sqrt
import numpy as np
from savanna_rig import Skin,rgb
from remaster_marsh import CLIPS,quaternion
from remaster_pelagic import mix
from remaster_turtles import carapace

S,T,B="green_anaconda","red_ear_slider","polar_bear"
SWIM=('swim','dive','water_forage')
WALK=('walk','run','wade','bottom_walk')
FEED=('drink','eat','forage','water_forage')


def snake():
    m=Skin(S)
    m.pivot('body',None,0,0,0)
    count=32
    z0,z1=-.499,.446
    dz=(z1-z0)/count
    names=['vertebra%d'%j for j in range(count+1)]
    # Independent absolute poses avoid accumulated error at the tip.
    for j,b in enumerate(names):m.pivot(b,'body',0,0,z0+j*dz)
    m.pivot('head',names[-1],0,.025,z1)
    m.pivot('jaw','head',0,.016,.461)
    def scales(x,y,z,u,v):
        side=np.sin(2*pi*u)
        a=u*32
        b=z*128+np.sin(2*pi*u)
        a+=.5*(np.floor(b)%2)
        scale=np.hypot(a%1-.5,b%1-.5)
        grain=3*np.sin(18*scale)+np.random.default_rng(719).normal(0,2,x.shape)
        base=mix(rgb('655c2e'),rgb('89874b'),.51+.25*np.cos(37*z)-.14*side)
        # Paired dorsal blotches alternate along the spine. Ocelli run below them.
        d=np.hypot((z*14+.14*np.sign(x))%1-.5,(u-.25)*3.35)
        base=mix(base,rgb('232622'),( .29+.038*np.sin(z*148)-d)*36)
        eye=np.hypot((z*18+.3)%1-.5,(side+.13)*.69)
        base=mix(base,rgb('232016'),(.26-eye)*43)
        base=mix(base,rgb('bf853e'),(.14-eye)*41)
        return mix(base,rgb('d1bd77'),(-side-.53)*9)+grain[...,None]
    rings=[]
    for j in range(count*3+1):
        t=j/(count*3)
        r=np.interp(t,[0,.05,.17,.32,.57,.74,.89,.98,1],[.002,.009,.023,.033,.038,.033,.023,.017,.018])
        a=j//3
        f=(j%3)/3
        b=names[a] if not f else {names[a]:1-f,names[a+1]:f}
        rings.append((0,r*.78,z0+(z1-z0)*t,r,r*.78,b))
    m.loft(rings,22,scales,res=(194,696))
    m.loft([(0,y,z,w,d,'head') for z,y,w,d in [
        (.437,.017,.016,.012),(.453,.021,.023,.016),(.466,.023,.026,.017),
        (.481,.023,.022,.015),(.494,.021,.017,.012),(.501,.02,.011,.008)]],20,'706934')
    m.oval((0,.012,.477),(.021,.008,.023),'jaw','c2af72',18)
    for s in [-1,1]:
        m.oval((s*.021,.022,.465),(.004,.004,.016),'head','d77835',12,.003)
        m.oval((s*.015,.034,.478),(.006,.006,.006),'head','392918')
        m.oval((s*.015,.038,.48),(.0047,.0038,.004),'head','b49132')
        m.oval((s*.015,.04,.481),(.0028,.0028,.003),'head','101514')
        m.oval((s*.009,.03,.494),(.0026,.002,.003),'head','191a12')
    def pose(clip,t):
        phase=2*pi*t
        moving=clip in SWIM+WALK
        rest=clip in ('rest','bask')
        amp=1.24 if rest else .83 if clip in SWIM else .54 if moving else .86
        wave=1.12 if clip in SWIM else 1.67
        angles=[]
        for j in range(count+1):
            f=j/count
            a=phase if moving else .085*sin(phase)
            angles.append(amp*sin(a+wave*2*pi*f)*(.96-.35*f**5))
        # Integrate unit tangents, anchoring the midbody on the navigation point.
        lift=.064 if clip=='alert' else .024 if clip=='social' else .007
        if clip in FEED:lift=.022+.01*cos(phase)
        pts=np.zeros((count+1,3))
        for j in range(count):
            a=(angles[j]+angles[j+1])*.5
            dy=lift*(((j+1)/count)**12-(j/count)**12)
            horizontal=sqrt(dz*dz-dy*dy)
            pts[j+1]=pts[j]+[horizontal*sin(a),dy,horizontal*cos(a)]
        pts-=pts[count//2].copy()
        out={}
        for j,b in enumerate(names):
            offset=pts[j]-m.joints[b][2]
            out[b,'translation']=offset
            out[b,'rotation']=quaternion(0,angles[j])
        out['head','rotation']=quaternion(-.29 if clip=='alert' else .126 if clip in FEED else -.04,.16*sin(phase))
        out['jaw','rotation']=quaternion(.205*(1-cos(phase)) if clip in FEED else .025)
        return out
    m.save(pose,dict(CLIPS,walk=48,run=28,swim=41).items(),'Floodplain')


def quadruped(key):
    turtle=key==T
    m=Skin(key)
    height=.133 if turtle else .302
    m.pivot('body',None,0,height,0)
    m.pivot('neck','body',0,height,.185)
    m.pivot('head','neck',0,.173 if turtle else .343,.338)
    m.pivot('jaw','head',0,.153 if turtle else .31,.409)
    m.pivot('tail','body',0,height,-.35)
    def coat(x,y,z,u,v):
        if turtle:
            stripe=np.sin(134*y+6*np.sin(z*26)+4*np.cos(6.28*u))
            return mix(rgb('384633'),rgb('b8aa61'),(stripe-.54)*8)
        speck=np.random.default_rng(222).normal(0,4,x.shape)
        tint=.09+1.64*y+.05*np.sin(z*22)
        return mix(rgb('8b8276'),rgb('c1bfb5'),tint)+speck[...,None]+3*np.sin(959*u+np.cos(68*v)*2)[...,None]
    if turtle:
        shell=carapace(False)
        def scutes(x,y,z,u,v):
            c=shell(x*1.09,(y-.147)*.95,z*1.14,u,v)
            return c*np.array([.7,.88,.73])
        m.loft([(0,y,-.055,w,d,'body') for y,w,d in [
            (.063,.112,.18),(.087,.229,.298),(.13,.295,.36),(.148,.295,.36),
            (.164,.284,.344),(.226,.232,.313),(.269,.167,.25),(.3,.09,.148),(.309,.005,.008)]],
            52,scutes,True,(420,280))
        m.loft([(0,y,z,w,d,b) for z,y,w,d,b in [
            (.199,.141,.063,.062,'body'),(.29,.15,.063,.056,'neck'),(.343,.176,.056,.055,'head'),
            (.391,.19,.081,.069,'head'),(.445,.187,.075,.064,'head'),(.483,.177,.061,.045,'head'),
            (.501,.17,.031,.032,'head')]],24,coat,res=(192,126))
        m.oval((0,.145,.44),(.061,.027,.06),'jaw','c7b85c',14)
        m.loft([(0,.112,-.495,.006,.008,'tail'),(0,.117,-.375,.042,.03,'tail')],12,'5c6b43')
        for s in [-1,1]:
            m.oval((s*.073,.209,.397),(.009,.017,.035),'head','d44124',16,-.006)
            m.oval((s*.068,.203,.451),(.016,.022,.022),'head','c5ba55',16)
            m.oval((s*.077,.203,.455),(.011,.016,.015),'head','13150e',14)
            m.oval((s*.086,.21,.459),(.004,.004,.004),'head','fffacd')
            m.oval((s*.022,.192,.493),(.006,.006,.007),'head','19251c')
    else:
        m.loft([(0,y,z,w,d,b) for z,y,w,d,b in [
            (-.459,.257,.047,.071,'body'),(-.418,.27,.119,.128,'body'),(-.36,.277,.155,.148,'body'),
            (-.26,.29,.177,.159,'body'),(-.149,.284,.167,.153,'body'),(-.04,.288,.149,.158,'body'),
            (.064,.303,.144,.158,'body'),(.126,.321,.143,.151,'body'),(.185,.337,.135,.131,'body'),
            (.222,.342,.121,.121,{'body':.55,'neck':.45}),(.28,.349,.103,.101,'neck'),
            (.334,.354,.091,.09,{'neck':.45,'head':.55}),(.366,.36,.092,.091,'head'),
            (.404,.351,.087,.08,'head'),(.434,.342,.066,.058,'head'),(.462,.339,.047,.039,'head'),
            (.496,.337,.034,.032,'head')]],32,coat,res=(402,275))
        m.oval((0,.305,.458),(.041,.021,.047),'jaw','c8b99e',18)
        m.oval((0,.344,.499),(.034,.024,.023),'head','232122',20)
        m.oval((0,.29,-.446),(.034,.043,.04),'tail','d9cbb1',14)
        for s in [-1,1]:
            m.oval((s*.075,.424,.342),(.032,.035,.022),'head','cec5af',18)
            m.oval((s*.079,.427,.353),(.021,.023,.014),'head','8a735f',14)
            m.oval((s*.068,.367,.425),(.013,.012,.012),'head','26221d',16)
            m.oval((s*.073,.371,.433),(.003,.003,.003),'head','fff8e8')
            m.oval((s*.016,.35,.517),(.008,.005,.005),'head','100f10')
    legs=[]
    for s,side in [(-1,'L'),(1,'R')]:
        for rear in [0,1]:
            leg=('rear' if rear else 'fore')+side
            shin='shin'+leg
            paw='paw'+leg
            x=(.203 if turtle else .101)*s
            z=(.149 if turtle else .098) if not rear else (-.234 if turtle else -.293)
            y=height
            ankle=.026
            bend=(.045 if turtle else .086)*(1 if rear else -1)
            knee=(y+ankle)*.5
            m.pivot(leg,'body',x,y,z)
            m.pivot(shin,leg,x,knee,z+bend)
            m.pivot(paw,shin,x,ankle,z)
            legs.append((leg,shin,paw,s,rear,atan2(bend,knee-ankle),hypot(bend,knee-ankle)))
            w=.061 if turtle else .086 if rear else .072
            m.loft([(x,ankle+q*(y-ankle),z+bend*(1-abs(2*q-1)) if q<1 else z,w*r,w*r*1.26,b) for q,r,b in [
                (0,.49 if turtle else .268,shin),(.14,.56,shin),(.31,.62,shin),(.5,.79,{shin:.5,leg:.5}),
                (.62,.87,leg),(.85,1.06,leg),(1.,1.03,leg),(1.19,.74,leg),(1.26,.29,leg)]],17,coat,True,(109,93))
            m.oval((x,.029,z+.023),(w*.7,.029,w*.99),paw,'5e6434' if turtle else 'c6bdac',16)
            for j in range(-2,3):
                m.oval((x+w*.25*j,.018,z+w*(1.09-.047*j*j)),(.008,.011,.025),paw,'b7a875' if turtle else '443e39',8,-.005)
    def pose(clip,t):
        p=t*2*pi
        out={}
        def rot(b,x=0,y=0,z=0):out[b,'rotation']=quaternion(x,y,z)
        rest=clip in ('rest','bask')
        swim=clip in SWIM
        eat=clip in FEED
        drop=(.056 if turtle else .119) if rest else (.003 if turtle else .008)*(1-cos(2*p))
        out['body','translation']=[0,-drop,0]
        dip=(.353 if turtle else .768)+.026*sin(p*2) if eat else .22 if rest else -.184 if clip=='alert' else -.152 if swim else .048*sin(p)
        rot('neck',dip,.057*sin(p))
        rot('head',dip*.19,.47 if rest else .21*sin(p) if clip=='social' else .06*cos(p))
        rot('jaw',.103*(1+cos(3*p)) if eat else .014)
        rot('tail',0,.16*sin(p))
        for leg,shin,paw,s,rear,neutral,length in legs:
            phase=(t+.5*(s>0)+.5*rear)%1
            step=lift=0
            if clip in WALK:
                span=(.106 if turtle else .218)*(1.26 if clip=='run' else 1)
                q=(phase-.5)*2
                step=span*(.5-2*phase if phase<.5 else -.5+q*q*(3-2*q))
                lift=0 if phase<.5 else span*.27*sin(pi*q)**2
            if swim:
                step=height*(-.4+.37*sin(phase*2*pi))
                lift=height*(.42+.2*cos(phase*2*pi))
            v=height-.026-drop-lift
            angle=acos(min(1.,hypot(v,step)/(2*length)))*(1 if rear else -1)
            sweep=-atan2(step,v)
            rot(leg,sweep-angle+neutral,0,s*(.94 if turtle else .31) if swim else 0)
            rot(shin,2*(angle-neutral))
            rot(paw,-sweep-angle+neutral+(.41*sin(phase*2*pi) if swim else 0),s*.19)
        return out
    # Align all 32 stance intervals to Godot's 30 Hz animation import grid.
    # The park retimes both gaits by distance travelled, independently of clip length.
    gait_ticks=32*24/30
    m.save(pose,dict(CLIPS,walk=23 if turtle else gait_ticks,run=16 if turtle else gait_ticks).items(),'Floodplain')


if __name__=='__main__':
    snake()
    quadruped(T)
    quadruped(B)
    ledger=Path('tools/wetland_model_stats.json')
    rows=json.loads(ledger.read_text())
    for key in [S,T,B]:
        data=Path('art/species/'+key+'.glb').read_bytes()
        doc=json.loads(data[20:20+int.from_bytes(data[12:16],'little')])
        row=next(r for r in rows if r['species']==key)
        row.clear()
        row.update(species=key,triangles=sum(doc['accessors'][p['indices']]['count']//3 for mesh in doc['meshes'] for p in mesh['primitives']),
                   materials=1,bones=len(doc['skins'][0]['joints']),bytes=len(data),sha256=hashlib.sha256(data).hexdigest(),
                   animations=[a['name'] for a in doc['animations']],source='Pond Journal original, tools/remaster_freshwater.py',url=None)
    ledger.write_text(json.dumps(rows,indent=2)+"\n")
