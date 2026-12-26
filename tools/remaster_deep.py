"""Pond Journal marine reptiles and invertebrates. +Z anterior and +Y dorsal."""
from math import cos,sin,pi
import numpy as np
from savanna_rig import Skin,rgb
from remaster_pelagic import span,mix
from remaster_mammals import smooth
from remaster_reef import CLIPS,inventory

O,J,M,P,I=KEYS='giant_pacific_octopus moon_jelly mosasaurus plesiosaurus ichthyosaurus'.split()
INK='151b21'
# (z, midline, width, height) in hundredths of body length
PROFILE={
 M:[(-42,-1,1,1),(-40,-1,1,2),(-37,-1,2,3),(-29,0,3,4),(-20,0,4,6),(-7,0,7,8),(5,0,8,9),(17,0,7,8),(23,0,6,6),(28,0,6,6),(33,0,6,6),(38,-.5,5,4),(44,-1,4,3),(49,-1,2,2),(50,-1,.4,1)],
 P:[(-50,-1,.3,.4),(-43,-1,2,2),(-37,0,4,4),(-30,0,8,7),(-22,0,11,9),(-11,0,12,10),(-3,0,9,8),(3,0,5,5),(10,.5,3,3),(21,2,2,2),(32,3,1.7,1.9),(39,3,1.7,1.8),(42,3,2.9,2.8),(46,3,2.6,2.4),(49,2.7,1.7,1.3),(50,2.6,.6,.6)],
 I:[(-42,0,.6,1),(-39,0,2,2),(-33,0,2,3),(-26,0,3,5),(-16,0,5,8),(-6,0,8,11),(6,0,9,12),(16,0,8,10),(23,0,7,8),(29,-1,5,5),(33,-2,3,3),(44,-2,1.5,1.6),(50,-2,.3,.6)]}


