"""River residents. Ring profiles in hundredths of adult nose-tail length."""
from math import pi,sin,cos,acos,atan2,hypot
import numpy as np
from remaster_marsh import CLIPS,quaternion
from remaster_pelagic import mix
from savanna_rig import Skin,rgb
from pathlib import Path
import hashlib,json

O,B,P='eurasian_otter','beaver','platypus'
# z, spine height, lateral radius, vertical radius. Otter has a muscular
# tapered tail, beaver a compressed paddle and platypus a furry fat store.
PROFILES={
 O:[(-50,4,.5,.5),(-42,5,1.4,1.2),(-30,8,2.3,2.2),(-20,12,4,3.5),(-14,14,6.2,5.6),(-9,14,8.5,7.8),(0,14,8.6,8),(10,14,8.1,7.3),(19,14,8.3,7.5),(25,14,7.6,7.4),(31,15,6,6),(34,16,5.8,5.5),(37,17,6.5,6),(40,17,7,6.2),(43,17,6.4,5.4),(46,16,5,3.8),(49,16,3,2.1)],
 B:[(-50,3,1,.4),(-48,3,5,1.1),(-43,3,7.5,1.7),(-36,3.6,7.4,2),(-29,5,5.5,2.7),(-25,8,4,3.7),(-21,12,8,8),(-17,16,12.5,12),(-10,18,15.8,15),(0,18,16,15),(12,17,14,13),(22,16,12,11),(29,17,10.4,9.6),(34,18,10,9.8),(39,18,9.7,9.3),(44,17,8.6,7.3),(48,16,5,4)],
 P:[(-50,5,1,.6),(-47,5,5,1.7),(-39,5,7.3,2.9),(-30,6,7.2,3.6),(-23,8,6,4.6),(-18,10,9,7),(-11,10,11.5,8.2),(0,10,11.3,8.1),(11,10,10,7.6),(19,10,8.7,7),(24,11,7,6),(29,12,7.6,6.6),(34,12,6.8,5.6),(37,11,5,3)]}


