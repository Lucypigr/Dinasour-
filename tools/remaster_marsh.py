"""Original southern rockhopper and greater flamingo, in metres, Z forward."""
from math import pi,cos,sin,atan2,acos,hypot
import numpy as np
from remaster_canopy import quaternion,CLIPS
from remaster_waders import WET
from remaster_pelagic import mix
from savanna_rig import Skin,rgb
import json,hashlib
from pathlib import Path

CLIPS={k:CLIPS[k] for k in ('idle','walk','eat','run','drink','rest','alert','social','forage')}
CLIPS.update(WET)


def rockhopper():
    m=Skin('rockhopper')
    m.pivot('body',None,0,.19,0)
    m.pivot('mantle','body',0,.19,0)
    m.pivot('head','mantle',0,.337,.028)
    m.pivot('jaw','head',0,.383,.102)
    m.pivot('tail','mantle',0,.095,-.071)
    def coat(x,y,z,u,v):
        speck=np.random.default_rng(471).normal(0,4,x.shape)
        charcoal=mix(rgb('0e141e'),rgb('41515d'),.56+np.sin(6.28*u)*.25+.038*np.cos(179*v+np.sin(221*u)*3))
        bib=mix(rgb('c1c4c4'),rgb('fffdf3'),.36+z*6)
        return mix(charcoal,bib,((z+.013)-(y-.14)**2*2.8+speck*.00024)*144)+speck[...,None]
    m.loft([(0,y,z,w,d,'mantle') for y,z,w,d in [
        (.054,-.019,.03,.051),(.072,-.023,.062,.085),(.121,-.019,.095,.103),
        (.178,-.013,.099,.112),(.245,.001,.094,.108),(.287,.006,.086,.093),
        (.33,.016,.075,.077),(.37,.026,.06,.058)]],32,coat,True,(512,384))
    m.oval((0,.394,.036),(.077,.079,.083),'head','151a21',24)
    m.oval((0,.346,.033),(.071,.057,.074),'head','171b24',18)
    for lower in (0,1):
        m.loft([(0,.383+(-1 if lower else 1)*height-down,z,w,height,'jaw' if lower else 'head')
                for z,w,height,down in [(.092,.034,.018,0),(.123,.029,.015,0),
                       (.156,.019,.012,.002),(.172,.014,.008,.006),(.179,.002,.001,.013)]],
               16,'af4828' if lower else 'dc6933')
    for s,t in [(-1,'L'),(1,'R')]:
        for x,r,c in [(.058,.014,'27252a'),(.064,.011,'b23e1e'),(.069,.007,'160d11'),(.073,.003,'fff5df')]:
            m.oval((x*s,.402+(.004 if r<.004 else 0),.08),(r*.63,r,r),'head',c,14)
        # Narrow golden eyebrow separates into long lateral crest plumes.
        for i in range(10):
            a=i/9
            m.loft([(s*x,y,z,w,d,'head') for x,y,z,w,d in [
                (.09+.036*a,.369+.104*a,-.101+.031*a,.0007,.0007),
                (.092+.018*a,.424+.048*a,-.051,.003,.005),
                (.073,.436+.019*a,.025,.005,.006),
                (.051,.433+.008*a,.085,.006,.004),
                (.026,.434,.105,.002,.002)]],8,'e5a62a' if i%3 else 'ffda53')
        for j in range(6):
            m.loft([(s*(.009*j+.007),y,z,w,w,'head') for y,z,w in [
                (.488-.003*j,-.067,.001),(.455,.002,.012),(.423,.051,.013)]],8,'222933')
        m.pivot('flipper'+t,'mantle',s*.076,.289,.02)
        m.loft([(s*x,y,z,w,d,'flipper'+t) for x,y,z,w,d in [
            (.128,.069,-.063,.003,.004),(.119,.115,-.032,.008,.023),(.107,.196,-.008,.012,.042),
            (.097,.25,.01,.014,.043),(.082,.289,.021,.014,.032),(.071,.304,.021,.009,.019)]],
            16,lambda x,y,z,u,v:mix(rgb('f0eada'),rgb('242d38'),.5+(np.abs(x)-(.139-.189*y))*61),True)
        m.pivot('foot'+t,'body',s*.045,.026,0)
        m.oval((s*.043,.07,0),(.026,.052,.033),'foot'+t,'41434a',16)
        m.loft([(s*.045,y,z,w,d,'foot'+t) for y,z,w,d in [
            (.015,-.03,.014,.011),(.012,.012,.022,.012),(.009,.061,.039,.008),(.007,.078,.036,.006)]],16,'c78771')
        for j in [-1,0,1]:
            m.loft([(s*.045+j*w,y,z,r,r,'foot'+t) for w,y,z,r in [
                (.01,.013,0,.008),(.032,.008,.072,.007),(.034,.003,.092,.001)]],8,'725048')
        m.oval((s*.023,.074,-.107),(.027,.015,.081),'tail','252932',12,.028)
    def pose(clip,t):
        p=2*pi*t
        wet=clip in ('swim','dive','water_forage')
        walk=clip in ('walk','run','wade','bottom_walk')
        reach={'eat':.5-.5*cos(p),'drink':.73-.27*cos(p),'forage':.53-.35*cos(2*p),
               'water_forage':.5-.5*cos(p)}.get(clip,0)
        rest=clip in ('rest','bask')
        angle=(1.65 if clip=="dive" else 1.45)+.11*sin(p) if wet else 1.42*reach+.08+(.31 if rest else 0)
        dip=0 if wet else -.072*reach+(.011*abs(sin(p)) if walk else -.017 if rest else 0)
        out={}
        def rot(name,x=0,y=0,z=0):out[name,'rotation']=quaternion(x,y,z)
        out['body','translation']=(0,dip,0)
        rot('mantle')
        rot('body',angle,0,.13*sin(p) if walk else 0)
        rot('head',(-1.15+.78*reach) if wet else -.68*reach-.19*rest+.063*sin(p),1.41 if rest else .18*sin(p),.14*sin(p) if clip=='alert' else 0)
        rot('jaw',(.34 if clip=='social' else .24*reach)*(.5-.5*cos(p)))
        rot('tail',.07*sin(p))
        for s,tag in [(-1,'L'),(1,'R')]:
            rot('flipper'+tag,.5 if wet else .28*s*sin(p) if walk else .03,
                s*.26 if wet else 0,s*(1.06+.73*sin(p) if wet else .22 if clip=='social' else .069+.059*cos(p)))
            rot('foot'+tag,-.61 if wet else -angle,0,-.13*sin(p) if walk else 0)
            if not wet:
                # Inverse of body rotation keeps the soles level during feeding.
                z=.039*s*sin(p) if walk else -.075*reach
                y=.026+.032*max(0.,s*cos(p))**2*walk-.19-dip
                x=.045*s
                roll=.13*sin(p) if walk else 0.
                a=x*cos(roll)+y*sin(roll)
                b=-x*sin(roll)+y*cos(roll)
                out['foot'+tag,'translation']=(a-x,b*cos(angle)+z*sin(angle)+.164,-b*sin(angle)+z*cos(angle))
        return out
    m.save(pose,dict(CLIPS,walk=13,run=9,swim=18,dive=21).items(),'Marsh')


