"""Nile crocodile and American alligator. Units are hundredths of adult length."""
import numpy as np
from math import pi,sin,cos,sqrt,atan2,acos,hypot
from savanna_rig import Skin,rgb
from remaster_marsh import CLIPS,quaternion
from remaster_pelagic import mix
from pathlib import Path
import json,hashlib

C,A='nile_crocodile','american_alligator'


def build(k):
    m=Skin(k)
    g=k==A
    scale=.035 if g else .039
    def oval(b,x,y,z,w,d,l,color,n=10):
        m.oval(np.array([x,y,z])*scale,np.array([w,d,l])*scale,b,color,n)
    def rings(rows,paint,n=16,up=False,res=(160,96)):
        m.loft([(*list(np.array(row[:5])*scale),row[5]) for row in rows],n,paint,up,res)
    def pivot(name,parent,x,y,z):m.pivot(name,parent,x*scale,y*scale,z*scale)
    pivot('body',None,0,8,12)
    pivot('neck','body',0,8,25)
    pivot('head','neck',0,8,31)
    pivot('jaw','head',0,6.6,33)
    chain=['tail']+['caudal%d'%i for i in range(1,10)]
    for j,b in enumerate(chain):pivot(b,chain[j-1] if j else 'body',0,6-j*.52,-5*j)
    def bone(z):
        if z<0:
            t=min(9,-z/5)
            i=int(t)
            return chain[i] if i==9 else {chain[i]:1-t+i,chain[i+1]:t-i}
        if z<4:return {'tail':.5,'body':.5}
        if z<=21:return 'body'
        if z<=26:return {'body':.35,'neck':.65}
        if z<30:return 'neck'
        return 'head'
    slate,back,belly=('171e20','555f59','b6ac91') if g else ('313228','928856','e1c995')
    def skin(x,y,z,u,v):
        x,y,z=[p/scale for p in [x,y,z]]
        grain=np.random.default_rng(4032).normal(0,1,x.shape)
        angle=2*pi*u
        # Scales follow the narrowing tail. Alternate rows along the flanks.
        a=u*34+.14*np.cos(2*z)+.05*grain
        b=z*.88+.15*np.sin(3*x)+.038*grain
        a+=.5*(np.floor(b)%2)
        seam=np.maximum(abs(a%1-.5),abs(b%1-.5))
        band=.5+.5*np.cos(1.09*z+1.55*np.sin(3*angle)+.13*grain)
        body=mix(rgb(back),rgb(slate),.21+.65*band**3+.14*np.cos(3*x+z))
        base=mix(body,rgb(belly),(-np.sin(angle)-.45)*3+.07*grain)
        return base*(1-.33*np.clip((seam-.37)*9,0,1))[...,None]+grain[...,None]*5
    # x radius and dorsal height taper independently to form a laterally flattened tail.
    stations=[(-50,1,.16,.29),(-46,1.4,.57,1.17),(-41,1.86,.98,1.7),(-35,2.55,1.49,2.28),
        (-30,3.35,2.1,2.88),(-25,4,2.8,3.48),(-20,4.65,3.4,3.92),(-15,5.3,4.1,4.15),
        (-10,6,4.7,4.6),(-5,6.7,5.3,4.9),(0,7.1,6.1,5.2),(5,7.5,7.1,5.65),
        (12,7.65,7.8,5.95),(18,7.74,7.9,5.94),(22,7.8,7.1,5.5),(26,7.91,6.4,4.82),
        (29,8,5.85,4.23),(32,8,5.72,3.82),(35,7.9,5.3,3.15),(37,7.8,4.46,2.32)]
    stations=np.array(stations)
    if g:stations[:,2]*=1.07
    def section(z):return [np.interp(z,stations[:,0],c) for c in stations.T[1:]]
    rings([(0,section(z)[0],z,*section(z)[1:],bone(z)) for z in np.linspace(-50,37,65)],skin,32,res=(512,640))
    # Keels, paired at the base and single on the distal half of the tail.
    for j in range(36):
        z=-47+j*2.22
        y,w,h=section(z)
        for row in ([0] if z<-25 else [-.38,.38] if z<0 else [-.66,-.21,.21,.66]):
            x=w*row
            top=y+h*sqrt(1-row**2)
            H=(1.22 if z<0 else .50)*min(1,w*.87)
            radius=min(w*.46,.77 if z<0 else 1.21)
            rings([(x,top+dh*H,z+dz,radius*f,l,bone(z)) for dh,dz,f,l in [
                (-.59,0,1,1.31),(.09,0,.92,1.14),(.76,-.3,.38,.72),(1,-.73,.09,.2)]],slate if j%5==2 else ('424b46' if g else '736d44'),7,True)
    snout=[(32,5.1,3.45),(35,5.39,3.6),(37,4.83,3.0),(39,4.26,2.34),(41,4.03,1.97),
           (44,3.87,1.75),(46,3.67,1.77),(48,3.36,1.92),(49.4,2.69,1.62),(50,1.3,1.18)] if g else [
           (32,5.01,3.28),(35,5.22,3.56),(37,4.44,2.9),(39,3.71,2.21),(41,3.34,1.86),
           (43,2.64,1.67),(45,2.41,1.6),(47,2.2,1.48),(48.4,2.53,1.75),(49.5,1.95,1.48),(50,.68,1.12)]
    for lower in [False,True]:
        b='jaw' if lower else 'head'
        rings([(0,6.8+(-.45 if lower else .46)*h,z,w*(.91 if lower else 1),h*(.5 if lower else .76),b) for z,w,h in snout],skin if not lower else ('9e957d' if g else 'bca677'),22,res=(256,180))
        for s in [-1,1]:
            for j,z in enumerate(np.arange(38,49.6,1.11)):
                if lower and (g or j%2==0):continue
                z+=.52*lower
                w=np.interp(z,*np.array(snout).T[:2])
                tooth=.78 if j==5 else .39
                rings([(s*w*.935,y,z,r,r,b) for y,r in ([(6.32,.18),(6.78,.14),(6.8+tooth,.025)] if lower else [(6.63-tooth,.028),(6.6,.13),(6.97,.19)])],'dbccac',6,True)
    for s in [-1,1]:
        oval('head',3.08*s,10.48,35.8,1.44,1.24,2.17,back,16)
        oval('head',3.71*s,10.74,36.42,.73,.73,.87,'b89035',16)
        oval('head',4.24*s,10.74,36.84,.22,.63,.29,'11140f')
        oval('head',4.34*s,11,36.97,.105,.12,.12,'f6eecd',8)
        oval('head',s*1.21,8.95,48.33,.73,.67,1.15,back)
        oval('head',s*1.23,9.46,48.51,.42,.17,.61,'1d2018')
    legs=[]
    for s,side in [(-1,'L'),(1,'R')]:
        for rear,z in enumerate([22,3]):
            leg=('hind' if rear else 'fore')+side
            shin='lower'+leg
            foot='foot'+leg
            legs.append((leg,shin,foot,rear,s))
            pivot(leg,'body',s*5.1,7,z)
            pivot(shin,leg,s*10.7,4,z)
            pivot(foot,shin,s*11.5,.72,z)
            rings([(s*x,y,z,w,d,b) for x,y,w,d,b in [
                (11.5,.65,.76,.9,shin),(11.6,2,1.12,1.24,shin),(11,3.5,1.3,1.52,shin),
                (10.7,4,1.6,1.67,{leg:.55,shin:.45}),(8.3,5,2.5,2.31,leg),
                (6.7,6.8,2.16,2.27,leg),(4.8,7.9,1.73,1.67,leg)]],skin,14,True,res=(120,72))
            oval(foot,11.5*s,.67,z+.9,1.41,.67,2.23,slate,12)
            for j in range(4+int(not rear)):
                dx=j-1.5 if rear else j-2
                rings([(s*(11.5+dx*f),.31,z+dz,.32*r,.3*r,foot) for f,dz,r in [
                    (.41,1,1),(.85,2.56,1),(1.2,4.1-abs(dx)*.7,.29)]],slate,7)
    def pose(clip,t):
        out={}
        def rot(b,x=0,y=0,z=0):out[b,'rotation']=quaternion(x,y,z)
        p=2*pi*t
        aquatic=clip in ['swim','water_forage','dive']
        walk=clip in ['walk','run','wade','bottom_walk']
        feed=clip in ['eat','drink','forage','water_forage']
        rest=clip in ['bask','rest']
        drop=.87 if rest else .11*(1-cos(p*2)) if walk else .05*(1-cos(p))
        out['body','translation']=[0,-drop*scale,0]
        rot('body',0,.056*sin(p) if aquatic else 0)
        for j,b in enumerate(chain):
            amount=.167 if aquatic else .046 if walk else .012
            rot(b,drop/47 if j==0 else 0,amount*sin(p-.38*j))
        rot('neck',.082 if feed else -.128 if clip=='alert' else .024*cos(p),
            .11*sin(p) if walk or aquatic else .215*sin(p) if clip=='social' else .039*sin(p))
        # Raise the maxilla during gape so the lower jaw clears the substrate.
        bite=(.5-.5*cos(p))**2 if feed and clip!='drink' else 0.
        rot('head',-.065-.285*bite if feed else -.024*cos(p),-.037*sin(p))
        rot('jaw',(.09+.065*sin(2*p)+.30*bite) if feed else .02+.02*sin(p))
        for leg,shin,foot,rear,s in legs:
            phase=(t+.5*rear+.5*(s>0))%1
            step=lift=0
            if walk:
                q=(phase-.5)*2
                span=4.8 if clip=='run' else 3.7
                step=span*(.5-phase*2 if phase<.5 else -.5+q*q*(3-2*q))
                lift=0 if phase<.5 else 1.64*sin(pi*q)**2
            # Offset elbow laterally while the stance foot moves straight backwards.
            h=6.28-drop-lift
            reach=hypot(h,step)
            swing=-atan2(step,h)
            dist=hypot(reach,6.4)
            slope=atan2(6.4,reach)
            l1,l2=hypot(5.6,3),hypot(.8,3.28)
            shoulder=slope+acos((dist**2+l1**2-l2**2)/(2*dist*l1))-atan2(5.6,3)
            ankle=slope-acos((dist**2+l2**2-l1**2)/(2*dist*l2))-atan2(.8,3.28)
            if aquatic:
                rot(leg,0,s*(.89+.09*sin(p)),s*.34)
                rot(shin,.88,0,-s*.13)
                rot(foot,1.65)
            else:
                # X rotation precedes the lateral shoulder bend in parent space.
                out[leg,'rotation']=quaternion(-swing,0,-s*shoulder)
                x,y,z,w=out[leg,'rotation']
                out[leg,'rotation']=(-x,-y,-z,w)
                rot(shin,0,0,s*(ankle-shoulder))
                rot(foot,-swing,0,-s*ankle)
        return out
    m.save(pose,dict(CLIPS,walk=29,run=18).items(),'Crocodilians')


if __name__=='__main__':
    for key in [C,A]:build(key)
    ledger=Path('tools/wetland_model_stats.json')
    rows=json.loads(ledger.read_text())
    for key in [C,A]:
        data=Path('art/species/'+key+'.glb').read_bytes()
        doc=json.loads(data[20:20+int.from_bytes(data[12:16],'little')])
        row=next(r for r in rows if r['species']==key)
        row.clear()
        row.update(species=key,triangles=sum(doc['accessors'][p['indices']]['count']//3 for mesh in doc['meshes'] for p in mesh['primitives']),
                   materials=1,bones=len(doc['skins'][0]['joints']),bytes=len(data),sha256=hashlib.sha256(data).hexdigest(),
                   animations=[a['name'] for a in doc['animations']],source='Pond Journal original, tools/remaster_crocodilians.py',url=None)
    ledger.write_text(json.dumps(rows,indent=2)+"\n")
