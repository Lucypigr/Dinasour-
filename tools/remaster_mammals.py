"""Five original marine mammals. Coordinates in body lengths, nose along +Z."""
from math import sin,cos,pi
import numpy as np
from savanna_rig import Skin,rgb
from remaster_reef import CLIPS,inventory
from remaster_pelagic import mix,span

D,G,L,S,O=KEYS='bottlenose_dolphin dugong california_sea_lion ringed_seal sea_otter'.split()
BACK=['456479','807975','62412c','747f82','583829']
BELLY=['e6eae4','c4b7a6','bd9061','dcddd4','ad8a62']
INK='1a181a'
# z, spine height, lateral radius, vertical radius
PROFILES={
 D:[(-49,1,1,1),(-42,1,2,3),(-33,0,3,4),(-21,0,5,6),(-8,0,7,8),(4,0,8,9),(14,0,8,9),(23,0,7,8),(29,1,7,7),(34,1,6,6),(38,0,5,5),(40,-1,4,3),(45,-2,3,2),(49,-2,2,1.6),(50,-2,.6,.6)],
 G:[(-48,0,1,1),(-40,0,3,3),(-30,0,5,5),(-20,0,8,8),(-9,0,11,10),(3,0,12,12),(14,0,12,12),(24,0,10,10),(30,0,9,9),(36,-1,9,9),(42,-3,8,8),(46,-5,7,7),(49,-6,5,5),(50,-6,2,3)],
 L:[(-31,-4,2,2),(-24,-3,5,5),(-16,-2,7,7),(-6,-1,9,9),(6,0,10,10),(15,1,10,11),(20,3,9,11),(26,6,7,9),(31,9,6,7),(35,11,6,7),(39,12,6,7),(42,11,5,5),(47,10,4,3),(49,10,2,2)],
 S:[(-31,-4,2,2),(-26,-3,6,5),(-19,-2,9,8),(-9,-1,11,10),(3,0,13,11),(14,0,12,11),(22,1,10,10),(29,2,8,8),(34,4,8,8),(39,5,8,8),(43,5,7,7),(47,4,5,4),(49,4,2,2)],
 O:[(-50,-5,.4,.5),(-45,-5,1,1),(-35,-4,2,2),(-24,-3,3,3),(-18,-2,6,5),(-10,-1,9,8),(3,0,10,10),(15,0,9,10),(23,1,8,9),(29,3,6,7),(34,5,7,8),(39,6,8,8),(43,6,7,7),(47,5,5,5),(49,5,3,3)]}

def coat(k):
    idx=KEYS.index(k)
    def paint(x,y,z,u,v):
        a=np.sin(2*pi*u)
        grain=np.random.default_rng(470).standard_normal(x.shape)
        if k==D:
            a+=.32*np.cos(15*z)-.55*np.exp(-((z-.32)/.06)**2)
        c=mix(rgb(BACK[idx]),rgb(BELLY[idx]),.17-a*.56)
        if k==D:
            c=mix(c,rgb('acc1c8'),.55*np.exp(-((a-.23)/.32)**2))
            c=mix(c,rgb('243642'),.9*np.exp(-((y+.004)/.012)**2-((z-.319)/.062)**2))
        elif k==S:
            # Irregular pale annuli with darker cores, diminishing on the belly.
            s=u*14+.17*np.sin(32*z)+.07*np.sin(75*z)
            t=z*18+.36*np.sin(38*u)+.09*np.sin(120*u)
            r=np.hypot(s%1-.5,t%1-.5)
            f=np.clip((.29-z)*13,0,1)*np.clip(a+.8,0,1)
            c=mix(c,rgb('394852'),f*np.clip((.3-r)*9,0,.84))
            c=mix(c,rgb('ece3ce'),f*.83*np.exp(-((r-.31-.035*np.sin(t*15))/.061)**2))
        elif k in (L,O):
            c=mix(c,rgb('ddc097' if k==O else 'a78158'),np.clip((z-.26)*10,0,1))
        if k in (L,O,S):
            grain=grain*9+5*np.sin(1050*u+np.sin(z*44))
        return c+grain[...,None]
    return paint

