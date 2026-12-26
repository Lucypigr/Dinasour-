"""Original shark and manta skins, +Z anterior and +Y dorsal. Run from repo root."""
from math import pi, sin, cos
import numpy as np
from savanna_rig import Skin, rgb
from remaster_reef import inventory, CLIPS

WHALE, REEF, HAMMER, MANTA = KEYS = ('whale_shark', 'blacktip_reef_shark',
                                    'scalloped_hammerhead', 'reef_manta')
DARK='101821'
PALE='e4e4d9'


def mix(a,b,f):
    return a+(b-a)*np.clip(f,0,1)[...,None]


def pattern(key,x,y,z,u,v):
    # Break the longitudinal light bars into irregular rows of pale spots.
    back=rgb({WHALE:'365568',REEF:'837766',HAMMER:'56676a',MANTA:'192b37'}[key])
    col=mix(back,rgb('9daaa8'),np.clip(.33-y*4,0,.6))
    if key==WHALE:
        s=12*u+.11*np.sin(z*19)
        t=z*37+.9*np.sin(np.floor(s)*23)+.12*np.sin(s*2)
        f=(s%1-.5)**2+((t%1-.5)*.91)**2
        light=np.maximum(.31*np.exp(-((z*12%1-.5)/.062)**2),np.clip((.04+.014*np.cos(72*z+4*s)-f)*90,0,1))
        col=mix(col,rgb('f0edd2'),light*.9)
    if key==MANTA:
        col=mix(rgb('192b37'),rgb('a6b9bc'),.94*np.exp(-((z-.184+1.37*(np.abs(x)-.105)**2)/.046)**2-((np.abs(x)-.16)/.107)**2))
    # Local coordinates on each elliptic cross section keep the pale belly continuous.
    a=np.sin(2*pi*u)
    height=a+.29+(.27*np.cos(z*20) if key==REEF else .04*np.sin(z*46))
    return mix(col,rgb(PALE),.5-height*5.8)


def span(mesh,rows,paint,res=(112,112),segments=16):
    # Rotate Y-loft sections onto X, retaining winding and positive dorsal normals.
    start=len(mesh.xyz)
    if callable(paint):
        def dye(x,y,z,u,v):
            return paint(y,-x,z,u,v)
    else:
        dye=paint
    mesh.loft([(-y,x,z,b,d,j) for x,y,z,b,d,j in sorted(rows,key=lambda r:r[0])],
              segments,dye,True,res)
    for i in range(start,len(mesh.xyz)):
        x,y,z=mesh.xyz[i]
        mesh.xyz[i]=(y,-x,z)


def eye(m,x,y,z,r):
    for side in (-1,1):
        m.oval((x*side,y,z),(r*.78,r,r*1.26),'body','263337',12)
        m.oval(((x+r*.35)*side,y,z),(r*.51,r*.79,r*.9),'body','a7925a',12)
        m.oval(((x+r*.61)*side,y,z),(r*.36,r*.62,r*.6),'body','070f16',12)
        m.oval(((x+r*.95)*side,y+r*.26,z+r*.11),(r*.12,r*.21,r*.2),'body',PALE,8)


def weights(z):
    t=np.clip((.09-z)*7.2,0,3)
    return {k:1-abs(i-t) for i,k in enumerate(('body','trunk','tail','fin')) if abs(i-t)<1}


def mouth(m,z,top,low,width,depth):
    # Upper rim stays with the snout. Lower rim travels with the mandible.
    m.loft([(0,y,z+shift,width*r,depth*d,j) for y,shift,r,d,j in [
        (low,-.007,.82,.93,'jaw'),(low+.003,-.004,.93,.99,'jaw'),
        ((top+low)/2,-.003,.94,1.,{'jaw':.5,'body':.5}),
        (top,0,1.,1.,'body')]],20,'28212a',True)