def flamingo():
    m=Skin('flamingo')
    h=.724
    m.pivot('body',None,0,h,0)
    m.pivot('tail','body',0,h,-.166)
    def feather(x,y,z,u,v):
        a=2*pi*u*31
        b=2*pi*v*16+.53*np.cos(a)
        grain=np.random.default_rng(197).normal(0,.031,x.shape)
        return mix(rgb('e68880'),rgb('fff0dc'),.62+.25*np.sin(2*pi*u)+.073*np.cos(b)+grain)
    m.loft([(0,h+dy,z,w,d,'body') for z,dy,w,d in [
        (-.305,.021,.013,.018),(-.244,.014,.068,.061),(-.132,.012,.119,.118),
        (-.025,.001,.139,.139),(.076,-.011,.135,.134),(.171,-.013,.104,.094),
        (.244,.034,.046,.051)]],24,feather,res=(448,256))
    for j in range(-4,5):
        m.oval((.012*j,h+.014,-.255),(.018,.023,.104-.004*abs(j)),'tail','e8a297',12,.024)
    # Skin successive cross sections to moving samples of an S-shaped neck.
    def arc(t):
        return np.array([0,h+.024+.569*t,.19+.088*t+.083*sin(2*pi*t+.13)])
    rows=[]
    for j in range(17):
        t=j/16
        pos=arc(t)
        name='cervical'+str(j)
        m.pivot(name,'body',*pos)
        r=.024+.022*(1-t)**5+.007*t**9
        rows.append((*pos,r,r,name))
    m.loft(rows,18,'ffe4d5',True)
    _,y,z=arc(1)
    m.pivot('head','body',0,y,z)
    m.pivot('jaw','head',0,y-.018,z+.047)
    m.oval((0,y,z+.016),(.049,.061,.069),'head','ffdcd0',20)
    for mandible in [False,True]:
        for a,b,color in [(0,4,'ec8c90'),(3,7,'24232b')]:
            m.loft([(0,y-dy+(-1 if mandible else 1)*d,z+dz,w,d,'jaw' if mandible else 'head')
                    for dz,dy,w,d in [(.053,.011,.034,.019),(.084,.015,.035,.023),(.107,.026,.032,.022),
                                      (.119,.045,.028,.019),(.13,.073,.027,.016),(.143,.095,.023,.013),
                                      (.159,.113,.009,.006)][a:b]],14,color)
    for side,tag in [(-1,'L'),(1,'R')]:
        for x,r,col in [(.037,.018,'ec938e'),(.043,.011,'f3cd6e'),(.048,.006,'281e24')]:
            m.oval((side*x,y+.008,z+.046),(r*.54,r,r),'head',col,12)
        m.pivot('wing'+tag,'body',side*.088,h+.05,.101)
        for i in range(11):
            t=i/10
            m.oval((side*(.091+.036*sin(t*pi)),h+.086-.125*t,-.14+.078*t),
                   (.024,.039,.187-.019*t),'wing'+tag,
                   '2f2532' if i==10 else ['ffa096','f7968d','ee7369'][i%3],12,.047-.038*t)
        hip=.661
        length=.343
        neutral=acos((hip-.018)/(2*length))
        x=.049*side
        for i,name in enumerate(['leg','shin','foot']):
            m.pivot(name+tag,['body','leg'+tag,'shin'+tag][i],x,hip-i*length*cos(neutral),-.013-(length*sin(neutral) if i==1 else 0))
        for i,name in enumerate(['leg','shin']):
            m.loft([(x,hip-(i+t)*length*cos(neutral),-.013-length*sin(neutral)*(t if i==0 else 1-t),r,r,name+tag)
                    for t,r in [(1.01,.009),(.99,.015),(.94,.009),(.38,.008),(.11,.009),(.015,.014),(-.01,.008)]],
                   12,'dc7569',True)
        m.oval((x,hip-.047,-.037),(.028,.062,.035),'leg'+tag,'ffdfcc',14)
        m.loft([(x,v,q,w,d,'foot'+tag) for v,q,w,d in [
            (.014,-.026,.01,.009),(.01,.014,.018,.01),(.007,.073,.039,.006),(.006,.092,.033,.004)]],14,'d2685c')
    def pose(clip,t):
        p=2*pi*t
        walk=clip in ('walk','run','wade','bottom_walk')
        rest=clip in ('rest','bask')
        forage=clip=='water_forage'
        reach={'eat':.5-.5*cos(p),'drink':.78-.22*cos(p),'forage':.64-.32*cos(p*2),
               'water_forage':.76-.24*cos(p)}.get(clip,0)
        out={}
        def rot(b,x=0,y=0,z=0):out[b,'rotation']=quaternion(x,y,z)
        rot('body')
        dip=.006*sin(p)-(.0 if forage else .088*reach)
        out['body','translation']=(0,dip,0)
        rot('tail',.06*sin(p))
        curve=[]
        for j in range(17):
            q=j/16
            b='cervical'+str(j)
            pos=arc(q)
            # Rolling the upper bill downward into the water for filter feeding.
            feed=np.array([.076*sin(p)*q,h+.024-q*(.294 if forage else .46),.198+.233*q+.081*sin(pi*q)])
            tuck=np.array([.072*q,h+.024+.19*sin(q*2.61),.205-.293*q+.133*sin(q*pi)])
            final=tuck if rest else pos*(1-reach)+feed*reach
            final=final+np.array([.044*sin(p)*q*q,.011*sin(p)*q*(1-reach),.023*cos(p)*q*q])
            final[2]+=.442*q*sin(pi*reach)+.086*sin(q*pi)*reach
            out[b,'translation']=final-pos
            curve.append(final)
        for j in range(17):
            _,dy,dz=curve[min(16,j+1)]-curve[max(0,j-1)]
            rot('cervical'+str(j),atan2(dz,dy))
        out['head','translation']=final-pos
        rot('head',1.1*reach+.07*sin(p)*(1-reach),2.34 if rest else .24*sin(p))
        rot('jaw',.089*reach*abs(cos(3*p))+.054*(clip=='social'))
        for s,tag in [(-1,'L'),(1,'R')]:
            rot('wing'+tag,0,-s*(.061+.032*cos(p)),s*.03*sin(p))
            step=.159*s*sin(p) if walk else 0
            lift=.131*max(0,s*cos(p))**2 if walk else 0.
            if rest and s==1:lift=.486;step=.044
            v=hip+dip-.018-lift
            knee=acos(hypot(v,step)/(2*length))
            swing=-atan2(step,v)
            rot('leg'+tag,swing+knee-neutral)
            rot('shin'+tag,-2*knee+2*neutral)
            rot('foot'+tag,-swing+knee-neutral)
        return out
    m.save(pose,dict(CLIPS,walk=23,run=16,water_forage=72).items(),'Marsh')


if __name__=='__main__':
    rockhopper()
    flamingo()
    ledger=Path('tools/wetland_model_stats.json')
    rows=json.loads(ledger.read_text())
    for key in ['rockhopper','flamingo']:
        data=Path('art/species/'+key+'.glb').read_bytes()
        doc=json.loads(data[20:20+int.from_bytes(data[12:16],'little')])
        row=next(r for r in rows if r['species']==key)
        row.clear()
        row.update(species=key,triangles=sum(doc['accessors'][p['indices']]['count']//3 for mesh in doc['meshes'] for p in mesh['primitives']),
                   materials=1,bones=len(doc['skins'][0]['joints']),bytes=len(data),sha256=hashlib.sha256(data).hexdigest(),
                   animations=[a['name'] for a in doc['animations']],source='Pond Journal original, tools/remaster_marsh.py',url=None)
    ledger.write_text(json.dumps(rows,indent=2)+"\n")