def smooth(profile):
    # Corner cutting preserves the taper at both ends without spline overshoot.
    a=np.array(profile,dtype=float)
    for _ in range(2):
        mids=.75*a[:-1]+.25*a[1:]
        ends=.25*a[:-1]+.75*a[1:]
        a=np.vstack([a[0],np.stack([mids,ends],axis=1).reshape(-1,4),a[-1]])
    return a


def rig(k):
    m=Skin(k)
    cet=k in (D,G)
    dark=BACK[KEYS.index(k)]
    m.pivot('body',None,0,0,0)
    m.pivot('lumbar','body',0,0,-.09)
    m.pivot('tail','lumbar',0,-.02,-.24)
    m.pivot('tip','tail',0,-.01,-.405)
    m.pivot('neck','body',0,.02,.22)
    m.pivot('head','neck',0,.04,.32)
    m.pivot('jaw','head',0,-.035 if cet else .04,.38)
    def blend(z):
        joints=['tip','tail','lumbar','body','neck','head']
        a=np.interp(z,[-45,-31,-17,0,25,35],np.arange(6))
        i=min(int(a),4)
        return {joints[i]:1+i-a,joints[i+1]:a-i}
    m.loft([(0,y/100,z/100,w/100,h/100,blend(z)) for z,y,w,h in smooth(PROFILES[k])],32,coat(k),res=(480,512))
    if k==D:
        m.loft([(0,y,z,w,d,'body') for y,z,w,d in [(.064,-.02,.023,.094),(.10,-.022,.018,.055),(.14,-.036,.011,.031),(.168,-.06,.006,.018),(.177,-.084,.002,.003)]],18,dark,True)
        m.oval((0,.079,.284),(.012,.003,.008),'head',INK)
    if k==G:
        m.oval((0,-.105,.43),(.057,.031,.059),'jaw','796359',18)
    for side,sign in [('R',1),('L',-1)]:
        if cet:
            span(m,[(x*sign,y,z,h,d,'tip') for x,y,z,d,h in [(0,0,-.456,.032,.012),(.03,.002,-.461,.047,.014),(.08,0,-.465,.034,.010),(.13,-.005,-.484,.018,.007),(.167,-.014,-.51,.002,.002)]],dark)
        else:
            m.pivot(side+'foot','tail',sign*.028,-.04,-.221 if k==O else -.266)
            span(m,[(sign*x,y,z+(.065 if k==O else 0),h,d,side+'foot') for x,y,z,d,h in [(.002,-.05,-.351,.115,.007),(.026,-.046,-.348,.149,.02),(.055,-.048,-.40,.078,.014),(.085,-.05,-.429,.055,.01),(.099,-.056,-.45,.018,.004)]],'49382f' if k==O else dark)
        size={D:.159,G:.171,L:.222,S:.115,O:.046}[k]
        base=.058 if k==D else .079
        m.pivot(side,'body',sign*base,-.028,.17)
        if k==O:
            paw=side+'paw'
            m.pivot(paw,side,sign*.092,-.083,.202)
            m.oval((sign*.091,-.062,.18),(.028,.036,.056),side,'674735',16,-.02)
            m.oval((sign*.09,-.086,.231),(.023,.021,.032),paw,'36261d',14)
            for f in range(5):
                m.oval((sign*(.073+.008*f),-.088,.253-.002*abs(f-2)),(.005,.008,.014),paw,'453029',8)
        else:
            span(m,[(sign*(base+size*t),y,z,h,d,side) for t,y,z,d,h in [
            (-.14,-.023,.168,.043,.021),(.12,-.046,.147,.055,.019),
            (.5,-.069,.116,.046,.015),(.88,-.081,.064,.027,.01),(1,-.082,.034,.006,.004)]],
            '412d25' if k==L else dark)

        ex,ey,ez,r={D:(.063,0,.324,.009),G:(.079,-.009,.389,.009),
                    L:(.047,.123,.424,.014),S:(.052,.069,.431,.018),O:(.054,.079,.432,.014)}[k]
        m.oval((sign*ex,ey,ez),(r,r,r),'head',INK,14)
        m.oval((sign*(ex+r*.6),ey+r*.4,ez+r*.65),(r*.17,)*3,'head','f6eee3',8)
        if k in (L,O):
            m.oval((sign*.068,ey-.003,.351),(.015,.024,.012 if k==L else .021),'head',dark,12)
        if k==D:
            m.oval((.015*sign,-.025,.441),(.014,.002,.053),'head','273742',12)
        elif k==G:
            m.oval((sign*.023,.019,.432),(.009,.005,.011),'head',INK)
        else:
            y=ey-.026
            m.oval((sign*.022,y,.467),(.028,.024,.026),'head','d8bb97' if k!=S else 'd5d2bf',16)
        if k!=D:
            y=-.074 if k==G else ey-.026
            for i in range(6):
                span(m,[(sign*x,y+dy,.482+dz,.00068*w,.00068*w,'head')
                        for x,dy,dz,w in [(.029,.002*i,.001,1),(.057,.004*i-.01,.009,1),
                                            (.088,.006*i-.026,-.008*i,.24)]],'eedcc0',segments=5)
    if not cet:
        m.oval((0,ey-.014,.488),(.022,.014,.012),'head',INK,16)
        m.oval((0,ey-.042,.457),(.033,.014,.029),'jaw',dark,14)
    elif k==D:
        m.oval((0,-.032,.448),(.026,.01,.049),'jaw','b2bfc3',14)
    return m


