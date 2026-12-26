"""Original waterbirds and flightless kiwi, in metres, with separate gait/feeding rigs."""
from math import cos,sin,pi,atan2,acos,hypot
import numpy as np
from savanna_rig import Skin,rgb
from remaster_canopy import quaternion,CLIPS,generate
from remaster_pelagic import mix,span

PELICAN,STORK,KIWI=KEYS='great_white_pelican white_stork north_island_kiwi'.split()
# Shoulder height, trunk length/2, width, depth, head y,z,r, beak length and half span.
SIZE={PELICAN:(.359,.465,.192,.196,.765,.262,.112,.626,1.45),
      STORK:(.56,.262,.109,.124,1.005,.228,.066,.255,1.),
      KIWI:(.194,.164,.098,.12,.248,.137,.058,.141,0.)}
WET=dict(swim=37,dive=41,wade=36,bask=72,water_forage=52,bottom_walk=36)

def build(k):
    m=Skin(k)
    kiwi=k==KIWI
    pel=k==PELICAN
    stork=k==STORK
    y,L,W,H,hy,hz,r,bill,half=SIZE[k]
    by,bz=y+.17*H,L*.54
    m.pivot('body',None,0,y,0)
    m.pivot('tail','body',0,y,-L*.61)
    m.pivot('neck','body',0,by,bz)
    m.pivot('head','neck',0,hy,hz)
    m.pivot('pouch','head',0,hy-.22*r,hz+.65*r)
    def coat(x,y,z,u,v):
        if kiwi:
            # Hair-like flightless plumage swept towards the rump.
            slope=2*pi*u+.03*np.sin(2*pi*u*4+7*v)
            strand=163*slope+2*np.sin(19*v+slope)+.65*np.sin(42*v+16*slope)
            noise=np.random.default_rng(472).normal(0,.096,u.shape)
            grain=.43+.077*np.sin(strand)+.058*np.cos(77*slope+v*21)+.07*np.sin(strand*.53-v*31)+noise
            grain-=.115*np.sin(2*pi*u)
            return mix(rgb('38221a'),rgb('bf9660'),grain)
        a=27*u+.25*np.cos(44*v)
        b=v*15+.24*np.cos(a*6.283)
        c=mix(rgb('e7cabb' if pel else 'd6d2ca'),rgb('fffbeb'),.5+.35*np.sin(u*2*pi)+.14*np.cos(2*pi*b))
        return c*(.975+.025*np.sin(15*a+3*b))[...,None]
    m.loft([(0,y+dy*H,z*L,W*w,H*h,bone) for dy,z,w,h,bone in [
        (.05,-1,.12,.17,'body'),(.03,-.84,.56,.54,'body'),(.04,-.58,.88,.89,'body'),
        (0,-.25,1,1,'body'),(0,.1,.96,.97,'body'),(-.04,.49,.81,.81,'body'),
        (.05,.76,.56,.63,{'body':.83,'neck':.17}),(.11,.92,.32,.37,'body'),(.13,1,.05,.08,'body')]],
        22,coat,res=(448,256))
    if not kiwi:
        for j in range(-5,6):
            m.oval((W*.132*j,y+.1*H,-.98*L),(.14*W,.027*H,L*(.35-.009*abs(j))),'tail',
                   'e5d6c9' if pel else '20232c',10,.04*H)
    # The pelican carries its bill above an S-curved folded neck.
    curve=[(-.14,.45,1.12),(.08,.75,1.16),(.25,.85,.87),(.53,-.18,.66),
           (.73,-.54,.62),(.89,-.35,.57),(1,0,.69)] if pel else [
           (-.16,.11,.92),(.08,.26,1.04),(.25,.24,.83),(.56,-.35,.67),(.8,-.14,.63),(1,0,.71)]
    m.loft([(0,by+(hy-by)*q,bz+(hz-bz)*q+dz*r,w*r,w*r,'neck' if q<.95 else 'head')
            for q,dz,w in curve],16,'805733' if kiwi else 'f7eade' if pel else 'eeeee8',True)
    def mask(x,y,z,u,v):
        if kiwi:return coat(x,y,z,u,v)
        eye=np.hypot((z-hz-.43*r)/r,(y-hy-.08*r)*1.5/r)
        return mix(rgb('fff0dd' if pel else 'f9f6eb'),rgb('ecad7a' if pel else '302d31'),(.52-eye)*18)
    m.loft([(0,hy,hz+r*1.12*sin(t),r*cos(t),r*.95*cos(t),'head')
            for t in np.linspace(-1.56,1.56,15)],20,mask,res=(256,144))
    for side in [-1,1]:
        for offset,radius,color in [(0,.18,'a67a49' if kiwi else 'f2c069'),(.067,.133,'18151a'),(.12,.034,'fff9ec')]:
            m.oval((side*r*(.894+offset),hy+r*(.16 if radius<.04 else .11),hz+r*.43),
                   (radius*.58*r,radius*r,radius*r),'head',color,12)
    if pel:
        m.loft([(0,hy+dy,hz+f*bill,w,h,'pouch') for f,dy,w,h in [
            (.073,-.05,.063,.032),(.26,-.084,.069,.069),(.49,-.094,.061,.076),
            (.72,-.081,.044,.058),(.92,-.058,.021,.029),(1.,-.055,.009,.009)]],
            16,lambda x,y,z,u,v:mix(rgb('d77c34'),rgb('ffda71'),.72+.18*np.sin(72*u)-v*.39))
        m.loft([(0,hy+dy,hz+f*bill,w,h,'head') for f,dy,w,h in [
            (.102,-.002,.062,.045),(.21,.008,.067,.031),(.48,-.005,.061,.021),
            (.85,-.013,.033,.017),(.98,-.019,.023,.016),(1.013,-.048,.01,.017),(1.004,-.063,.004,.005)]],
            16,lambda x,y,z,u,v:mix(rgb('ffd26e'),rgb('c85a43'),.36+.27*np.cos(4*pi*u)+.34*v))
    else:
        for j in [0,1]:
            m.loft([(0,hy-r*(.079+j*.113+.25*f+.42*f*f*kiwi),hz+f*bill,r*w,r*w*.52,
                     'head' if not j else 'pouch') for f,w in [(.19,.244),(.37,.196),(.82,.088),(1,.024)]],
                   10,('dabb80' if not j else 'ac8450') if kiwi else ('ce3926' if not j else '9d3026'))

    # Long tarsus on storks, short webbed feet on pelicans and strong kiwi toes.
    hip=y-.47*H
    ankle=.018 if kiwi else .027
    segment=(hip-ankle)*(.57 if stork else .65)
    neutral=acos((hip-ankle)/(2*segment))
    def joint(j):
        return hip-j*segment*cos(neutral),-L*.09-(segment*sin(neutral) if j==1 else 0.)
    skin='d5442c' if stork else 'eba365' if pel else '755542'
    for side,tag in [(-1,'L'),(1,'R')]:
        x=W*.49*side
        for j,node in enumerate(['leg','shin','foot']):
            m.pivot(node+tag,['body','leg'+tag,'shin'+tag][j],x,*joint(j))
        for j,node in enumerate(['leg','shin']):
            width=.012 if stork else .026 if pel else .014
            m.loft([(x,hip-segment*cos(neutral)*(j+f),-L*.09-segment*sin(neutral)*(f if j==0 else 1-f),width*w,width*w,node+tag)
                    for f,w in [(1.04,.67),(.98,1.04),(.85,.79),(.31,.76),(.04,1.09),(-.056,.62)]],
                   10,skin,True)
        m.oval((x,hip-segment*.14,-L*.09),(W*.32,H*.52,H*.36),'leg'+tag,'896643' if kiwi else 'f1eadf',12)
        sole=0.
        if pel:
            m.loft([(x,sole+.011,z,w,.009,'foot'+tag) for z,w in [
                (-.063,.025),(-.016,.047),(.072,.088),(.098,.06)]],12,skin)
        for i in range(-1,2):
            m.loft([(x+i*ankle*(.36+f*1.62),sole+ankle*h,-L*.09+f*ankle*((4.1 if kiwi else 5.62)-abs(i)*.75),
                     ankle*w,ankle*w,'foot'+tag) for f,h,w in [
                     (-.18,.6,.34),(.21,.43,.32),(.74,.34,.25),(.94,.26,.19),(1.04,.046,.042)]],8,skin)
        if kiwi:continue
        wing='wing'+tag
        wrist=half*.51
        m.pivot(wing,'body',side*.79*W,y+.39*H,.35*L)
        m.pivot(wing+'tip',wing,side*wrist,y+.39*H,.35*L)
        def white(x,y,z,u,v):
            c=mix(rgb('cac4be'),rgb('fff9ef'),.65+.15*np.cos(115*u)+.08*np.sin(v*56))
            return mix(c,rgb('2b2830'),np.maximum((abs(x)/half-.75)*21,(-z/L-.18)*19))
        span(m,[(side*f*half,y+.39*H,z*L,h*H,d*L,b) for f,z,h,d,b in [
            (.047,.0,.32,.62,wing),(.22,-.01,.35,.67,wing),(.39,.066,.26,.59,wing),
            (.51,.08,.2,.55,{wing:.5,wing+'tip':.5}),(.65,.16,.14,.43,wing+'tip'),
            (.82,.23,.046,.22,wing+'tip')]],white,(240,164))
        for i in range(12):
            q=i/11
            start=(.456+q*.111)*half
            end=(.575+.425*sin(q*1.78))*half
            span(m,[(side*(start+(end-start)*t),y+(.38-.13*t*t+.008*i)*H,
                     (.28*q+t*(.36*q-.39))*L,h*H,w*L,wing+'tip') for t,h,w in [
                      (0,.034,.07),(.42,.039,.101),(.78,.028,.081),(.938,.017,.041),(1,.003,.009)]],
                 '222228' if i%3 else '39353a',segments=8)
        for i in range(11):
            m.oval((side*(.88*W+(wrist-.88*W)*i/10),y+.35*H,-.226*L),
                   (.04*half,.031*H,(.41+.048*sin(i*.41))*L),wing,'242329',8,.032*H)

    def pose(clip,t):
        p=2*pi*t
        air=1. if clip in ('flap','glide') else max(0.,sin(t*pi))**.64 if clip in ('takeoff','land') else 0.
        wet=pel and clip in ('swim','dive','water_forage')
        walk=clip in ('walk','run','wade','bottom_walk')
        rest=clip in ('rest','bask')
        reach={'eat':.5-.5*cos(p),'drink':.5-.49*cos(p),'water_forage':.5-.5*cos(p),
               'forage':.62-.36*cos(p*2),'nest':.28+.2*sin(p)}.get(clip,0.)
        out={}
        def rot(node,x=0,y=0,z=0):out[node,'rotation']=quaternion(x,y,z)
        if stork and clip=='water_forage':reach*=.689
        dip=(.008*H*sin(p) + (.012*abs(sin(p)) if walk else 0.)-
             (hip-ankle)*(.43 if rest else .37*reach if stork else .25*reach))
        if wet:dip=.255-y+.018*sin(p)
        if air:dip+=.027*sin(p)*air
        out['body','translation']=(0,dip,0)
        rot('body',0)
        yaw=.41*sin(p) if clip in ('court','forage','social') else .077*sin(p)
        # Rotate towards food from the base, then turn the bill down at the skull.
        tilt=(1.092 if kiwi else 1.115 if pel else 1.718)*reach
        if wet:tilt=reach*1.12
        if stork and clip=='perch':
            tilt=-.26+.055*cos(p)
            yaw=.34*sin(p)
        rot('neck',tilt+air*(1.37 if stork else -.19 if pel else 0)-.19*rest,yaw)
        rot('head',(.27 if stork and clip=='perch' else 0.)+
            (.0 if kiwi else -.59 if pel else -.51)*reach+
            air*(-1.33 if stork else .28)+.079*sin(p*2),1.34 if rest else .155*sin(p),.17*sin(p) if clip=='alert' else 0)
        rot('pouch',(.27 if pel else .12)*reach*abs(cos(p)))
        rot('tail',-.075+.053*cos(p)+.24*reach)
        for side,tag in [(-1,'L'),(1,'R')]:
            if not kiwi:
                fold=1-air
                scale=.536 if pel else .455
                out['wing'+tag,'scale']=(air+scale*fold,1,1-.61*fold)
                flap=.06+.035*cos(p) if clip=='glide' else .08+.86*sin(p)
                rot('wing'+tag,-1.534*fold,side*1.55*fold,side*(flap*air-.13*fold))
                rot('wing'+tag+'tip',0,side*.11*fold,side*air*(.32*sin(p-.86)-.14))
            step=side*.73*segment*sin(p) if walk else 0.
            lift=(.41*segment*max(0.,side*cos(p))) if walk else 0.
            v=hip+dip-ankle-lift
            knee=acos(max(.02,min(.99999,hypot(v,step)/(2*segment))))
            swing=-atan2(step,v)
            if wet:swing=1.34+.145*side*sin(p);knee=.32
            swing=swing*(1-air)+air*1.46
            knee=knee*(1-air)+.104*air
            rot('leg'+tag,swing+knee-neutral)
            rot('shin'+tag,-2*knee+2*neutral)
            rot('foot'+tag,-swing+knee-neutral-air*1.14-(.58 if wet else 0))
        return out
    clips=dict(CLIPS,flap=18,walk=24 if not kiwi else 14,glide=54)
    if kiwi:
        clips={name:n for name,n in clips.items() if name not in ('takeoff','flap','glide','land','perch')}
    else:clips.update(WET)
    m.save(pose,clips.items(),'Wetland birds')


if __name__=='__main__':
    generate(KEYS,build,'tools/remaster_waders.py')