def reptile(key):
    m=Skin(key)
    long=key==P
    back={M:'425344',P:'435f60',I:'334d64'}[key]
    def pigment(x,y,z,u,v):
        a=np.sin(2*pi*u)
        col=mix(rgb(back),rgb('90a69a'),.51-.44*a)
        if key==M:
            band=np.cos(76*z+3*a+.33*np.sin(93*a))
            col=mix(col,rgb('233833'),np.clip((band-.09)*2,0,.74)*np.clip(1-z*4,0,1))
        elif long:
            r=np.hypot((z*26+.24*np.sin(41*u))%1-.5,(u*15)%1-.5)
            col=mix(col,rgb('c5bc87'),.82*np.clip((.19-r)*18,0,1))
        else:
            col=mix(col,rgb('243349'),np.exp(-((a-.12-.24*np.cos(15*z))/.133)**2))
        col=mix(col,rgb('eedebd'),.45-7*(a+.32+.06*np.sin(z*43)))
        return col+np.random.default_rng(434).normal(0,4,x.shape)[...,None]
    m.pivot('body',None,0,0,-.12 if long else 0)
    m.pivot('base','body',0,0,-.27 if long else -.075)
    m.pivot('tail','base',0,0,-.356 if long else -.24)
    m.pivot('fin','tail',0,0,-.39)
    m.pivot('neck','body',0,0,0 if long else .118)
    m.pivot('upper','neck',0,.015,.172)
    m.pivot('head','upper',0,.03 if long else 0,.356 if long else .224)
    m.pivot('jaw','head',0,.022 if long else -.02,.427 if long else .28)
    def weights(z):
        a=np.interp(z,[-45,-31,-17,2,14,19,27] if not long else [-47,-40,-30,-12,8,26,39],np.arange(7))
        bones=['fin','tail','base','body','neck','upper','head']
        i=min(int(a),5)
        return {bones[i]:1+i-a,bones[i+1]:a-i}
    m.loft([(0,y/100,z/100,w/100,h/100,weights(z)) for z,y,w,h in smooth(PROFILE[key])],32,pigment,res=(352,460))
    if not long:
        # Crescent tail with a deeper ventral lobe in Mosasaurus.
        for sign in [-1,1]:
            ht=(.12 if sign<0 else .07) if key==M else .142
            rows=[(0,sign*h*ht,-.405-z,w,d,'fin') for h,z,w,d in [(0,0,.016,.05),(.27,.015,.012,.038),(.65,.043,.008,.024),(1,.099,.001,.003)]]
            m.loft(sorted(rows,key=lambda r:r[1]),18,back,True)
    if key==I:
        m.loft([(0,y,z,w,d,'body') for y,z,w,d in [(.073,-.017,.023,.089),(.131,-.042,.013,.053),(.177,-.069,.007,.022),(.205,-.096,.001,.002)]],20,back,True)
    z0,y0,w,h={M:(.282,-.028,.052,.028),I:(.295,-.038,.034,.014),P:(.419,.019,.023,.012)}[key]
    for j,c in [('head',INK),('jaw','d6c6a9')]:
        m.loft([(0,y0-(h*.58 if j=='jaw' else 0),z0+(.495-z0)*f,w*r,h*r*(.66 if j=='jaw' else .17),j)
                for f,r in [(0,1),(.22,1.06),(.72,.69),(1,.29)]],18,c)
    for q,k in [(-1,'L'),(1,'R')]:
        x,y,z,r={M:(.055,.009,.336,.009),P:(.024,.038,.447,.0065),I:(.069,.013,.23,.029)}[key]
        for shade,a,b in [('2d3835',1.21,0),('c6a35d',.98,.21),(INK,.74,.39)]:
            m.oval((q*(x+b*r),y,z),(r*.34,r*a,r*a),'head',shade,16)
        m.oval((q*(x+r*.71),y+.22*r,z+.24*r),(.14*r,)*3,'head','f6e9cb',8)
        for j in range(9 if key!=I else 0):
            f=.18+j*.085
            size=.009 if key==M else .0038
            m.loft([(q*w*(1.1-.66*f),y0-a*size,z0+(.495-z0)*f,b*size,b*size,'head') for a,b in [(1,.035),(.22,.33),(-.21,.4)]],7,'f5eacf',True)
        for front in (True,False):
            bone=k+('front' if front else 'rear')
            anchor=(.013 if front else -.289) if long else (.154 if front else -.148)
            root=.068 if long else .051
            length=(.222 if long else .156 if key==I and front else .105)
            m.pivot(bone,'body',q*root,-.042,anchor)
            span(m,[(q*(root+length*t),-.043-.027*t,anchor-length*s,h,d,bone)
                    for t,s,h,d in [(-.26,0,.024,.039),(.09,.06,.022,.034),(.43,.21,.017,.047),(.8,.5,.011,.042),(1,.82,.002,.005)]],back)
    return m


def movement(key,clip,t):
    p=t*2*pi
    out={}
    def rotate(joint,axis,a):
        q=[0.,0.,0.,cos(a/2)]
        q[axis]=sin(a/2)
        out[joint,'rotation']=q
    feeding=clip in ('eat','forage','water_forage','drink')
    pulse=.5-.5*cos(p)
    force={'idle':.43,'rest':.31,'swim_fast':1.23,'drift':.27,'bask':.19}.get(clip,.89)
    rotate('body',0,pulse*{'dive':.18,'surface':-.19}.get(clip,.065 if feeding else .024))
    rotate('jaw',0,(.35 if feeding else .034)*pulse)
    rotate('neck',0,(.14 if feeding else .045)*sin(p))
    rotate('upper',1,(.137 if key==P else .035)*sin(p-.7))
    rotate('head',0,(.19 if feeding else .04)*pulse)
    for i,bone in enumerate(['base','tail','fin']):
        rotate(bone,1,force*(.065 if key==P else .17+.09*i)*sin(p-1.28*i))
    for q,k in [(-1,'L'),(1,'R')]:
        rotate(k+'front',2,q*force*(.65 if key==P else .15)*sin(p))
        rotate(k+'rear',2,q*force*(.57 if key==P else .14)*sin(p-1.07))
    return out