def motion(k,clip,t):
    p=2*pi*t
    out={}
    def rotate(joint,axis,a):
        q=[0,0,0,cos(a/2)]
        q[axis]=sin(a/2)
        out[joint,'rotation']=q
    feed=clip in ('eat','forage','water_forage','drink')
    land=clip in ('walk','bask','rest','bottom_walk') and k in (S,O,L)
    power=dict(bask=.055,rest=.08,idle=.38,swim_fast=1.25,drift=.23).get(clip,.88)
    pulse=.5-.5*cos(p)
    rotate('body',0,0 if land else {'dive':.19,'surface':-.16}.get(clip,.09 if feed else .027)*pulse)
    rotate('neck',0,(-.29 if k==L else -.12) if land else (.21 if feed else .045)*power*sin(p))
    rotate('head',1,(.18 if land or clip=='social' else .045)*sin(p))
    rotate('jaw',0,(.23 if feed else .023)*pulse)
    axis=1 if k==S and not land else 0
    strength=power*(.27 if land or k==L else 1)
    for i,j in enumerate(['lumbar','tail','tip']):
        rotate(j,axis,strength*(.14+.085*i)*sin(p-1.12*i))
    for side,sign in [('R',1),('L',-1)]:
        stroke=p+(pi if sign==1 and (k==O or land) else 0)
        amp=.18 if land else {G:.27,D:.12,L:.76,S:.16,O:.34}[k]
        rotate(side,2,sign*(-.49*pulse if k==O and feed else amp*power*sin(stroke)+(.065 if land else 0)))
        if k==O:
            rotate(side+'paw',0,-.22-.6*pulse if feed else .16*sin(stroke))
        if k in (L,S,O):
            rotate(side+'foot',axis,power*(.09 if land else .27)*sin(stroke-2.4))
    return out


if __name__=='__main__':
    for k in KEYS:
        rig(k).save(lambda clip,t:motion(k,clip,t),[(c,round(n*(1.55 if k==G else 1.12))) for c,n in CLIPS.items()],'Mammals')
    inventory(KEYS,'Pond Journal original marine mammals')
