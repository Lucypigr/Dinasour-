"""Sea turtle carapaces, scutes and articulated swimming strokes, +Z anterior."""
from math import sin,cos,pi
import numpy as np
from savanna_rig import Skin,rgb
from remaster_pelagic import span,mix
from remaster_reef import CLIPS,inventory

KEYS=('green_sea_turtle','hawksbill')

def carapace(hawk):
    def paint(x,y,z,u,v):
        # A central vertebral series and four costals per side. Distances
        # to adjacent plates provide the pale growing lip and dark suture.
        s=x/.32
        t=(z+.063)/.411
        r=np.hypot(s,t)
        h=np.arctan2(s,t)
        seam=np.full_like(s,4.)
        dist=seam.copy()
        grain=seam.copy()
        for i,(a,b) in enumerate([(0,t) for t in [-.68,-.34,0,.35,.69]]+
                [(side*w,t) for side in [-1,1] for w,t in [(.38,-.54),(.52,-.18),(.52,.22),(.37,.55)]]):
            dx,dy=(s-a)*.8,t-b
            d=np.hypot(dx,dy)
            theta=np.arctan2(dx,dy+.09)
            seam=np.minimum(seam,np.maximum(dist,d))
            grain=np.where(d<dist,.49+.14*np.sin(19*theta+i)+.12*np.sin(45*theta+np.sin(7*theta))+.095*np.sin(79*d+1.5*np.sin(theta*5))+.11*np.cos(i*9),grain)
            dist=np.minimum(dist,d)
        rim=r>.855
        line=np.where(rim,np.abs(np.sin(12*h))*.19,seam-dist)
        line=np.minimum(line,abs(r-.855))
        if hawk:
            grain+=.17*np.sin(33*s+7*np.sin(11*t)+np.sin(90*t))+.11*np.cos(66*t+43*s)
        base=mix(rgb('38221c' if hawk else '3c3927'),rgb('ecac48' if hawk else 'aba263'),grain)
        base=mix(base,rgb('291e13'),.86*np.exp(-(line/.031)**2))
        base=mix(base,rgb('f1d18e'),.88*np.exp(-(line/.0085)**2))
        return mix(base,rgb('e7cd90'),np.clip((-y-.008)*110,0,1))
    return paint


def skin(hawk):
    def paint(x,y,z,u,v):
        # Staggered scales in rest coordinates retain their shape in motion.
        s=(x+.36*y+.003*np.sin(137*z))*34
        t=(z+.55*y+.003*np.sin(107*x))*33
        s+=np.floor(t)*.5
        f=np.maximum(np.hypot((s%1)-.5,((t%1)-.5)*.42),abs((t%1)-.5))
        seed=np.sin(np.floor(s)*7+np.floor(t)*16)
        b=mix(rgb('57301c' if hawk else '514932'),rgb('b98749' if hawk else '988b56'),.42+.25*seed)
        return mix(b,rgb('efd196'),np.maximum((f-.37)*9,(-.04-y-.10*np.clip((abs(x)-.09)*2.9,0,1))*30))
    return paint