def octopus():
    m=Skin(O)
    m.pivot('body',None,0,.109,0)
    m.pivot('mantle','body',0,.17,-.04)
    def pigment(x,y,z,u,v):
        r=np.sin(46*y+18*z+2*np.sin(63*x))+np.cos(72*z-13*y)+.64*np.sin(180*x+33*y)
        c=mix(rgb('893728'),rgb('ec8748'),.46+.19*r)
        c=mix(c,rgb('fece92'),.7*np.clip((r-1.62)*2,0,1))
        return c+np.random.default_rng(47).normal(0,7,x.shape)[...,None]
    m.loft([(0,y,z,w,h,b) for y,z,w,h,b in [
        (.049,0,.058,.1,'body'),(.068,.01,.118,.154,'body'),(.108,.01,.136,.14,'body'),
        (.14,.011,.102,.136,'body'),(.175,.003,.099,.131,'body'),
        (.207,-.044,.105,.135,{'body':.5,'mantle':.5}),(.246,-.111,.123,.13,'mantle'),
        (.301,-.148,.115,.117,'mantle'),(.344,-.179,.085,.087,'mantle'),
        (.367,-.196,.048,.054,'mantle'),(.374,-.199,.009,.011,'mantle')]],32,pigment,True,(328,248))
    for q in [-1,1]:
        m.oval((q*.075,.188,.085),(.054,.05,.052),'body',pigment,16)
        m.oval((q*.099,.195,.111),(.028,.027,.025),'body','e7b95c',16)
        m.oval((q*.113,.196,.124),(.018,.006,.015),'body',INK,12)
        m.oval((q*.116,.203,.133),(.004,)*3,'body','fff0d7',8)
    for i in range(8):
        a=2*pi*(i+.5)/8
        k='arm'+str(i)
        length=.47+.046*sin(7*i)
        curl=.094*sin(i*11+.67)
        def point(r):
            z=curl*(r/length)**3+.021*sin(13*r+i)*(r/length)**2
            y=.053+.041*np.exp(-((r-.11)/.105)**2)+.071*(r/length)**9
            return r,y,z
        def world(x,y,z):
            return (x*cos(a)-z*sin(a),y,x*sin(a)+z*cos(a))
        for j,anchor in enumerate([.074,.202,.326]):
            m.pivot(k+str(j),'body' if not j else k+str(j-1),*world(*point(anchor)))
        start=len(m.xyz)
        def bind(r):
            f=np.clip((r-.13)/.13,0,2)
            b=min(int(f),1)
            return {k+str(b):1+b-f,k+str(b+1):f-b}
        rows=[]
        for r in np.linspace(.046,length,20):
            x,y,z=point(r)
            w=.062*(1-r/length)+.004
            rows.append((x,y,z,w,w*(1.64 if r<.16 else 1.05),bind(r)))
        span(m,rows,pigment,(88,64),12)
        for r in np.linspace(.145,.405,9):
            x,y,z=point(r)
            w=.062*(1-r/length)+.004
            for q in [-1,1]:
                m.loft([(x,y-w*f,z+w*.41*q,w*s,w*s,bind(r)) for f,s in [(1.15,.19),(1.16,.32),(.78,.34)]],7,'efba94',True)
        for j in range(start,len(m.xyz)):
            m.xyz[j]=world(*m.xyz[j])
    return m


