"""Bamboo forest residents. Coordinates in trunk and head lengths, +Z forward."""
import hashlib,json
from pathlib import Path
from math import pi,sin,cos,atan2,hypot,acos
import numpy as np
from savanna_rig import Skin,rgb
from remaster_marsh import quaternion
from remaster_pelagic import mix

KEYS=('giant_panda','sun_bear','red_panda')

def build(key):
    panda,sun,red=[key==k for k in KEYS]
    m=Skin(key)
    h=.315 if panda else .332 if sun else .285
    head_y=h+.051
    width=.19 if panda else .14 if sun else .127
    depth=.19 if panda else .154 if sun else .139
    radius=.153 if panda else .107 if sun else .133
    m.pivot('body',None,0,h,0)
    m.pivot('neck','body',0,h,.132)
    m.pivot('head','neck',0,head_y,.318)
    m.pivot('jaw','head',0,head_y-.048,.409)
    rng=np.random.default_rng(701)
    ivory,black,rust=map(rgb,['c5bfab','232126','a04420'])
    def fur(c,x,y,z,u,v):
        noise=rng.normal(0,4,x.shape)+4*np.sin(1231*u+3*np.cos(v*41)+rng.normal(0,.8,x.shape))
        return c*(.69+.35*np.clip(y/.41,0,1))[...,None]+noise[...,None]
    def coat(x,y,z,u,v):
        if panda:
            sash=np.abs(z-.116+.35*(y-h))-.108+.008*np.sin(45*y)
            c=mix(black,ivory,.5+70*sash)
        elif red:
            c=mix(black,rust,26*(y-.209-.042*np.cos(10*z)))
        else:
            bib=np.abs(y-.253-6.3*x*x)
            c=mix(black,rgb('da914e'),np.minimum((.029-bib)*116,(z-.126)*48))
        return fur(c,x,y,z,u,v)
    def mask(x,y,z,u,v):
        a=np.abs(x)/radius
        b=(y-head_y)/radius
        f=(z-.359)/radius
        if panda:
            patch=((a-.627+.36*b)/.279)**2+((b+.084)/.416)**2
            c=mix(ivory,black,np.minimum((1-patch)*8,(f-.12)*30))
        elif red:
            cream=np.maximum(.36-b-3*(a-.88)**2,1-((a-.54)/.287)**2-((b-.399)/.155)**2)
            c=mix(rust,ivory,cream*14)
            stripe=np.abs(a-.566+.48*b)
            c=mix(c,rgb('4c241b'),np.minimum.reduce([(.128-stripe)*16,(.16-b)*26,(f-.11)*20]))
        else:
            c=mix(black,rgb('946145'),(f-.47-b*.5)*8)
        return fur(c,x,y,z,u,v)
    m.loft([(0,h+dy,z,w*width,d*depth,b) for z,dy,w,d,b in [
        (-.485,-.03,.17,.23,'body'),(-.447,-.019,.63,.69,'body'),(-.378,.008,.9,.932,'body'),
        (-.285,.019,1.05,1,'body'),(-.183,.011,1.07,1.044,'body'),(-.07,0,1,1.04,'body'),
        (.035,0,.951,1,'body'),(.108,.009,.966,1.019,'body'),(.158,.014,.89,.94,{'body':.8,'neck':.2}),
        (.202,.028,.79,.82,{'body':.43,'neck':.57}),(.255,.035,.703,.69,'neck'),(.32,.05,.55,.57,'neck')]],36,coat,res=(370,216))
    # The skull and cheek arches are distinct from the articulated muzzle.
    m.loft([(0,head_y+radius*y,.359+z*radius,w*radius,d*radius,'head') for z,y,w,d in [
        (-.87,.02,.26,.33),(-.66,.04,.77,.76),(-.3,.012,.975,.941),(0,0,1.05,.99),
        (.28,-.023,1,.939),(.5,-.056,.889,.806),(.72,-.086,.705,.659),(.9,-.126,.49,.428),(.98,-.149,.1,.12)]],
        42,mask,res=(411,237))
    muzzle='aa7750' if sun else 'd8cfb7'
    nose=.359+radius*(1.55 if sun else 1.14)
    m.oval((0,head_y-.036,nose-.055),(.074 if panda else .058,.05,.068),'head',muzzle,20,-.006)
    m.oval((0,head_y-.073,nose-.057),(.053,.024,.063),'jaw','845847' if sun else 'b4a38d',18)
    m.oval((0,head_y-.022,nose+.008),(.038 if panda else .026,.021,.018),'head','19171b',18)
    for s in [-1,1]:
        for scale,c,shift in [(1,'dfd2b2' if red else '211d20',0),(.63,'643428' if red else '443538',.018)]:
            m.loft([(s*radius*(.71+.13*q),head_y+radius*(.5+q*(.97 if red else .75))*scale,.311+shift,
                w*scale*radius,d*scale*radius,'head') for q,w,d in [(0,.25,.14),(.4,.383,.217),(.65,.34,.19),(.86,.164 if red else .265,.12),(1,.041,.053)]],18,c,True)
        x=radius*.554
        z=.359+radius*.805
        m.oval((s*x,head_y+.011,z),(.017,.017,.015),'head','493122',16)
        m.oval((s*x,head_y+.012,z+.007),(.014,.014,.014),'head','100e10',14)
        m.oval((s*x+.003,head_y+.017,z+.019),(.004,.004,.004),'head','fff9e2')
        m.oval((s*.013,head_y-.02,nose+.023),(.006,.006,.004),'head','09080b')
    if red:
        def bands(x,y,z,u,v):
            return fur(mix(rgb('82331c'),rgb('d27c41'),.5+3*np.cos(13*pi*v)),x,y,z,u,v)
        rings=[]
        for i in range(15):
            q=i/14
            z=-.425-.844*q
            y=h-.167*sin(q*pi*.89)
            b='tail'+str(i)
            m.pivot(b,'body' if not i else 'tail'+str(i-1),0,y,z)
            r=.043+.045*sin(pi*q)**.54 if i<14 else .013
            rings.append((0,y,z,r,r,b))
        m.loft(rings[::-1],22,bands,res=(140,239))
    else:
        m.pivot('tail','body',0,h,-.431)
        m.oval((0,h-.02,-.469),(.053,.054,.046),'tail','bbb196' if panda else '24201f',16)
    legs=[]
    for s in [-1,1]:
        for rear in [0,1]:
            leg=('rear' if rear else 'fore')+('L' if s<0 else 'R')
            shin,paw='shin'+leg,'paw'+leg
            x=width*.647*s
            z=-.309 if rear else .106
            ankle=.028
            bend=(.089 if not red else .081)*(1 if rear else -1)
            half=(h-ankle)*.5
            m.pivot(leg,'body',x,h,z)
            m.pivot(shin,leg,x,ankle+half,z+bend)
            m.pivot(paw,shin,x,ankle,z)
            legs.append((leg,shin,paw,s,rear,atan2(bend,half),hypot(bend,half)))
            w=(.101 if panda else .076 if sun else .062)*(1.15 if rear else 1.)
            def limb(x,y,z,u,v):
                c=mix(black,rust,(y-h+.079)*17) if red else black
                return fur(c,x,y,z,u,v)
            m.loft([(x,ankle+q*(h-ankle),z+bend*max(0,1-abs(2*q-1)),w*r,w*r*1.23,b) for q,r,b in [
                (0,.31,shin),(.17,.48,shin),(.34,.60,shin),(.5,.75,{shin:.5,leg:.5}),(.68,.931,leg),
                (.86,1.01,leg),(1.,.95,leg),(1.18,.69,leg),(1.27,.29,leg)]],20,limb,True,(116,113))
            m.oval((x,ankle,z+.025),(w*.67,ankle,w*.96),paw,'241e1e',16)
            for j in range(-2,3):
                m.oval((x+w*.241*j,.019,z+w*(1.03-.055*j*j)),(.009,.01,.039 if sun else .023),paw,'a58465' if sun else '504138',8,-.008)
    def pose(clip,t):
        p=t*2*pi
        out={}
        def rot(b,x=0,y=0,z=0):out[b,'rotation']=quaternion(x,y,z)
        rest=clip=='rest'
        feed=clip in ['eat','drink','forage']
        move=clip in ['walk','run']
        drop=(h-depth*1.045-.006) if rest else (.005 if move else .002)*(1-cos(2*p))
        out['body','translation']=[0,-drop,0]
        dip=(.785 if sun else .699 if panda else .684)+.023*sin(2*p) if feed else .20 if rest else -.216 if clip=='alert' else .044*sin(p)
        rot('neck',dip,.065*sin(p))
        rot('head',.17*dip,.56 if rest else .41*sin(p) if clip=='social' else .077*cos(p),.032*sin(p))
        rot('jaw',.112*(1+cos(3*p)) if feed else .012)
        if red:
            for i in range(15):rot('tail'+str(i),.302 if rest and i==0 else -.108 if rest and i>=7 else 0,.119 if rest else .049*sin(p-i*.31))
        else:rot('tail',0,.15*sin(p))
        for leg,shin,paw,s,rear,neutral,length in legs:
            phase=(t+.5*(s>0)+(.5 if clip=='run' else .38)*rear)%1
            step=lift=0
            if move:
                span=.202*(1.25 if clip=='run' else 1)
                q=(phase-.5)*2
                step=span*(.5-2*phase if phase<.5 else -.5+q*q*(3-2*q))
                lift=0 if phase<.5 else span*.246*sin(pi*q)**2
            if rest:step=.055 if rear else -.012
            v=h-.028-drop-lift
            angle=acos(min(1.,hypot(v,step)/(2*length)))*(1 if rear else -1)
            sweep=-atan2(step,v)
            rot(leg,sweep-angle+neutral)
            rot(shin,2*(angle-neutral))
            rot(paw,-sweep-angle+neutral,s*.113)
        return out
    m.save(pose,dict(idle=50,walk=25.6,run=25.6,eat=33,rest=55,drink=31,alert=38,social=44,forage=32).items(),'Bamboo')

if __name__=='__main__':
    for k in KEYS:build(k)
    ledger=Path('tools/world_model_stats.json')
    rows=json.loads(ledger.read_text())
    for key in KEYS:
        data=Path('art/species/'+key+'.glb').read_bytes()
        doc=json.loads(data[20:20+int.from_bytes(data[12:16],'little')])
        row=next(r for r in rows if r['species']==key)
        row.clear()
        row.update(species=key,triangles=sum(doc['accessors'][p['indices']]['count']//3 for mesh in doc['meshes'] for p in mesh['primitives']),
                   materials=1,bones=len(doc['skins'][0]['joints']),bytes=len(data),sha256=hashlib.sha256(data).hexdigest(),
                   animations=[a['name'] for a in doc['animations']],source='Pond Journal original, tools/remaster_forest.py',url=None)
    ledger.write_text(json.dumps(rows,indent=2)+"\n")