def shark(key):
    m=Skin(key)
    whale=key==WHALE
    hammer=key==HAMMER
    black=key==REEF
    w,h=(.095,.087) if whale else (.063,.071) if hammer else (.069,.078)
    for i,j in enumerate(('body','trunk','tail','fin')):
        m.pivot(j,[None,'body','trunk','tail'][i],0,0,[0,.02,-.12,-.26][i])
    m.pivot('jaw','body',0,-.038,.29)
    # The peduncle narrows into the upper lobe rather than ending in a cone.
    profile=[(-.345,.111,.17,.009),(-.303,.155,.20,.003),(-.266,.21,.26,0),
             (-.193,.32,.36,-.001),(-.105,.47,.53,0),(-.029,.61,.68,.002),
             (.047,.78,.82,.003),(.12,.921,.955,.001),(.184,1,1,0),
             (.247,1,.96,-.002),(.292,.98,.89,-.003)]
    if whale:
        profile += [(.345,.978,.76,-.004),(.39,.93,.6,-.005),(.422,.82,.45,-.007),
                    (.444,.71,.294,-.008),(.455,.55,.136,-.008)]
        eye(m,.083,.001,.395,.0056)
        mouth(m,.43,-.007,-.027,.061,.029)
        m.oval((0,-.027,.42),(.067,.011,.038),'jaw','afbdba',20,.004)
    elif hammer:
        profile += [(.342,.86,.69,-.003),(.387,.79,.46,-.001),(.414,.54,.25,.001)]
        head=[(0,.388,.043,.028),(.027,.39,.05,.031),(.052,.392,.044,.023),
              (.078,.389,.047,.02),(.098,.38,.048,.017),(.119,.367,.047,.017),
              (.137,.353,.039,.019),(.146,.354,.021,.013)]
        span(m,[(s*x,0,z,b,d,'body') for s in (-1,1) for x,z,d,b in head if x or s>0],
             lambda x,y,z,u,v:mix(rgb('59696b'),rgb(PALE),.26-45*y),segments=24)
        eye(m,.144,.001,.37,.007)
    else:
        profile += [(.333,.88,.74,-.002),(.37,.722,.58,0),(.404,.51,.397,.002),
                    (.433,.276,.187,.003),(.445,.054,.048,.004)]
        eye(m,.047,.004,.374,.007)
    if not whale:
        mouth(m,.36,-.019,-.044,.035,.029)
        m.oval((0,-.045,.346),(.041,.012,.04),'jaw',PALE,18,.013)
    m.loft([(0,y,z,a*w,b*h,weights(z)) for z,a,b,y in profile],32,
           lambda *args:pattern(key,*args),res=(256,384))
    for s,side in [(-1,'L'),(1,'R')]:
        m.pivot(side,'body',s*w*.72,-.028,.175)
        for i in range(5):
            z=.283-.014*i
            span_y=h*(.46-i*.025)
            rings=[]
            for t in (-1,-.67,-.33,0,.33,.67,1):
                x=w*(.985+.018*i/4-.128*t*t)
                rings.append((s*x,-.004+t*span_y,z+.005*t*t,.0028,.0027-.0016*t*t,'body'))
            m.loft(rings,7,'263338',True)
        def pectoral(x,y,z,u,v):
            a=np.abs(x)
            base=mix(rgb('667a7d' if not whale else '38596b'),rgb('c2c6bf'),.5+2*np.cos(2*pi*u))
            if black:
                base[a>.197]=rgb(DARK)
            if whale:
                base[(np.sin(x*235)**8*np.cos(z*179)**8)>.26]=rgb('d3d4bf')
            return base
        span(m,[(s*x,y,z,r,d,side) for x,y,z,r,d in [
            (w*.59,-.032,.183,.018,.048),(w*.99,-.037,.16,.015,.067),
            (.114,-.041,.126,.011,.05),(.156,-.049,.094,.008,.039),
            (.191,-.055,.053,.006,.024),(.218,-.062,.018,.003,.013),
            (.228,-.066,.001,.001,.002)]],pectoral)
        span(m,[(s*.019,-.035,-.075,.007,.042,'trunk'),(s*.05,-.048,-.105,.004,.022,'trunk'),
                (s*.061,-.055,-.139,.001,.002,'trunk')],'7c8b8c')
    def sail(rows,joint,tip=2.):
        def color(x,y,z,u,v):
            col=mix(rgb('39576b' if whale else '716e64' if black else '4c6064'),rgb('92a3a4'),.32*np.cos(6.28*u)**2)
            if whale:
                col[np.cos(y*161)**8*np.cos(z*175+y*25)**8>.22]=rgb('b8c6bf')
            if black:
                col[abs(y)>tip-.012]=rgb('dedbc8')
                col[abs(y)>tip]=rgb(DARK)
            return col
        m.loft([(0,y,z,wid,depth,joint) for y,z,wid,depth in sorted(rows)],14,color,True,(96,104))
    shift=-.11 if whale else 0
    sail([(y*(1.23 if hammer else 1),z+shift,b,d) for y,z,b,d in [
        (.047,.097,.016,.065),(.078,.088,.014,.066),(.107,.082,.01,.042),
        (.135,.061,.007,.028),(.164,.036,.004,.014),(.179,.013,.001,.002)]],
        'trunk' if whale else 'body',.142)
    sail([(.018,-.194,.008,.035),(.039,-.204,.006,.021),(.058,-.226,.001,.002)],'tail',.049)
    sail([(-.044,-.238,.001,.001),(-.031,-.214,.006,.017),(-.014,-.19,.008,.03)],'tail',.039)
    sail([(-.112,-.452,.001,.001),(-.09,-.42,.006,.018),(-.05,-.37,.009,.029),
          (-.014,-.338,.011,.041),(.006,-.355,.013,.065),(.041,-.384,.011,.059),
          (.082,-.423,.007,.037),(.113,-.462,.005,.022),(.12,-.48,.003,.026),
          (.148,-.495,.003,.012),(.166,-.522,.001,.002)],'fin',.112)
    return m


