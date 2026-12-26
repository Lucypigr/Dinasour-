"""Original, articulated savanna mammals. Run from the project root with NumPy."""
from math import pi, sin, cos, atan2, acos, hypot, sqrt
import numpy as np
from savanna_rig import Skin, rgb


def mix(a,b,t):
    t=np.clip(t,0,1)[...,None]
    return a*(1-t)+b*t


def author(key,cat=None):
    lion=key=='lion' or cat is not None
    canine=getattr(cat,'canine',False)
    hyena=key=='hyena'
    long=key=='giraffe'
    striped=key=='zebra'
    def choose(cat,tall,horse):
        return cat if lion else tall if long else horse
    animal=Skin(key)
    pivot=animal.pivot
    loft=animal.loft
    oval=animal.oval
    fur=choose("ae713e","ae612d","dbd5c7")
    cream=choose("e1c392","f2d79d","f7eede")
    ink=choose("37201a","4a271d","231f22")
    rng=np.random.default_rng(4439)
    def pigment(zone):
        def paint(x,y,z,u,v):
            if striped:
                # Wrapped, forked flank stripes, transverse stockings and narrow facial bars.
                if zone=='body':
                    axis=12.2*z+np.sin(y*6+z*4)*.34+np.maximum(-z-.23,0)**1.5*(y-1.1)*17
                    axis+=.44*np.sin(z*17)*np.cos(7*y)+.12*np.sin(23*y+z*15)
                elif zone=='neck':axis=16*z-6*y+.32*np.cos(22*y)
                elif zone=='head':axis=z*26+y*7+np.abs(x)*11
                else:axis=10*y+1.25*z+.26*np.sin(33*z)
                bars=np.cos(axis*pi)+.18*np.sin(15*y+9*z)
                factor=.5+bars*5
                if zone=='body':factor-=np.maximum(1.-y,0)*12
                if zone=='limb':factor-=np.maximum(.63-y,0)*20
                c=mix(rgb(cream),rgb(ink),factor)
            elif long:
                # Three-dimensional jittered Voronoi cells run across the neck seam.
                size={'body':.342,'neck':.287,'head':.105,'limb':.235}[zone]
                q=np.stack((x,y,z),axis=-1)/size
                q+=.053*np.sin(q[...,::-1]*6)+.026*np.sin(q*15)
                a=np.full(x.shape,1e6)
                b=a.copy()
                cell_tone=np.zeros_like(x)
                for ix in np.ndindex(3,3,3):
                    cell=np.floor(q)+np.array(ix)-1
                    h=np.sin(cell@np.array([41.71,91.33,57.27]))
                    jitter=np.mod(h[...,None]*np.array([2831.4,6192.7,1462.2]),1.)
                    d=np.linalg.norm(q-cell-.12-.76*jitter,axis=-1)
                    b=np.minimum(b,np.maximum(d,a))
                    cell_tone=np.where(d<a,h,cell_tone)
                    a=np.minimum(a,d)
                spots=np.clip((b-a-.056)*18,0,1)
                if zone=='limb':spots*=np.clip((y-.79)/.48,0,1)
                if zone=='head':spots*=.38
                c=mix(rgb(cream),rgb(fur)*(1+.132*cell_tone[...,None]),spots)
            else:
                c=mix(rgb(cream),rgb(fur),.75+.25*np.sin(2*pi*u))
                if zone=='body':c=mix(rgb(cream),rgb(fur),1.35+np.sin(2*pi*u)*1.2)
            if zone=='head':
                c=mix(c,rgb(choose('c99157','ba8854','393236')),np.clip(v*4-2.28,0,1))
            grain=rng.normal(0,2.35,x.shape)
            grain+=np.sin(75*y+np.sin(53*z))*1.6
            return c+grain[...,None]
        return paint

    if cat:
        pigment=cat.pigment
        fur,cream,ink=cat.fur,cat.cream,cat.ink

    # Hip, withers and open shoulder line.
    height=choose(.83,2.37,1.19)
    width=choose(.215,.399,.298)
    span=choose(.55,.816,.646)
    raise_front=choose(.015,.38,.065)
    depth=choose(.277,.574,.397)
    sole=choose(.079,.16,.124)
    if hyena:height,raise_front=.763,.172
    if cat:width,depth=cat.width,cat.depth
    pivot("root",None,0,0,0)
    pivot("body","root",0,height,0)
    sections=[(-1.37,.18,.12,.08),(-1.32,.47,.48,.08),(-1.20,.76,.73,.08),
              (-1,.94,.92,.04),(-.77,.99,1,.0),(-.48,.92,.88,.04),(-.28,.88,.86,.05),
              (-.05,.98,.95,.0),(.22,1.04,1.04,-.04),(.49,1.05,1.1,-.06),(.76,1,1.07,-.05),
              (.94,.94,.99,-.03),(1.12,.74,.85,0),(1.24,.47,.62,.06),(1.31,.13,.28,.23)]
    loft([(0,height+raise_front*(t+1.37)/2.68+dy*depth,t*span,width*w,depth*h,"body")
          for t,w,h,dy in sections],24,pigment('body'),res=(384,272))

    base_y=height+raise_front+depth*.22
    base_z=span*.91
    rise=choose(.184,1.81,.45)
    if hyena:rise=.112
    if canine:rise=.272
    reach=choose(.42,.787,.433)
    head_y=base_y+rise
    head_z=base_z+reach
    pivot("neck","body",0,base_y,base_z)
    pivot("head","neck",0,head_y,head_z)
    nr=choose(.226,.392,.268)
    neck=[]
    for t,size in [(-.14,.78),(0,1),(.15,1.06),(.34,.91),(.56,.78),(.73,.65),(.88,.53),(1,.47),(1.05,.35)]:
        blend=np.clip(t*5+.25,0,1)
        neck.append((0,base_y+rise*t,base_z+reach*t,nr*size*.79,nr*size*1.2,{'body':1-blend,'neck':blend}))
    if cat:
        neck=[(0,base_y+rise*t,base_z+reach*t,cat.width*r,cat.depth*d,weight)
              for t,r,d,weight in [(-.24,.86,.96,'body'),(.05,.86,.95,{'body':.55,'neck':.45}),
              (.29,.79,.83,'neck'),(.48,.72,.68,'neck'),(.67,.71,.61,'neck'),(.88,.67,.55,'neck'),(1.04,.45,.45,'neck')]]
    loft(neck,22,pigment('neck'),not cat,(244,172) if cat else (300,244))

    # Head profile, cheekbones, lower jaw, nasal bridge and soft muzzle.
    h=choose(.192,.228,.16)
    length=choose(.364,.599,.493)
    slope=choose(.048,.17,.338)
    if cat:
        h,length=cat.face,cat.muzzle
        cat.head_y,cat.head_z=head_y,head_z
    def hp(x,y,z):
        return x*h,head_y+y*h-z*slope,head_z+length*z
    face=[(-.48,.23,.31),(-.38,.68,.76),(-.2,.91,.99),(.02,1,1.02),(.21,1,.98),
          (.36,.9,.91),(.48,.72,.76),(.6,.64,.7),(.72,.65,.64),(.85,.69,.59),(.95,.61,.48),(1,.35,.33)]
    if cat:
        # Taper behind the whisker pads and leave space for the forward-facing eyes.
        face=face[:6]+[(.48,.751,.735),(.6,.587,.65),(.72,.481,.574),(.85,.459,.46),(.95,.347,.37),(1,.255,.27)]
    if canine:
        face=face[:5]+[(.36,.81,.83),(.465,.631,.629),(.575,.45,.454),(.74,.398,.381),(.91,.311,.316),(1,.22,.24)]
    loft([(*hp(0,0,t),w*h,r*h,'head') for t,w,r in face],24,pigment('head'),res=(184,132))
    for side in [-1,1]:
        ear="ear_l" if side==1 else "ear_r"
        pivot(ear,'head',*hp(side*.63,.61,-.15))
        stretch=(.86 if cat.lynx else .69) if cat else choose(.65,.74,1.17)
        if hyena:stretch=.91
        if canine:stretch=cat.ears
        for inner in [False,True]:
            rings=[]
            for t,r in [(0,.12),(.22,.32),(.54,.38),(.82,.29),(1,.045)]:
                if hyena:r=.45*sin(pi*(.14+.84*t))**.55
                if canine:r=.45*(1-t)**.72+.011
                u=.16+.72*t if inner else t
                x,y,z=hp(side*(.62+u*(.27 if cat else choose(.46,.96,.28))),.57+u*stretch,-.16)
                if canine:
                    # Thick tip-tapered outer rim and a recessed triangular pinna.
                    z+=h*(.215*u-.14)
                    rings.append((x,y,z+h*(.31*(1-u)+.035 if inner else 0),r*h*(.66 if inner else 1),h*(.03 if inner else .34*(1-u)+.018),ear))
                else:
                    if hyena:
                        rings.append((x,y,z+h*(.235 if inner else 0),r*h*(.75 if inner else 1),r*h*(.16 if inner else .65),ear))
                    else:
                        rings.append((x,y,z+h*(.17 if inner else .0),r*h*(.72 if inner else 1),h*(.05 if inner else .18),ear))
            loft(rings,12,("7d5044" if inner else ink if key=="fox" else fur) if canine else ink if inner else fur,True)
        if long:
            for t in [0,1]:
                if not t:
                    loft([(*hp(side*.4,.72,-.094),.052,.058,'head'),(*hp(side*.44,1.48,-.17),.033,.034,'head')],10,fur,True)
                else:oval(hp(side*.44,1.5,-.17),(.046,.049,.048),'head',ink)
        eye=.37 if lion else .235
        ex=.83 if lion else .94
        if cat:
            cat.eye(animal,hp,side)
        else:
            oval(hp(side*ex,.264,eye),(.036,.041,.045),'head',ink,12)
            oval(hp(side*(ex+.076),.277,eye+.029),(.027,.028,.034),'head','171618',12)
            oval(hp(side*(ex+.18),.337,eye+.054),(.006,.007,.007),'head','f1e6ce',8)
        if canine:
            oval(hp(side*.205,-.211,.782),(.051,.034,.092),"head",cream,12)
        elif lion:
            oval(hp(side*.276,-.208,.824),(.064,.052,.078),'head',cream if cat else 'e7c998',12)
            for i in range(3):
                oval(hp(side*(.55+.04*i),-.16+.072*i,.93-.057*i),(.004,.004,.004),'head',ink,6)
        else:
            oval(hp(side*.45,.107,.934),(.039,.021,.04),'head','251d1c',10,-.006)
        oval(hp(side*.484,-.31,.881),(.014,.009,.057),'head',ink,8,-.007)
    if cat:
        oval(hp(0,.064,.992),(.063,.037,.037),'head',ink if canine else '512e2a',16)
        for side in [-1,1]:
            oval(hp(side*.166,.048,1.071),(.014,.008,.009),'head','180f10',10)
        oval(hp(0,-.375 if canine else -.48,.747),(.075,.042,.092 if canine else .079),'head',cream,14)
        cat.cheek(animal,hp)
    elif lion:
        oval(hp(0,.054,.925),(.069,.044,.047),'head','251a1a',14)
        oval(hp(0,-.48,.747),(.079,.042,.083),'head','e2be8f',12)
        first_lock=len(animal.faces)
        # Dense ruff under short pointed locks. Longer ventral strands shade the chest.
        def ruff(x,y,z,u,v):
            shade=mix(rgb("503325"),rgb("9c6035"),.65+.43*np.sin(u*2*pi)-.48*v)
            return shade+np.sin(124*u+np.cos(5*v)*2)[...,None]*6+rng.normal(0,3,x.shape)[...,None]
        loft([(0,head_y+dy,head_z+z,w,d,'neck') for z,dy,w,d in [
            (-.54,-.15,.21,.21),(-.43,-.089,.25,.286),(-.3,-.06,.29,.329),
            (-.2,-.032,.299,.337),(-.096,-.023,.277,.314),(.008,.0,.26,.269),
            (.093,.018,.212,.205),(.124,.022,.142,.135)]],32,ruff,res=(224,128))
        for k in range(34):
            a=k*2*pi/34
            drop=max(0,-sin(a))
            color=['6b4026','80512e','744529','885332'][k%4] if sin(a)>-.1 else '5b3824'
            offset=rng.uniform(-.045,.06)
            rings=[]
            for t,r,w in [(-.36,.337,.005),(-.26,.289,.042),(-.134,.272,.058),(-.04,.24,.055),(.045,.21,.048),(.09,.181,.02)]:
                rings.append((r*cos(a),head_y+r*sin(a)-drop*.037-(.106 if t<-.31 else 0),head_z+t+offset,w,w*.87,'neck'))
            loft(rings,7,color)
        animal.mane=(first_lock,len(animal.faces))
    else:
        # A split, short crest follows the nape.
        for side in [-1,1]:
            rings=[]
            for x,y,z,w,d,joint in neck[1:-1]:
                rings.append((side*.022,y,z-d,.027,.071 if striped else .05,joint))
            loft(rings,8,ink,True)

    feet=[]
    for front in [False,True]:
        for side in [-1,1]:
            name='leg_'+('f_' if front else 'b_')+('l' if side==1 else 'r')
            shank=name+'_lower'
            paw=name+'_paw'
            x=width*.67*side
            y=height+(raise_front*.55 if front else 0)
            z=span*(.92 if front else -.96)
            ankle_z=z+(.0 if front else -.025)
            knee_z=z+(.047 if front else -.096)*(1.7 if long else 1)
            knee_y=y-(y-sole)*(.54 if front else .575)
            pivot(name,'body',x,y,z)
            pivot(shank,name,x,knee_y,knee_z)
            pivot(paw,shank,x,sole,ankle_z)
            feet.append((front,side,name,y,z,knee_y,knee_z,ankle_z))
            scale=cat.leg if cat else choose(.089,.122,.108)
            rings=[]
            for t,w in [(0,.59),(.058,.59),(.135,.44),(.28,.42),(.4,.57),(.46,.61),(.53,.63),(.66,.86),(.78,1.12),(.92,1.19),(1,.97),(1.10,.48)]:
                yp=sole+t*(y-sole)
                zp=np.interp(yp,[sole,knee_y,y],[ankle_z,knee_z,z])
                if not front and t>.52:zp+=sin((t-.52)*pi*2)*scale*.69
                main=float(np.clip((yp-knee_y)/(y-sole)*9+.5,0,1))
                blend=float(np.clip((t-.74)/.36,0,1))
                weight={shank:1-main,name:main-blend,'body':blend}
                r=scale*w*(1.19 if lion else 1)
                rings.append((x*(1-.4*blend),yp,zp,r,r*(1.16+.49*t if front else 1.22+.8*t),weight))
            loft(rings,14,pigment('limb'),True,(104,206))
            if lion:
                paw_color=ink if key=="fox" else cream if canine else fur
                oval((x,.063,z+.024 if front else ankle_z+.024),(.079,.063,.108),paw,paw_color,12)
                for j in range(4):
                    oval((x+(j-1.5)*.033,.038,ankle_z+.106-.015*abs(j-1.5)),(.024,.038,.044),paw,paw_color if cat else 'bf8b56',8)
            else:
                loft([(x,t*sole,ankle_z+scale*dz,scale*r,scale*r*1.3,paw)
                      for t,dz,r in [(0,.34,.77),(.15,.33,.8),(.66,.1,.69),(1.18,-.03,.56)]],14,'382e27',True)

    if cat:
        cat.tail_mesh(animal,height,span,depth)
    else:
        tail_z=-1.25*span
        start=height+.34*depth
        tail_len=height*.81
        pivot('tail_1','body',0,start,tail_z)
        pivot('tail_2','tail_1',0,start-tail_len*.5,tail_z-.17)
        rings=[]
        for t in np.linspace(1,0,14):
            r=choose(.023,.026,.044)+.046*max(0,(t-.66)/.34)
            blend=np.clip((t-.4)*5,0,1)
            rings.append((.091*t*t,start-t*tail_len,tail_z-.19*sin(t*2.4),r,r,{'tail_1':1-blend,'tail_2':blend}))
        loft(rings,10,ink if striped else fur,True)
        oval((.09,start-tail_len,tail_z-.128),(.058,.105,.056),'tail_2',ink)

    def pose(clip,time):
        result={}
        phase=time*2*pi
        rest=clip in ('sleep','rest','dead')
        eat=clip in ('eat','drink','forage')
        moving=clip in ('walk','run')
        run=clip=='run'
        def rx(name,angle):
            result[name,'rotation']=(sin(angle*.5),0,0,cos(angle*.5))
        def rz(name,angle):
            result[name,'rotation']=(0,0,sin(angle*.5),cos(angle*.5))
        # Hip drop and a delayed shoulder fall. Foot bearings are solved
        # independently so the hindquarters don't pivot through the terrain.
        drop=height-depth*choose(1.15,.92,1.09) if rest else choose(.177,.54,.192) if eat else 0
        bob=.006*sin(phase) if not moving else -.025+.019*cos(phase*2)
        if cat and run:bob=-.094+.022*cos(2*phase-1.8)
        elif run:bob=-.045+.043*cos(phase*2)
        result['body','translation']=(0,bob-drop,0)
        rx('body',0)
        head_nod=.033*sin(phase)
        tilt=choose(.33,.29,.33) if rest else choose(1.20,2.18,1.57) if eat else .035*sin(phase)
        if eat:tilt+=.042*sin(phase)
        nod=choose(.14,.12,.38) if rest else choose(1.03,.74,.69) if eat else .02
        if hyena and eat:tilt-=.19
        if canine and eat:
            tilt-=.14
            nod-=.06
        if clip=='alert':tilt-=.15
        if clip=='attack':tilt+=.37*(1-cos(phase))
        if clip=='social':head_nod+=.18*sin(phase*2)
        if clip=='forage':tilt+=.04*sin(phase*3)
        if clip=='drink':head_nod+=.048*sin(phase*4)
        rx('neck',tilt)
        rx('head',nod-tilt+head_nod)
        for side in [-1,1]:
            rz('ear_l' if side==1 else 'ear_r',side*.15*max(0,sin(phase+side))**6)
        if cat:
            cat.tail_pose(result,phase,rest,eat,drop-bob)
        else:
            rx('tail_1',(choose(.91,1.26,.94)+.03*cos(phase) if rest else (.46 if eat else .16)+.11*cos(phase)))
            rz('tail_2',.21*sin(phase+.7))
        for front,side,name,y,z,ky,kz,az in feet:
            length1=hypot(y-ky,kz-z)
            length2=hypot(ky-sole,az-kz)
            orig1=atan2(z-kz,y-ky)
            orig2=atan2(kz-az,ky-sole)
            target=az
            lift=0
            if rest:
                target+=choose(.44,-.135,-.10) if front else .23
            if moving:
                offset=(.15 if front else 0)+(.50 if side>0 else 0)
                if long:offset=(.064 if front else 0)+(.5 if side>0 else 0)
                if run:offset=((.50 if hyena else .48) if front else 0)+(.13 if side>0 else 0)
                u=(time+offset)%1
                contact=.44 if run else .62
                stride=choose(.56,1.09,.74)*(1.22 if run else 1.)
                if cat and cat.lynx and not run:stride=.60
                if u<contact:target+=stride*(.5-u/contact)
                else:
                    t=(u-contact)/(1-contact)
                    target-=stride*.5*cos(t*pi)
                    lift=height*(.17 if run else .099)*sin(pi*t)**2
            if eat and front:target+=side*choose(.20,.53,.34)
            vertical=y+bob-drop-sole-lift
            radius=hypot(vertical,target-z)
            direction=atan2(z-target,vertical)
            def bend(a,b):
                return acos(max(-1,min(1,(a*a+radius*radius-b*b)/(2*a*radius))))
            sign=1 if not front or (lion and rest) else -1
            a=direction+sign*bend(length1,length2)-orig1
            b=direction-sign*bend(length2,length1)-orig2
            if rest:
                # Fold at the carpus / hock, not through the floor. Bring the
                # lion forepaws forward below the muzzle, fold hoofs underneath.
                joint_y=choose(.095,.143,.122)
                first=acos((y+bob-drop-joint_y)/length1)
                second=acos((joint_y-sole)/length2)
                if front and lion:
                    b=-second-orig2
                    # Place elbows close to the rib cage with paws out in front.
                    a=first-orig1
                    result[name,'translation']=(side*.025,0,.153)
                else:
                    a=(-first if front else first)-orig1
                    b=(second if front else -second)-orig2
                    result[name,'translation']=(side*.054,0,.0)
            else:
                result[name,'translation']=(0,0,0)
            rx(name,a)
            rx(name+'_lower',b-a)
            rx(name+'_paw',-b)
        return result

    if cat:
        clips=dict(idle=49,walk=25.6,run=25.6,eat=25,rest=49,alert=44,social=43,drink=35,forage=36)
        if key=='tiger':clips.update(attack=26,dead=49)
        elif key!='snow_leopard':clips.update(sleep=49)
        if canine:clips.update(attack=26,dead=49)
        animal.save(pose,clips.items(),'Hyaenidae' if hyena else 'Canidae' if canine else 'Felidae')
    else:animal.save(pose)


if __name__=='__main__':
    for species in ('lion','giraffe','zebra'):
        author(species)