def turtle(hawk):
    m=Skin(KEYS[int(hawk)])
    m.pivot('body',None,0,0,0)
    m.pivot('neck','body',0,0,.228)
    m.pivot('head','neck',0,.01,.352)
    m.pivot('jaw','head',0,-.023,.435)
    m.pivot('tail','body',0,-.024,-.37)
    shell=carapace(hawk)
    scales=skin(hawk)
    m.loft([(0,y,z,w,d,'body') for y,z,w,d in [
        (-.105,-.05,.048,.07),(-.093,-.05,.18,.27),(-.057,-.064,.259,.352),
        (-.021,-.064,.311,.405),(-.008,-.064,.32,.411),(.007,-.064,.32,.411),
        (.021,-.055,.305,.381),(.051,-.045,.28,.355),(.088,-.041,.231,.303),
        (.119,-.045,.166,.233),(.142,-.05,.104,.158),(.153,-.06,.05,.077),
        (.156,-.06,.0003,.0003)]],80,shell,True,(610,398))
    if hawk:
        # Posterior narrowing and overlapping serrated marginal shields.
        for i,(x,y,z) in enumerate(m.xyz):
            rear=np.clip((-z-.04)*2.35,0,1)
            edge=np.clip(1-abs(y)*21,0,1)
            lip=rear*edge*(.5+.5*cos(24*np.arctan2(x,z+.064)))
            m.xyz[i]=(x*(.925-.27*rear+.105*lip),y+.008*lip,z-.029*lip)
    m.loft([(0,y,z,w,d,b) for z,y,w,d,b in [
        (.17,-.029,.096,.059,'body'),(.265,-.025,.074,.061,'neck'),
        (.329,-.013,.058,.052,{'neck':.6,'head':.4}),(.38,.002,.071,.069,'head'),
        (.42,.009,.071,.071,'head'),(.457,.003,.059,.061,'head'),(.481,-.001,.043,.047,'head'),
        (.502,-.012,.021 if hawk else .036,.031,'head')]],28,scales,res=(244,164))
    m.loft([(0,y,z,w,d,'head') for z,y,w,d in [(.467,-.007,.048,.026),(.498,-.014,.039,.025),
        (.532 if hawk else .51,-.023,.022 if hawk else .03,.022),(.536 if hawk else .511,-.047 if hawk else -.033,.012,.016),(.537 if hawk else .512,-.061 if hawk else -.034,.004,.005)]],18,'b88642' if hawk else 'b2a270')
    m.oval((0,-.045,.468),(.045,.021,.045),'jaw','e1c689',16)
    m.loft([(0,-.043,z,w,w*.7,b) for z,w,b in [(-.519,.003,'tail'),(-.467,.024,'tail'),(-.382,.038,'body'),(-.31,.03,'body')]],14,'8c8055')
    for side,q in [('L',-1),('R',1)]:
        for c,r in [('bf995b',.021),('141821',.016)]:
            m.oval((q*(.062 if r>.02 else .068),.025,.441),(r*.63,r,r),'head',c,14)
        m.oval((q*.077,.031,.447),(.003,)*3,'head','fcf9db',8)
        m.oval((q*.019,.008,.493),(.005,.005,.008),'head','332a20',8)
        m.pivot(side,'body',q*.147,-.04,.183)
        m.pivot(side+'tip',side,q*.348,-.061,.114)
        m.pivot(side+'hind','body',q*.127,-.047,-.29)
        span(m,[(q*x,y,z,h,d,b) for x,y,z,h,d,b in [
            (.086,-.044,.194,.038,.065,side),(.19,-.044,.212,.042,.076,side),
            (.252,-.038,.211,.032,.069,side),(.33,-.056,.165,.026,.093,{side:.72,side+'tip':.28}),
            (.391,-.074,.104,.022,.109,side+'tip'),(.452,-.092,.023,.017,.089,side+'tip'),
            (.504,-.107,-.072 if not hawk else -.096,.012,.055,side+'tip'),(.524,-.112,-.152 if not hawk else -.189,.004,.009,side+'tip')]],scales,(210,124))
        span(m,[(q*x,-.066,z,h,d,side+'hind') for x,z,h,d in [
            (.088,-.27,.027,.061),(.148,-.329,.033,.104),(.204,-.381,.026,.103),
            (.252,-.399,.014,.072),(.267,-.422,.006,.035)]],scales,(150,90))
    return m


def movement(clip,t):
    out={}
    p=2*pi*t
    def rotate(j,axis,a):
        q=[0,0,0,cos(a/2)]
        q[axis]=sin(a/2)
        out[j,'rotation']=q
    feeding=clip in ('eat','water_forage','forage','drink')
    crawl=clip in ('walk','run','bottom_walk')
    rest=clip in ('bask','rest')
    force={'idle':.35,'drift':.19,'swim_fast':1.18}.get(clip,.87)
    pulse=.5-.5*cos(p)
    rotate('body',0,pulse*{'surface':-.16,'dive':.18}.get(clip,0 if rest or crawl else .035))
    rotate('neck',0,(-.21 if rest else .39 if feeding else .07)*pulse)
    rotate('head',1,(.04 if feeding else .18)*sin(p))
    rotate('jaw',0,(.27 if feeding else .02)*pulse)
    rotate('tail',1,.18*sin(p))
    for side,q in [('L',-1),('R',1)]:
        a=p+(pi if q<0 and crawl else 0)
        if rest or crawl:
            rotate(side,1,q*(.35*sin(a) if crawl else .03*sin(p)))
            rotate(side+'tip',2,q*(.14+.09*sin(a-.4) if crawl else .13))
        else:
            rotate(side,2,q*force*.78*sin(a))
            rotate(side+'tip',2,q*force*.49*sin(a-1.23))
        rotate(side+'hind',1,q*(.29 if crawl else .04 if rest else .15)*sin(a-2.36))
    return out


if __name__=='__main__':
    for key in KEYS:
        turtle(key==KEYS[1]).save(movement,[(c,round(n*(1.38 if key==KEYS[1] else 1.6))) for c,n in CLIPS.items()],'Turtles')
    inventory(KEYS,'Pond Journal original sea turtles')
