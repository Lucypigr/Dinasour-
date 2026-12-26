"""Canopy birds, authored in spread-wing coordinates. +Z points towards the bill."""
import hashlib
import json
from math import pi, sin, cos
from pathlib import Path
import numpy as np
from savanna_rig import Skin, rgb
from remaster_pelagic import mix

BLUE,RED,WHITE,GREY,TOCO=KEYS='blue_yellow_macaw scarlet_macaw sulphur_cockatoo african_grey toco_toucan'.split()
# Wing semi-span, tail root to tip, mantle, breast, coverts, remiges, tail.
SPEC={
    BLUE:(.641,.458,'047eab','f6ac16','1693be','10467b','096299'),
    RED:(.64,.493,'bd2330','dc2825','ffc22a','154598','b12230'),
    WHITE:(.71,.227,'eae6d8','fff9e8','eee8d7','ddceb0','e4ce91'),
    GREY:(.806,.15,'605e60','999899','707176','34353b','ba1725'),
    TOCO:(.447,.208,'1b202a','171c22','262934','15151e','17151d')}
CLIPS=dict(idle=65,walk=16,run=10,eat=27,rest=81,drink=44,alert=32,social=39,forage=40,
           court=42,nest=48,takeoff=13,flap=9,glide=43,land=14,perch=59)


def quaternion(x=0,y=0,z=0):
    a,b,c=sin(x/2),sin(y/2),sin(z/2)
    d,e,f=cos(x/2),cos(y/2),cos(z/2)
    return a*e*f-d*b*c,d*b*f+a*e*c,d*e*c-a*b*f,d*e*f+a*b*c


def build(k):
    m=Skin(k)
    span,tail,back,chest,cover,primary,train=SPEC[k]
    macaw=k in (BLUE,RED)
    toucan=k==TOCO
    m.pivot('body',None,0,.208,0)
    m.pivot('neck','body',0,.247,.096)
    m.pivot('head','neck',0,.308,.141)
    m.pivot('jaw','head',0,.301,.202)
    m.pivot('tail','body',0,.208,-.144)
    m.pivot('crest','head',0,.379,.135)

    def pigment(x,y,z,u,v):
        belly=y-.234-.314*z
        col=mix(rgb(chest),rgb(back),.5+belly*68)
        if toucan:
            edge=y-.233+1.3*(z-.153)
            col=mix(col,rgb('cb3822'),edge*140+1.6)
            col=mix(col,rgb('fff6dc'),edge*140)
        if k==BLUE:
            col=mix(col,rgb('21252a'),(z-.181)*130)
        if k==GREY:
            col=mix(col,rgb('d4d2c9'),(z-.117)*6)
        # Offset scallops and barbs, mapped before joint deformation.
        s=u*30
        t=v*13
        line=t-.24*np.cos(2*pi*s+np.floor(t)*pi)
        return col*(.96+.035*np.sin(31*s+8*t)+.032*np.cos(line*2*pi)-
                    (.26 if k==GREY else .09)*np.exp(-75*(line%1-.5)**2))[...,None]

    m.loft([(0,y,z,w,h,b) for z,y,w,h,b in [
        (-.19,.195,.017,.018,'body'),(-.157,.199,.047,.047,'body'),(-.10,.211,.074,.081,'body'),
        (-.021,.219,.093,.103,'body'),(.047,.225,.096,.112,'body'),(.103,.236,.084,.101,{'neck':.22,'body':.78}),
        (.15,.262,.067,.078,'neck'),(.18,.278,.055,.058,'neck'),(.203,.29,.02,.028,'neck')]],24,pigment,res=(384,224))

    def face(x,y,z,u,v):
        c=mix(rgb(back),rgb(chest if macaw else back),(.347-y)*28)
        r=np.hypot((z-.183)/.064,(y-.332)/.045)
        if toucan:
            c=mix(c,rgb('fff6df'),(.331-y+.25*(z-.16))*120)
        if k==BLUE:
            c=mix(c,rgb('418649'),(y+.32*z-.419)*86)
            c=mix(c,rgb('12141d'),(.289-y)*120)
        if macaw or k==GREY:
            ivory=mix(rgb('e5dfd2'),rgb('fff8e7'),(y-.30)*19)
            if k==BLUE:
                stripes=np.sin((y-.55*(z-.18)**2+4*(z-.17)**2)*332)
                ivory=mix(ivory,rgb('242429'),(stripes-.8)*7*np.clip((.338-y)*120,0,1))
            c=mix(c,ivory,(1-r)*18)
        return c*(.98+.025*np.sin(u*330+v*60))[...,None]

    m.loft([(0,.332,.15+.084*sin(t),.079*cos(t),.079*cos(t),'head')
            for t in np.linspace(-1.56,1.56,14)],24,face,res=(320,196))
    for s in [-1,1]:
        for dx,r,c in [(0,.020,'258fc9' if toucan else 'd3c5a2'),(.004,.014,'ef8223' if toucan else 'e9bd61'),(.007,.0096,'121314')]:
            m.oval((s*(.072+dx),.345,.177),(r*.38,r,r),'head',c,14)
        m.oval((s*.083,.349,.181),(.0018,.0024,.0024),'head','ffffff',8)
    if toucan:
        def bill(x,y,z,u,v):
            col=mix(rgb('dc5518'),rgb('ffbe27'),(y-.288)*12)
            return mix(col,rgb('221b20'),np.maximum((z-.443-2*(y-.311)**2)*105,(.231-z)*200))
        profile=[(.206,.325,.039,.044),(.243,.33,.046,.055),(.33,.329,.038,.047),(.424,.32,.026,.035),(.465,.307,.021,.03),(.498,.275,.003,.005)]
        m.loft([(0,.274,z,w,h,'jaw') for z,w,h in [(.207,.03,.015),(.255,.037,.02),(.41,.018,.012),(.487,.004,.003)]],12,'df761b')
    else:
        bill='efd4a1' if k==RED else '282834'
        profile=[(.205,.33,.044,.033),(.234,.33,.048,.042),(.261,.32,.039,.039),(.28,.297,.027,.027),(.282,.269,.012,.015),(.272,.253,.002,.003)]
        m.oval((0,.283,.231),(.038,.029,.038),'jaw','323036',14)
        for s in [-1,1]:
            m.oval((s*.042,.348,.234),(.004,.005,.007),'head','14151a')
    m.loft([(0,y,z,w,h,'head') for z,y,w,h in profile],18,bill)

    if k==WHITE:
        for j in range(8):
            m.oval(((j%3-1)*.012,.407-j*.004,.098-j*.005),(.011,.016,.108-j*.006),'crest','f8cf2f',10,-.025)
    for i in range(-4,5):
        depth=tail*(1-(.113 if macaw else .042)*abs(i))
        m.oval((i*.012,.185-.06*depth,-.144-depth/2),(.017,.004,depth/2),'tail',
               primary if abs(i)>2 and macaw else train,10,.06*depth)

    finish(m,SPEC[k],macaw,toucan)