def manta():
    m=Skin(MANTA)
    m.pivot('body',None,0,0,0)
    m.pivot('jaw','body',0,-.007,.142)
    m.pivot('tail','body',0,0,-.144)
    m.pivot('tip','tail',0,0,-.351)
    def wing(x,y,z,u,v):
        a=np.abs(x)
        arc=.132-1.37*(a-.105)**2
        white=np.exp(-((z-arc)/.046)**2-((a-.16)/.107)**2)
        col=mix(rgb('192b37'),rgb('a6b9bc'),white*.94)
        edge=.5+np.cos(2*pi*u)*6
        return mix(col,rgb('eaece4'),edge)
    m.loft([(0,0,z,a,h,'body') for z,a,h in [
        (-.178,.018,.008),(-.137,.056,.021),(-.072,.09,.04),(.004,.109,.055),
        (.089,.122,.058),(.161,.113,.046),(.199,.092,.032),(.224,.077,.017)]],
        32,lambda *args:pattern(MANTA,*args),res=(192,220))
    mouth(m,.202,.002,-.022,.068,.026)
    m.oval((0,-.021,.193),(.08,.009,.033),'jaw',PALE,20,.005)
    eye(m,.095,.003,.198,.009)
    for s,k in [(-1,'L'),(1,'R')]:
        m.pivot(k,'body',.079*s,0,0)
        m.pivot(k+'2',k,.232*s,0,0)
        m.pivot(k+'3',k+'2',.388*s,0,0)
        m.pivot(k+'horn','body',s*.08,0,.196)
        rows=[]
        for i in range(24):
            t=i/23
            a=.047+.456*t
            lead=.184-.144*t-.144*t*t
            rear=-.15+.108*sin(pi*t*.95)-.005*t
            r=(lead-rear)*.5*(1-.77*t**14)
            j=np.clip((a-.079)/.154,0,2.99)
            blend={b:1-abs(n-j) for n,b in enumerate(['body',k,k+'2',k+'3']) if abs(n-j)<1}
            rows.append((s*a,-.007+.028*t*t,(lead+rear)/2,.003+.041*(1-t)**1.62,r,blend))
        span(m,rows,wing,(144,208),20)
        m.loft([(s*a,y,z,w,h,k+'horn') for a,y,z,w,h in [
            (.077,-.005,.188,.025,.021),(.08,-.012,.22,.02,.018),(.076,-.02,.249,.016,.014),
            (.065,-.012,.277,.014,.01),(.059,.001,.289,.007,.005)]],14,'405561')
        for i in range(5):
            m.oval((s*.049,-.052,.113-i*.025),(.029,.002,.003),'body','51605f',10)
    m.loft([(0,y,z,b,d,'body') for y,z,b,d in [
        (.012,-.108,.011,.044),(.032,-.112,.008,.023),(.054,-.142,.001,.001)]],10,'2c4049',True)
    m.loft([(0,0,z,r,r,'tip' if z<-.35 else 'tail') for z,r in [
        (-.609,.001),(-.47,.003),(-.369,.004),(-.331,.005),(-.239,.007),(-.156,.012),(-.12,.02)]],10,'273b42')
    return m


def movement(key,clip,t):
    out={}
    def bend(joint,axis,r):
        q=[0,0,0,cos(.5*r)]
        q[axis]=sin(.5*r)
        out[joint,'rotation']=q
    phase=t*2*pi
    feeding=clip in ('eat','drink','forage','water_forage')
    force={'drift':.32,'rest':.26,'bask':.25,'run':1.28,'swim_fast':1.27,'idle':.57}.get(clip,.95)
    pulse=.5-.5*cos(phase)
    pitch={'dive':.20,'surface':-.18}.get(clip,.105 if feeding else .023)
    bend('body',0,pulse*pitch)
    bend('jaw',0,pulse*(.228 if feeding else .035))
    ray=key==MANTA
    for sign,j in [(-1,'L'),(1,'R')]:
        if ray:
            for n,suffix in enumerate(['','2','3']):
                bend(j+suffix,2,sign*force*[.47,.41,.28][n]*sin(phase-.87*n))
            bend(j+'horn',1,sign*(.37 if feeding else .086)*pulse)
        else:
            bend(j,2,sign*(.09*force*sin(phase+.5)+.02))
    if ray:
        bend('tail',1,.085*sin(phase-.65))
        bend('tip',1,.164*sin(phase-1.7))
    else:
        for n,j in enumerate(['trunk','tail','fin']):
            bend(j,1,force*[.128,.253,.345][n]*sin(phase-.98*n))
    return out


if __name__=='__main__':
    for key in KEYS:
        model=manta() if key==MANTA else shark(key)
        scale={MANTA:1.86,WHALE:2.1,REEF:1.08,HAMMER:1.34}[key]
        model.save(lambda clip,t:movement(key,clip,t),
                   [(name,round(n*scale)) for name,n in CLIPS.items()],'Pelagic')
    inventory(KEYS,'Pond Journal original pelagic')
