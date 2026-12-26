"""Pond Journal. Thoracic profiles, facial discs, raised train and flight feathers."""
from math import sin,cos,pi
import numpy as np
from savanna_rig import Skin,rgb,png
from pathlib import Path
from remaster_pelagic import mix
from remaster_canopy import finish,generate,quaternion,CLIPS

PEA,EAGLE,SNOW,BARN=KEYS=('indian_peafowl','bald_eagle','snowy_owl','barn_owl')
# Half span, tail, dorsal, ventral, scapular, primaries, rectrices
SPEC={
 PEA:(.61,.227,'307f63','164078','87694c','853d22','36513e'),
 EAGLE:(.846,.205,'493a32','5b4434','5a4636','241e21','f8f1df'),
 SNOW:(.784,.148,'d7d7cd','f9f7ed','ece9de','cdc9be','eeede5'),
 BARN:(.782,.139,'a67243','fff2db','b78044','775437','a77c57')}


def paint(k,wing=False):
    half,_,back,breast,cover,tip,_=SPEC[k]
    def feathers(x,y,z,u,v):
        t=np.abs(x)/half
        s=t*17 if wing else u*21
        a=z*25 if wing else v*11
        r=s+np.floor(a)*.5
        scallop=np.sin(pi*r)**2
        line=a-.28*scallop
        seed=np.sin(17*np.floor(r)+7*np.floor(a))
        if wing:
            c=mix(rgb(cover),rgb(tip),np.maximum((t-.65)*10,(-.042-z)*40))
        else:
            c=mix(rgb(breast),rgb(back),.5+35*(y-.236-z*.36))
        if k==SNOW:
            c=mix(c,rgb('443730'),(line%1>.81)*(scallop>.32)*(seed>-.48)*.93)
        if k==BARN:
            c=mix(c,rgb('5c4639'),((r%1-.5)**2+(a%1-.5)**2<.012)*.87)
            if wing:
                c=mix(c,rgb('ece1ce'),.58*(1-t)+.23*np.cos(54*t+6*z))
        if k==PEA and wing:
            c=mix(c,rgb('e9d8af'),(.5+.48*np.cos(255*z+4*np.cos(81*t)))*(t<.6))
        return c*(.93+.055*seed+.045*np.sin(35*r+10*a)+.062*np.sin(2*pi*line))[...,None]
    return feathers


def train(m):
    # Each rachis carries its own ocellus. Layers are set back so the smaller
    # anterior coverts do not occlude the longer feathers when the screen rises.
    start=len(m.faces)
    def eye(x,y,z,u,v):
        d=np.hypot(x/.035,(z+.77)/.046)
        c=mix(rgb('28634a'),rgb('86a042'),.52+.32*np.cos(420*z+354*abs(x)))
        for radius,color in [(1.,'775635'),(.88,'cf9c47'),(.73,'12a99c'),(.55,'105dac'),(.38,'11173e')]:
            c=mix(c,rgb(color),(radius-d)*55)
        return c
    # Cache a textured island once, then reference it for every quill.
    seed=len(m.xyz)
    m.loft([(0,0,z,w,.0018,'tail') for z,w in
            [(-.843,.002),(-.82,.027),(-.775,.043),(-.717,.039),(-.65,.025),(-.46,.016),(-.20,.004),(-.144,.003)]],8,eye,res=(144,208))
    template=np.array(m.xyz[seed:])
    uv=m.uv[seed:]
    faces=np.array(m.faces[start:])-seed
    for arr in [m.bind,m.weights,m.xyz,m.uv]:del arr[seed:]
    del m.faces[start:]
    for tier,count in enumerate([27,21,15,11]):
        for i in range(count):
            name='quill%d_%d'%(tier,i)
            ratio=2*i/(count-1)-1
            m.pivot(name,'body',ratio*.021,.219-tier*.005,-.144+tier*.013)
            coords=template.copy()
            coords[:,0]+=ratio*.021
            coords[:,1]+=.219-tier*.005
            coords[:,2]=(coords[:,2]+.144)*(1-.153*tier-.103*ratio**2)-.144+tier*.013
            m.faces.extend((faces+len(m.xyz)).tolist())
            m.xyz.extend(coords.tolist())
            m.uv.extend(uv)
            m.bind.extend([[m.joints[name][0],0,0,0]]*len(coords))
            m.weights.extend([[1,0,0,0]]*len(coords))
    m.train=(start,len(m.faces))