def jelly():
    m=Skin(J)
    m.pivot('body',None,0,.07,0)
    m.pivot('rim','body',0,.011,0)
    def pigment(x,y,z,u,v):
        r=np.hypot(x,z)
        a=np.arctan2(x,z)
        line=np.cos(16*a+1.15*np.sin(4*a+r*23))
        c=mix(rgb('6abcc4'),rgb('d5ecf7'),np.clip(1-r*1.63+.25*line**7,0,1))
        c=mix(c,rgb('efdbf7'),np.exp(-((r-.466)/.023)**2))
        for k in range(4):
            b=k*pi*.5
            d=np.hypot(x-.13*cos(b),z-.13*sin(b))
            c=mix(c,rgb('af70b2'),.94*np.exp(-((d-.073)/.016)**2)*np.clip(30*(r-.066),0,1))
        return c
    m.loft([(0,y,0,r,r,b) for y,r,b in [
        (.036,.006,'body'),(.032,.238,'body'),(.009,.398,'rim'),(-.024,.478,'rim'),
        (-.008,.488,'rim'),(.027,.469,'rim'),(.079,.439,{'rim':.71,'body':.29}),
        (.13,.39,{'rim':.4,'body':.6}),(.18,.312,'body'),(.212,.231,'body'),(.23,.14,'body'),
        (.242,.063,'body'),(.244,.001,'body')]],72,pigment,True,(500,320))
    m.translucent=len(m.xyz)
    for i in range(64):
        a=i*pi/32
        rows=[]
        for t in np.linspace(0,1,6):
            r=.46-.038*t+.011*sin(t*5+i)
            w=.0043-.0021*t
            rows.append((r*cos(a),-.011-t*(.094+.043*sin(i*71)),r*sin(a),w,w,'rim'))
        m.loft(rows[::-1],5,'e5dff8')
    for i in range(4):
        a=i*pi/2+.31
        bone='oral'+str(i)
        m.pivot(bone,'body',.09*cos(a),.018,.09*sin(a))
        rows=[]
        for t in np.linspace(0,1,28):
            r=.074+.055*t+.02*sin(9*t+i)+.008*cos(52*t)
            w=.028+.021*cos(7*t)**2
            rows.append((r*cos(a+t),.06-t*(.423+.053*sin(i*4)),r*sin(a+t),w,.019+.014*sin(40*t)**2,bone))
        m.loft(rows[::-1],10,'cebae6')
    return m


def current(key,clip,t):
    phase=t*2*pi
    out={}
    pulse=.5-.5*cos(phase)
    force={'drift':.59,'idle':.63,'rest':.41,'swim_fast':1.25}.get(clip,.92)
    if key==J:
        s=pulse*force
        out['rim','scale']=(1-.23*s,1+.14*s,1-.23*s)
        out['rim','translation']=(0,-.086*s,0)
        out['body','translation']=(0,.069*s,0)
        for i in range(4):
            a=.12*force*sin(phase-.7+i*pi*.5)
            out['oral'+str(i),'rotation']=(sin(a),0,0,cos(a))
    else:
        feeding=clip in ('water_forage','eat','forage')
        out['mantle','scale']=(1+.09*force*pulse,1-.06*force*pulse,1+.082*force*pulse)
        for i in range(8):
            angle=(i+.5)*pi/4
            for j in range(3):
                bend=.5*force*(.079+.122*j)*sin(phase-.82*j+1.53*i)
                if feeding:bend+=.084*pulse*(j+1)
                out['arm'+str(i)+str(j),'rotation']=(-sin(angle)*sin(bend),0,cos(angle)*sin(bend),cos(bend))
    return out

if __name__=='__main__':
    for k in [O,J]:
        model=octopus() if k==O else jelly()
        model.save(lambda c,t:current(k,c,t),[(c,round(n*1.63)) for c,n in CLIPS.items()],'Invertebrates')
    inventory([O,J],'Pond Journal original invertebrates')
    for k in KEYS[2:]:
        reptile(k).save(lambda c,t:movement(k,c,t),[(c,round(n*{M:1.83,P:1.59,I:1.12}[k])) for c,n in CLIPS.items()],'Ancient ocean')
    inventory(KEYS[2:],'Pond Journal original ancient ocean')
