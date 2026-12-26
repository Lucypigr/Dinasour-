"""Pond Journal reconstructions in units of one wing semi-span, Z forward."""
from math import cos,sin,pi
import numpy as np
from remaster_canopy import CLIPS,generate,quaternion
from remaster_pelagic import span,mix
from savanna_rig import Skin,rgb

P,Q,R=KEYS="pteranodon quetzalcoatlus rhamphorhynchus".split()
# Chest, neck height, skull centre ahead of shoulder, jaw length and colours.
SPEC={P:(.215,.154,.109,.327,'354c58','c4c4ab','b64b28','d59b54'),
      Q:(.294,.326,.095,.413,'665440','eee3c0','923a28','cb8854'),
      R:(.158,.086,.085,.186,'473938','dec292','39756c','df9851')}


def build(key):
    m=Skin(key)
    h,n,f,bill,back,cream,crest,horn=SPEC[key]
    H=h+n
    Z=.078+f
    size=.039 if key==Q else .048
    m.pivot('body',None,0,0,0)
    m.pivot('neck','body',0,h,.078)
    m.pivot('head','neck',0,H,Z)
    m.pivot('jaw','head',0,H-.012,Z)
    m.pivot('tail','body',0,h-.026,-.111)

    def coat(x,y,z,u,v):
        noise=5*np.sin(x*2124+np.sin(z*96))*np.sin(662*z+np.sin(y*728))
        col=mix(rgb(cream),rgb(back),.68+(y-h+.014)*17+.09*np.sin(z*110))
        return col+noise[...,None]
    m.loft([(0,h+dy,z,w,d,'body') for z,dy,w,d in [
        (-.177,-.018,.005,.008),(-.135,-.019,.035,.034),(-.079,-.021,.053,.056),
        (-.018,-.009,.061,.074),(.039,0,.071,.078),(.083,.005,.056,.061),(.118,.005,.023,.028)]],26,coat)
    def throat(x,y,z,u,v):
        plumes=np.sin(49*u+2*np.sin(v*15)+np.sin(123*u))
        dark=mix(rgb(back),rgb(crest),v**3)
        return mix(rgb(cream),dark,.5+(np.sin(2*pi*u)+.13*plumes)*3)+plumes[...,None]*4
    m.loft([(0,h+n*t,.078+f*t+offset,w,w*1.14,'neck' if t<.9 else {'neck':.4,'head':.6})
            for t,offset,w in [(-.12,0,.042),(0,0,.052),(.29,-.012,.038),(.68,-.015,.027),(.92,-.012,.03),(1.,0,.029)]],
            20,throat,True)
    # Skull ridges, keratin sheath and independently articulated mandible.
    def face(x,y,z,u,v):
        stripe=np.sin(91*z+38*y)
        col=mix(rgb(back),rgb(crest),.5+(y-H)*35+.1*stripe)
        return mix(col,rgb(cream),.75-abs(y-H+.004)*58)
    m.oval((0,H,Z),(.037,size,.072),'head',face,22)
    def sail(x,y,z,u,v):
        bars=np.cos(54*np.arctan2(y-H,.05+Z-z))
        return mix(rgb(crest),rgb(horn),v*.62+.21*bars+.1*np.sin(v*46))
    if key==P:
        m.loft([(0,H+y,Z+z,w,d,'head') for z,y,w,d in [
            (-.281,.122,.001,.002),(-.207,.096,.006,.012),(-.115,.065,.009,.022),
            (-.064,.041,.012,.031),(-.026,.028,.017,.028),(.031,.021,.006,.009)]],16,sail)
    elif key==Q:
        m.loft([(0,H+y,Z+z,w,d,'head') for z,y,w,d in [(-.099,.044,.002,.002),
            (-.072,.043,.006,.016),(-.028,.038,.013,.027),(.014,.034,.012,.026),(.064,.021,.004,.008)]],14,sail)
    else:
        m.loft([(0,h-.03,-z,w,w,'tail') for z,w in [(.635,.002),(.559,.004),(.251,.008),(.12,.021)]],12,back)
        m.loft([(0,h-.03,-z,.002,d,'tail') for z,d in [(.677,.001),(.61,.049),(.555,.022),(.523,.002)]],12,sail)
    for jaw in (0,1):
        m.loft([(0,H-.009+(-1 if jaw else 1)*(d+.001)+(.016*t**5 if key==R else -.014*t),
                 Z+t*bill,w,d,'jaw' if jaw else 'head') for t,w,d in [
                 (.035,.03,.012),(.18,.027,.012 if jaw else .021),(.37,.019,.009 if jaw else .014),
                 (.85,.006,.004),(1,.001,.001)]],14,'9a633e' if jaw else horn)
    for side in [-1,1]:
        for a,b,col in [(.032,.014,'c88840'),(.035,.01,'291e1d'),(.038,.004,'fff0ce')]:
            m.oval((side*a,H+.009+(a-.035)*1.4,Z+.009),(b*.56,b,b),'head',col,12)
        m.oval((side*.025,H+.01,Z+.20*bill),(.0025,.004,.012),'head','4b3528')
        if key==R:
            for j in range(7):
                z=Z+.056+j*.015
                w=side*(.022-.0024*j)
                m.loft([(w,H-.027,z+.009,.0004,.0004,'head'),(w,H-.006,z,.003,.003,'head')],6,'efe1c1',True)

    # Each span section carries an animated leading edge joint. The skin spans
    # shoulder, elbow, wrist and the elongated fourth finger without open seams.
    stations=[(.035,.061,-.138),(.121,.033,-.142),(.204,.011,-.14),(.309,.067,-.116),
              (.403,.118,-.087),(.46,.119,-.083),(.586,.099,-.075),(.74,.06,-.075),
              (.88,.001,-.079),(.969,-.063,-.094),(1,-.106,-.11)]
    def station(tag,j):
        # Keep the park's flight rig contract on the elbow and outer digit.
        if j==2:return 'wing'+tag
        if j==10:return 'wing'+tag+'tip'
        return tag+str(j)
    def membrane(x,y,z,u,v):
        q=abs(x)
        stripe=np.sin(47*q+9*z+np.sin(21*z))
        veins=np.sin(270*q+22*z+np.sin(z*60))
        pale=np.clip((.5-q)*.83+.38+.16*stripe+.053*veins,0,1)
        col=mix(rgb(back),rgb(horn),pale)
        col=mix(col,rgb(cream),np.clip((q-.67)*5,0,1)*np.clip((stripe-.46)*2,0,1)*.69)
        return mix(col,rgb(back),np.clip((q-.89)*11,0,1))
    for s,tag in [(-1,'L'),(1,'R')]:
        rows=[]
        spar=[]
        for j,(x,front,rear) in enumerate(stations):
            bone=station(tag,j)
            m.pivot(bone,'body',s*x,h,front)
            radius=.003+.015*(1-x)**2
            spar.append((s*x,h,front,radius,radius,bone))
            rows.append((s*x,h,(front+rear)*.5,.003+.009*(1-x)**3,(front-rear)*.5,bone))
        span(m,rows,membrane,(320,196),20)
        span(m,spar,back,segments=10)
        for i in [-1,0,1]:
            m.loft([(s*(.403+i*.009),h+.004,.116,.006,.006,tag+'4'),
                    (s*(.403+i*.014),h+.001,.149,.004,.004,tag+'4'),
                    (s*(.403+i*.017),h-.009,.16,.001,.001,tag+'4')],8,'5b4534')
        # Knee and ankle follow the planted toes independently of the rib cage.
        for name,y,z in [('knee',h*.48,-.057),('foot',.012,-.104)]:
            m.pivot(name+tag,'body',s*.046,y,z)
        m.loft([(s*.046,.009,-.104,.009,.008,'foot'+tag),(s*.046,.032,-.10,.008,.008,'foot'+tag),
                (s*.046,h*.48,-.057,.013,.015,'knee'+tag),(s*.046,h*.56,-.061,.017,.019,'knee'+tag),
                (s*.044,h-.042,-.093,.028,.029,'body'),(s*.039,h,-.081,.019,.018,'body')],12,back,True)
        m.oval((s*.046,.009,-.091),(.014,.009,.025),'foot'+tag,'866345',12)
        for i in [-1,0,1]:
            m.loft([(s*.046+i*.007,.01,-.091,.006,.006,'foot'+tag),
                    (s*.046+i*.011,.005,-.056,.004,.004,'foot'+tag),
                    (s*.046+i*.013,.002,-.045,.001,.001,'foot'+tag)],8,'684635')

    def pose(clip,t):
        p=2*pi*t
        out={}
        def rotate(b,x=0,y=0,z=0):out[b,'rotation']=quaternion(x,y,z)
        air=float(clip in ('glide','flap','takeoff','land'))
        walk=clip in ('walk','run')
        rest=clip in ('rest','nest')
        flap=sin(p)*(.035 if clip=='glide' else .43 if clip=='flap' else .56)*air
        dip=(.003*sin(p)+(.009*abs(sin(p)) if walk else 0))-(h*(.29 if key==R else .49) if rest else 0)
        reach={'eat':.5-.5*cos(p),'drink':.71-.29*cos(p),'forage':.62-.34*cos(2*p)}.get(clip,0)
        dip-=h*.18*reach
        out['body','translation']=(0,dip,0)
        rotate('body')
        neck=air*(1.31 if key==Q else .78)+reach*(1.50 if key==Q else 1.22)
        neck+=.55 if rest else -.2 if clip=='alert' else .12*sin(p) if clip=='court' else 0.
        yaw=sin(p)*(.51 if clip in ('social','court') else .065)
        rotate('neck',neck,yaw)
        # Set the feeding pitch from the skull height and beak endpoint.
        clearance=h+dip+n*cos(neck)-f*sin(neck)
        angle=np.arcsin(np.clip((clearance-(.021 if key==R else .026))/bill,-.98,.98))
        pitch=.12+.05*sin(p)+reach*(angle-.12-.05*sin(p))
        rotate('head',pitch-neck,1.05 if rest else .13*sin(p),.15*sin(p) if clip=='alert' else 0)
        rotate('jaw',(.18 if clip in ('social','court') else .071)*(.5-.5*cos(p))*(1-reach))
        rotate('tail',.06*cos(p)+(.086 if rest else 0.),.11*sin(p))
        for s,tag in [(-1,'L'),(1,'R')]:
            # Linear stance over half a cycle matches the distance driver in Habitat.
            stride=(.082 if clip=='run' else .065)*s*2/pi*np.arcsin(sin(p)) if walk else 0.
            lift=max(0,s*cos(p))*.032 if walk else 0.
            out['foot'+tag,'translation']=(s*.031*air,lift-dip+air*(h-.037),stride-air*.196)
            out['knee'+tag,'translation']=(s*.027*air,(lift-dip)*.5+air*(h*.52-.046),stride*.53-air*.134)
            if clip=='land':
                out['foot'+tag,'translation']=(s*.019,.035-dip,-.087)
                out['knee'+tag,'translation']=(s*.014,.013,-.034)
            rotate('foot'+tag,.36 if clip=='land' else air*2.9)
            rotate('knee'+tag)
            elbow=(.098,h*.53-.43*dip-.5*lift,-.052-stride*.4)
            wrist=(.093,.02048-dip+max(0,-s*cos(p))*.031*walk,.135-stride)
            for j,(x,front,rear) in enumerate(stations):
                bone=station(tag,j)
                if air:
                    bend=flap*(x-.035)+.095*x*x*cos(p)*float(clip!='glide')
                    out[bone,'translation']=(s*x*(cos(flap)-1),bend,-.04*x*x)
                    rotate(bone,.035*sin(p+x*3))
                    out[bone,'scale']=(1,1,1)
                else:
                    if j<=4:
                        nodes=[(.043,h,.061),elbow,wrist]
                        a,b=nodes[min(1,j//2):min(1,j//2)+2]
                        q=(j-min(1,j//2)*2)*.5
                        X,Y,Z0=np.array(a)*(1-q)+np.array(b)*q
                    else:
                        q=(x-.403)/.597
                        X=.093+.012*q
                        Y=wrist[1]*(1-q)+q*(h+.072+.009*sin(p))
                        Z0=wrist[2]*(1-q)-q*(.375 if key!=R else .409)
                    out[bone,'translation']=(s*(X-x),Y-h,Z0-front)
                    rotate(bone,min(1,j/4)*1.19)
                    out[bone,'scale']=(1,1,.65 if j<4 else .43)
        return out
    m.save(pose,dict(CLIPS,flap={P:18,Q:24,R:11}[key],walk=22,run=14).items(),'Pterosaurs')

if __name__=='__main__':
    generate(KEYS,build,'tools/remaster_pterosaurs.py')