def build(k):
    m=Skin(k)
    owl=k in (SNOW,BARN)
    peacock=k==PEA
    eagle=k==EAGLE
    half,tail,back,breast,cover,primary,rect=SPEC[k]
    cy,cz,r={PEA:(.462,.207,.045),EAGLE:(.349,.151,.069),
             SNOW:(.352,.105,.103),BARN:(.354,.115,.094)}[k]
    for name,parent,y,z in [('body',None,.208,0),('neck','body',.246,.086),
                           ('head','neck',cy-.033,cz-.018),('jaw','head',cy-.019,cz+r*.78),
                           ('tail','body',.208,-.144),('crest','head',cy+r*.8,cz)]:
        m.pivot(name,parent,0,y,z)
    width=1.13 if owl else 1.04 if eagle else .88
    m.loft([(0,y,z,w*width,h,b) for z,y,w,h,b in [
        (-.19,.201,.019,.021,'body'),(-.135,.202,.065,.067,'body'),
        (-.08,.215,.086,.093,'body'),(-.016,.226,.096,.114,'body'),
        (.056,.237,.095,.123,'body'),(.111,.247,.079,.101,{'neck':.23,'body':.77}),
        (.148,.266,.057,.071,'neck'),(.165,.278,.026,.044,'neck')]],22,paint(k),res=(320,196))
    if peacock:
        m.loft([(0,y,z,w,d,j) for y,z,w,d,j in [
            (.209,.109,.046,.054,'body'),(.259,.11,.068,.076,'neck'),(.31,.133,.055,.058,'neck'),
            (.36,.157,.039,.041,'neck'),(.409,.166,.03,.035,'neck'),(.454,.19,.029,.036,'head')]],
            18,lambda x,y,z,u,v:mix(rgb('10308c'),rgb('0096a7'),.34+.41*np.cos(6.28*u)+.16*np.sin(87*u)),True)
        for i in range(-3,4):
            x=i*.005
            m.oval((x,cy+.067,cz-.034),(.0012,.033,.012),'head','322821',8,-.032)
            m.oval((x*1.35,cy+.098,cz-.047),(.005,.011,.006),'head','006e98',8)
        train(m)
    elif eagle:
        m.loft([(0,y,z,w,h,j) for y,z,w,h,j in [
            (.213,.115,.052,.057,'neck'),(.264,.108,.086,.088,'neck'),(.31,.123,.074,.073,'neck'),
            (.364,.152,.055,.06,'head')]],18,'ece7d8',True)
    def mask(x,y,z,u,v):
        a=(np.abs(x)/r)
        b=(y-cy)/r
        if peacock:
            return mix(rgb('095094'),rgb('fff4dc'),(np.abs(b-.04)-.105)*14*(z>cz-.018)*(b>-.45)*(b<.48))
        if eagle:
            return mix(rgb('eae4d9'),rgb('fff9ed'),.66+.25*np.cos(96*u))
        c=mix(rgb(back),rgb('fff6e6'),.24+.054*np.sin(u*289+v*32)+.083*np.sin(29*v+np.cos(u*76)))
        d=np.hypot(a*.95,b+.28-.82*a+.58*a*a) if k==BARN else np.hypot(a-.34,b)*1.11
        border=.837 if k==BARN else .665
        rim=(z>cz)*(d<border+.072)
        c=mix(c,rgb('885629' if k==BARN else 'c4beb3'),rim*1.)
        c=mix(c,rgb('fff4e3' if k==BARN else 'f8f6ef'),rim*(border-d)*38)
        return mix(c,rgb('68543e'),.46*np.exp(-((a-.4)**2+(b-.067)**2)*18)*(z>cz))
    m.loft([(0,cy,cz+r*sin(t),r*cos(t),r*cos(t),'head')
            for t in np.linspace(-1.56,1.56,21)],28,mask,res=(340,204))
    for side in [-1,1]:
        x,y,z=(.405,.062,.893) if owl else (.84,.105,.492)
        eye=.194 if owl else .153
        for offset,factor,col in [(0,1.17,'2b211c'),(.04,1,'f5c127' if k==SNOW or eagle else '332318'),
                                  (.154,.63 if k==SNOW or eagle else .92,'101015')]:
            m.oval((side*(x+offset*(not owl))*r,cy+y*r,cz+(z+offset*owl)*r),
                   (r*eye*factor,r*eye*factor,r*eye*factor*.69),'head',col,14)
        m.oval((side*x*r,cy+(y+.063)*r,cz+(z+.24)*r),(.0024,.0024,.0024),'head','ffffff',8)
        if eagle:
            m.oval((side*.055,cy+.019,cz+.034),(.013,.008,.035),'head','efecda',10,-.005)
    ink='ecab25' if eagle else '332d2c' if k==SNOW else 'a58b6a'
    profile=[(.68,.03,.48,.31),(1.13,.01,.45,.33),(1.6,-.03,.33,.28),
             (1.86,-.23,.234,.22),(1.91,-.52,.102,.155),(1.77,-.68,.025,.026)] if eagle else (
             [(.8,-.075,.135,.12),(1.079,-.14,.116,.142),(1.16,-.31,.08,.102),(1.09,-.52,.01,.01)] if owl else
             [(.7,-.12,.31,.21),(1.31,-.145,.21,.157),(1.91,-.32,.014,.02)])
    m.loft([(0,cy+y*r,cz+z*r,w*r,h*r,'head') for z,y,w,h in profile],14,ink)
    m.oval((0,cy-r*.258,cz+r*1.04),(r*.249,r*.14,r*.48) if not owl else (r*.07,r*.07,r*.079),'jaw',ink,10)
    for i in range(-4,5):
        m.oval((i*.014,.189,-.143-tail*.47),(.018,.005,tail*(.5-.013*abs(i))),'tail',rect,10,.011)

    reach={PEA:.83,EAGLE:.64,SNOW:.83,BARN:.83}[k]
    def gesture(out,clip,t,air,bow):
        # Crouch into the feeding strike without driving the feet through soil.
        if bow:
            dip=(bow/reach)*{PEA:.059,EAGLE:.049,SNOW:.048,BARN:.052}[k]
            out['body','translation']=np.array(out['body','translation'])-[0,dip,0]
            for side in 'LR':
                out['leg'+side,'translation']+=np.array([0,dip*cos(.76*bow),-dip*sin(.76*bow)])

        p=t*2*pi
        for side in 'LR':
            out['wing'+side,'translation']=(0,.018*bow,0)
        if owl:
            turn=.86 if clip in ('alert','idle','perch') else .28
            out['head','rotation']=quaternion(.56*bow-.18*air,turn*sin(p) if clip!='rest' else 1.29,.16*cos(p) if clip=='alert' else 0)
        if peacock:
            spread=sin(t*pi)**.62 if clip=='court' else 0
            for tier,count in enumerate([27,21,15,11]):
                for i in range(count):
                    ratio=2*i/(count-1)-1
                    angle=ratio*1.44*spread
                    out['quill%d_%d'%(tier,i),'rotation']=quaternion(
                        -.185+.052*tier-.22*air+.11*(clip=='rest')+spread*(1.57-.026*tier),
                        -.039*ratio*(1-spread),angle+.009*sin(6*p+i)*spread)
    finish(m,SPEC[k],folded=.63 if peacock else .48 if eagle else .41,
           leg_color='efb334' if eagle else 'b99f80' if owl else '73665c',
           reach=reach,
           wing_pattern=paint(k,True),action=gesture,
           durations=dict(CLIPS,flap=14 if eagle else 11,court=78 if peacock else 42))


    if peacock:
        tex=m.tex[:m.sheet_height()].astype(float)
        red,green,blue=tex.transpose(2,0,1)
        plumage=(blue>red*1.22)|(green>red*1.34)
        brown=mix(rgb('684c39'),rgb('cea876'),(green+blue)/450)
        jade=mix(rgb('234238'),rgb('498170'),green/175)
        tex[plumage]=mix(brown,jade,np.clip((green-78)/23,0,1))[plumage]
        Path('art/peahen.png').write_bytes(png(tex.astype('uint8')))


if __name__=='__main__':
    generate(KEYS,build,'tools/remaster_plumage.py')