def finish(m,spec,macaw=False,toucan=False,*,folded=None,leg_color='534f4d',
           reach=None,action=None,wing_pattern=None,durations=CLIPS):
    """Shared articulated wings and feet. Species can override pose and pigment."""
    k=m.name
    span,tail,back,chest,cover,primary,train=spec
    from remaster_pelagic import span as fan
    wrist=.072+.43*(span-.072)
    for s,side in [(-1,'L'),(1,'R')]:
        wing='wing'+side
        tip=wing+'tip'
        leg='leg'+side
        foot='foot'+side
        m.pivot(wing,'body',s*.076,.258,.076)
        m.pivot(tip,wing,s*wrist,.257,.076)
        m.pivot(leg,'body',s*.045,.159,-.02)
        m.pivot(foot,leg,s*.045,.016,-.009)
        def plume(x,y,z,u,v):
            t=abs(x)/span
            if wing_pattern:return wing_pattern(x,y,z,u,v)
            scallop=.008*np.cos(82*t+np.sin(66*z))
            col=mix(rgb(cover),rgb(back),(z-.02+scallop)*86)
            return mix(col,rgb(primary),np.maximum((t-.63)*18,(-z-.057+scallop)*94))*(.95+.05*np.cos(112*t+22*z))[...,None]
        fan(m,[(s*x,.258,z,h,d,b) for x,z,h,d,b in [
            (.053,.045,.029,.057,wing),(.127,.01,.043,.104,wing),
            (wrist*.82,.016,.03,.102,wing),(wrist,.032,.022,.092,{wing:.5,tip:.5}),
            (wrist*1.15,.038,.016,.076,tip),(span*.83,.043,.006,.036,tip)]],plume,(196,144))
        for i in range(9):
            q=i/8
            a=wrist-.024+q*.048
            b=span*(.644+.356*sin(q*pi*.58))
            z=.077-.182*(1-q)
            fan(m,[(s*(a+(b-a)*f),.25-.017*f*f+.002*i,.045*q+f*(z-.045*q),
                    .004*w,.028*w,tip) for f,w in [(0,.51),(.48,1),(.85,.7),(1,.06)]],
                primary if i%3 else ('135c96' if macaw else primary),segments=8)
        for i in range(9):
            x=.088+(wrist-.088)*i/8
            m.oval((s*x,.25,-.037-.013*sin(i*.38)),(.026,.006,.104),'wing'+side,primary,12,.011)
        m.oval((s*.045,.132,-.017),(.033,.055,.034),leg,chest,12)
        m.loft([(s*.045,y,z,r,r,leg) for y,z,r in [(.014,-.009,.009),(.038,-.026,.008),
                (.073,-.045,.012),(.107,-.018,.015)]],10,leg_color,True)
        for i in range(4):
            front=i<2
            m.loft([(s*(.045+(.006+.012*abs(d)/.06)*(-1 if i%2 else 1)),y,
                         -.009+d,r,r,foot) for d,y,r in sorted([
                         (0,.014,.006),(.031 if front else -.022,.013,.006),
                         (.05 if front else -.031,.009,.004),(.056 if front else -.036,.001,.001)])],8,'413c3e' if leg_color=='534f4d' else leg_color)

    def pose(clip,t):
        p=2*pi*t
        air=1 if clip in ('glide','flap') else sin(pi*t)**.55 if clip in ('takeoff','land') else 0
        walk=clip in ('walk','run')
        bow=(.5-.5*cos(p)) if clip in ('nest','drink','eat','forage') else 0
        # A sip begins above the water, holds near the surface, then tilts
        # back for swallowing. Foraging alternates two shorter probing dips.
        swallow=0.
        if clip=='drink':
            bow=.32+.68*(1-(.5+.5*cos(p))**2)
            swallow=max(0.,-sin(p))**3
        elif clip=='forage':
            bow=.41+.56*(.5-.5*cos(2*p))
        elif clip=='nest':
            bow=.37+.28*sin(p)
        rest=clip=='rest'
        show=clip in ('social','court','alert')
        bow*=reach if reach is not None else .342 if toucan else .78
        pitch=.76*bow+.39*air+(.14 if rest else 0)
        out={}
        def rot(name,x=0,y=0,z=0):
            out[name,'rotation']=quaternion(x,y,z)
        out['body','translation']=(0,.004*sin(p)+(.013*abs(sin(p)) if walk else 0)-.043*bow-.049*rest,0)
        rot('body',pitch,0,.008*sin(p) if walk else 0)
        yaw=.36*sin(p) if show else .13*sin(p)
        if clip in ('forage','nest'):yaw=.49*sin(p)
        if clip=='drink':yaw=0.
        rot('neck',.46*bow-.17*air-.18*show-.42*swallow,yaw)
        rot('head',.44*bow-.15*air+.067*sin(2*p),1.34 if rest else .22*sin(p),.21*sin(p) if show else 0)
        rot('jaw',.13*bow if clip=='drink' else .34*bow*abs(sin(2*p)))
        rot('crest',1.02*(.75+.25*sin(p)) if show else -.06)
        rot('tail',-.165+.13*rest-.32*air+.09*sin(p),.12*sin(p) if show else 0)
        for s,side in [(-1,'L'),(1,'R')]:
            fold=1-air
            flap=.105+.04*cos(p) if clip=='glide' else .18+.91*sin(p)
            scale=folded or (.69 if macaw else .47 if k==GREY else .53 if k==WHITE else .79)
            out['wing'+side,'scale']=(air+scale*fold,1,1-.33*fold)
            rot('wing'+side,-1.53*fold,s*1.54*fold,s*(air*flap-.32*fold))
            rot('wing'+side+'tip',0,s*.12*fold,s*air*(.36*sin(p-.95)-.18))
            rot('leg'+side,air*1.03-pitch+(s*.46*sin(p) if walk else 0))
            rot('foot'+side,.5*air-(s*.46*sin(p) if walk else 0))
            # Counter the body pivot at each hip to keep planted toes fixed.
            dx,dy,dz=s*.045,-.049,-.02
            lift=0.
            if walk:
                lift=.033*max(0,s*cos(p))-.143*(1-cos(.46*sin(p)))+.011*sin(s*.46*sin(p))
            target_y=dy+lift-out['body','translation'][1]
            yp=target_y*cos(pitch)+dz*sin(pitch)
            zp=-target_y*sin(pitch)+dz*cos(pitch)
            roll=.008*sin(p) if walk else 0.
            out['leg'+side,'translation']=np.array([dx*cos(roll)+yp*sin(roll)-dx,
                    -dx*sin(roll)+yp*cos(roll)-dy,zp-dz])*(1-air)
        if action:action(out,clip,t,air,bow)
        return out
    m.save(pose,durations.items(),'Canopy')


def generate(keys,builder,source):
    ledger=Path('tools/bird_model_stats.json')
    rows=json.loads(ledger.read_text())
    for key in keys:
        builder(key)
        row=next(r for r in rows if r['species']==key)
        data=Path(row['file']).read_bytes()
        doc=json.loads(data[20:20+int.from_bytes(data[12:16],'little')])
        pos=doc['accessors'][doc['meshes'][0]['primitives'][0]['attributes']['POSITION']]
        row.update(triangles=sum(doc['accessors'][p['indices']]['count']//3 for mesh in doc['meshes'] for p in mesh['primitives']),
                   materials=1,gltf_materials=1,bones=len(doc['skins'][0]['joints']),bytes=len(data),
                   animations=[a['name'] for a in doc['animations']],animation_count=len(doc['animations']),sha256=hashlib.sha256(data).hexdigest(),
                   bounds_m=np.round(np.subtract(pos['max'],pos['min']),4).tolist(),
                   animation_source='Pond Journal original, '+source)
    ledger.write_text(json.dumps(rows,indent=2))


if __name__=='__main__':
    generate(KEYS,build,'tools/remaster_canopy.py')