def build(k):
    m=Skin(k)
    size={O:1.24,B:1.12,P:.55}[k]/100
    h,neck,head,eye,hip,fore,width={O:(14,24,35,43,-9,21,6),B:(17,21,30,41,-10,20,10),P:(10,18,25,33,-13,15,9)}[k]
    def pivot(b,parent,x,y,z):m.pivot(b,parent,x*size,y*size,z*size)
    def oval(b,x,y,z,w,d,l,c,n=12):m.oval(np.array([x,y,z])*size,np.array([w,d,l])*size,b,c,n)
    def rings(rows,paint,n=16,up=False,res=(160,96)):
        m.loft([(*list(np.array(row[:5])*size),row[5]) for row in rows],n,paint,up,res)
    pivot('body',None,0,h,0)
    pivot('neck','body',0,h,neck)
    pivot('head','neck',0,h+1,head)
    pivot('jaw','head',0,h,eye)
    pivot('tail','body',0,h,-14)
    pivot('tip','tail',0,6,-31)
    def bone(z):
        for a,b,start,end in [('tip','tail',-39,-26),('tail','body',-23,-10),('body','neck',neck-5,neck+4),('neck','head',head-3,head+3)]:
            if z<=start:return a
            if z<end:
                t=(z-start)/(end-start)
                return {a:1-t,b:t}
        return 'head'
    def fur(x,y,z,u,v):
        grain=np.random.default_rng(116).normal(0,1,x.shape)
        light=np.sin(2*pi*u)
        strand=grain*5+4*np.cos(1020*u+np.sin(v*48)*2+grain*.48)
        dark,warm,pale={B:('3a231c','985b34','ba8760'),O:('241d1c','765039','ebd6b6'),P:('291c1b','614333','bba078')}[k]
        base=mix(rgb(dark),rgb(warm),.5-.26*light+.08*np.sin(v*34+7*u))
        throat=np.clip((z/size-neck)*.062,0,1)
        color=mix(base,rgb(pale),(-light-.78+throat*.66+grain*.015)*4)
        if k==B:
            scales=(np.sin(u*72+v*167)*np.sin(u*72-v*167))
            paddle=mix(rgb('352724'),rgb('644c3e'),.4+.6*scales)
            color=mix(color,paddle,(-z/size-24)*.6)
        return color+strand[...,None]
    rings([(0,y,z,w,d,bone(z)) for z,y,w,d in PROFILES[k]],fur,36,res=(640,512))
    if k==P:
        for lower in [0,1]:
            rings([(0,10.6-lower*1.9,z,w,d,'jaw' if lower else 'head') for z,w,d in [(34,6,2),(36,8,2.2),(38,6.4,1.6),(43,6,1),(47,6.6,1.3),(49,5.7,1.2),(50,3.7,.7)]],'4f535b' if not lower else '948279',22)
    for s,side in [(-1,'L'),(1,'R')]:
        x,y={O:(5.32,18.8),B:(8.4,20.2),P:(6.2,13.5)}[k]
        if k==P:
            oval('head',s*3.5,11.8,47,.59,.21,.88,'211d1e')
            oval('head',s*x,y,eye-1,1.14,1.58,2.6,'b09775')
        else:
            oval('head',s*(x+.92),y+2.04,head+1,1.5,2.25 if k==B else 1.62,1.42,'573827')
            oval('head',s*(x+1.7),y+2.08,head+1.62,.95,1.46 if k==B else .99,.84,'2d201b')
            oval('head',s*2.05,15.6,46.3,2.95,2.15,2.55,'b48360' if k==B else 'd5ba97',18)
            if s==1:oval('jaw',0,13.88,46,3.35,1.43,2.53,'af8058' if k==B else 'e7cfb0')
            if k==B:oval('head',s*.92,13.31,48,.86,1.85,.56,'c78036')
            for j in range(5):
                rings([(s*2.2,15+j*.31,47,.1,.1,'head'),(s*7,14+j*.74,47.3+j*.3,.065,.065,'head'),(s*(10+j*.4),12+j*1.56,47.6+j*.5,.025,.025,'head')],'dac1a0',5)
        oval('head',s*x,y,eye,1.13,1.1,1.22,'251711')
        oval('head',s*(x+.29),y+.1,eye+.22,.94,.96,1,'090b0e')
        oval('head',s*(x+.9),y+.63,eye+.69,.21,.22,.23,'fbf6ea',8)
    if k!=P:oval('head',0,17.15,48.3,2.44,1.39,1.61,'1f1615',20)
    legs=[]
    for s,side in [(-1,'L'),(1,'R')]:
        for back,z in enumerate([fore,hip]):
            name=('hind' if back else 'front')+side
            foot='paw'+name
            shin='shin'+name
            x=width*s
            y=h-1
            sign=1 if back else -1
            bend=sign*(h*.27)
            length=hypot(bend,(y-1.6)*.5)
            legs.append((name,shin,foot,s,back,y,length,atan2(bend,(y-1.6)*.5)))
            pivot(name,'body',x,y,z)
            pivot(shin,name,x,(y+1.6)*.5,z+bend)
            pivot(foot,shin,x,1.6,z)
            w=(4.9 if k==B else 3.5)*(1.14 if back else .86)
            rings([(x,t*(y-1.6)+1.6,z+bend*(1-abs(2*t-1)),w*r,w*r,b) for t,r,b in [
                (0,.42,shin),(.18,.56,shin),(.41,.68,shin),(.5,.81,{name:.5,shin:.5}),
                (.65,1,name),(.91,1.15,name),(1.17,.78,name),(1.25,.14,name)]],'583828' if k==B else '412c22',16,True)
            web=back if k==B else True
            span=4.3 if web else 2.6
            l=7 if web else 4.5
            rings([(x,1.38,z+q*l,r*span,d,foot) for q,r,d in [(-.38,.25,.52),(-.17,.55,1.35),(.12,.64,1.38),(.6,1,.79),(.9,.95,.49)]],'413536',14)
            for j in range(-2,3):
                oval(foot,x+j*span*.39,1,z+l*.82,.63,.65,l*(.44-.05*abs(j)),'372d2c',8)
    def pose(clip,t):
        p=t*2*pi
        out={}
        def rot(b,x=0,y=0,z=0):out[b,'rotation']=quaternion(x,y,z)
        walk=clip in ('walk','run','wade','bottom_walk')
        swim=clip in ('swim','dive','water_forage')
        eat=clip in ('drink','eat','forage','water_forage')
        rest=clip in ('rest','bask')
        drop=({B:2.8,O:5.4,P:1.65}[k] if rest else .44*(1-cos(2*p)) if walk else .25*(1-cos(p)))
        if swim:drop=1.3*cos(p)
        out['body','translation']=[0,-drop*size,0]
        rot('body',.044*sin(p) if swim else 0,0,0)
        dip=({O:.405,B:.326,P:.158}[k]+.032*sin(p*2)) if eat else (.11 if k==P else .23) if rest else -.31 if clip=='alert' else (-.26 if k==B and clip=="swim" else -.095) if swim else -.045*cos(p)
        rot('neck',dip,.33*sin(p) if clip=='social' else .081*sin(p))
        rot('head',dip*.27,.39 if rest else .14*cos(p),.18*sin(p) if clip=='social' else 0)
        rot('jaw',(.052 if k==P else .14)*(1+cos(4*p)) if eat else .03)
        rot('tail',.18*sin(p) if swim else drop/31,.22*sin(p) if swim or walk else .06*sin(p))
        rot('tip',.16*sin(p-.8) if swim else 0,.21*sin(p-.8))
        for name,shin,foot,s,back,y,length,neutral in legs:
            phase=(t+.5*(s>0)+.5*back)%1
            step=lift=0
            if walk:
                span={O:12,B:13,P:8}[k]*(1.28 if clip=='run' else 1)
                q=(phase-.5)*2
                step=span*(.5-2*phase if phase<.5 else -.5+q*q*(3-2*q))
                lift=0 if phase<.5 else span*.29*sin(pi*q)**2
            if swim:
                power=1 if (back and k!=P) or (not back and k==P) else .44
                step=(-.38+power*.39*sin(2*pi*phase))*y
                lift=(.56+power*.19*cos(2*pi*phase))*y
            v=y-1.6-drop-lift
            bend=acos(min(1,hypot(v,step)/(2*length)))*(-1 if neutral<0 else 1)
            swing=-atan2(step,v)
            rot(name,swing-bend+neutral,0,s*.5 if swim else 0)
            rot(shin,2*(bend-neutral))
            rot(foot,-swing-bend+neutral+(.32*sin(2*pi*phase) if swim else 0),s*.16)
        return out
    m.save(pose,dict(CLIPS,walk=15,run=12).items(),'River')


if __name__=='__main__':
    for key in [O,B,P]:build(key)
    ledger=Path('tools/wetland_model_stats.json')
    rows=json.loads(ledger.read_text())
    for key in [O,B,P]:
        data=Path('art/species/'+key+'.glb').read_bytes()
        doc=json.loads(data[20:20+int.from_bytes(data[12:16],'little')])
        row=next(r for r in rows if r['species']==key)
        row.clear()
        row.update(species=key,triangles=sum(doc['accessors'][p['indices']]['count']//3 for mesh in doc['meshes'] for p in mesh['primitives']),
                   materials=1,bones=len(doc['skins'][0]['joints']),bytes=len(data),sha256=hashlib.sha256(data).hexdigest(),
                   animations=[a['name'] for a in doc['animations']],source='Pond Journal original, tools/remaster_river.py',url=None)
    ledger.write_text(json.dumps(rows,indent=2)+"\n")
