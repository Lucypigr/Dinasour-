"""Original wild canids. Use the shared articulated quadruped and tail poses."""
from math import sin,pi
import json,hashlib
from pathlib import Path
import numpy as np
from remaster_cats import Felid
from remaster_savanna import author,mix
from savanna_rig import rgb

# pelt, throat, saddle, chest radius/depth, leg, head, muzzle, tail, brush, ears
PROFILES={
    'wolf':('978773','e9dcca','4c4947',.207,.285,.085,.18,.474,.82,.106,.94),
    'fox':('bf5220','f2e5ce','722d19',.162,.227,.065,.163,.411,1.16,.15,1.28),
    'dingo':('c47a39','f2deb6','8e431f',.175,.262,.077,.17,.463,.873,.076,1.16)
}
class Canid:
    canine=True
    lynx=False
    tail_pose=Felid.tail_pose
    def __init__(self,key):
        self.name=key
        (self.fur,self.cream,self.back,self.width,self.depth,self.leg,self.face,self.muzzle,self.tail,self.thick,self.ears)=PROFILES[key]
        self.ink='251d1e'
        self.rng=np.random.default_rng(336+list(PROFILES).index(key))
    def pigment(self,zone):
        def paint(x,y,z,u,v):
            light,base,ink,back=map(rgb,(self.cream,self.fur,self.ink,self.back))
            fox=self.name=='fox'
            wolf=self.name=='wolf'
            grain=self.rng.normal(0,4,x.shape)+np.sin(128*y+4*np.sin(71*x+21*z))*2
            if zone=='body':
                c=mix(light,base,(y-.82+self.depth*.66)*14)
                height=.997-.084*np.exp(-((z+.13)/.36)**2)
                c=mix(c,back,((y-height)*9+grain*.035)*(1 if wolf else .24))
            elif zone=='neck':
                c=mix(light,base,(y-.65-z*.39)*11)
                if wolf:c=mix(c,back,(y-.88-z*.25)*12)
            elif zone=='head':
                h=(y-self.head_y)/self.face
                f=(z-self.head_z)/self.muzzle
                side=np.abs(x)/self.face
                c=mix(light,base,(h+.24+.37*f-.49*side)*8)
                if wolf:
                    c=mix(c,back,(h-.16-side*.35+f*.28)*4)
                    c=mix(c,light,(.18-side)*10*np.clip(f*4,0,1))
                c=mix(c,ink,(f-.88)*9)
            elif zone=='limb':
                c=mix(ink if fox else light,base,(y-(.37 if fox else .18))*14+np.cos(2*pi*u)*.4)
            else:
                c=mix(light,base,.52+np.sin(2*pi*u))
                c=mix(c,light if fox else ink if wolf else light,(.178-v)*14)
            return c+grain[...,None]
        return paint
    def eye(self,m,hp,side):
        for x,y,z,w,h,d,tone in [
                (.756,.205,.408,.039,.029,.035,self.ink),(.82,.201,.451,.023,.019,.024,'a96826'),
                (.854,.206,.477,.013,.016,.015,'160e0a'),(.856,.246,.504,.005,.005,.005,'fff8dd')]:
            m.oval(hp(side*x,y,z),(w,h,d),'head',tone,12)
    def cheek(self,m,hp):
        for side in (-1,1):
            if self.name!='dingo':
                for j in range(3):
                    m.loft([(*hp(side*x,y-j*.12,z-.054*j),w,w*.81,'head') for x,y,z,w in
                        [(1.17,-.55,.01,.003),(.94,-.21,.09,.059),(.80,.13,.125,.051)]],10,self.cream,True)
    def tail_mesh(self,m,height,span,depth):
        self.centers=[]
        rings=[]
        for i in range(17):
            t=i/16
            b='tail'+str(i)
            y=height+depth*.15-getattr(self,"tail_drop",.58)*sin(t*1.72)
            z=-span*1.19-self.tail*.89*t
            self.centers.append((y,z))
            m.pivot(b,'body',0,y,z)
            r=self.thick*(.55+.46*sin(pi*t)) if i<16 else .009
            rings.append((0,y,z,r,r*1.08,b))
        m.loft(rings[::-1],16,self.pigment('tail'),res=(132,206))
if __name__=='__main__':
    rows=[]
    for key in PROFILES:
        author(key,Canid(key))
        data=Path('art/species/'+key+'.glb').read_bytes()
        doc=json.loads(data[20:20+int.from_bytes(data[12:16],'little')])
        rows.append(dict(species=key,sha256=hashlib.sha256(data).hexdigest(),
                         bytes=len(data),bones=len(doc['skins'][0]['joints']),
                         triangles=sum(doc['accessors'][p['indices']]['count']//3 for mesh in doc['meshes'] for p in mesh['primitives']),
                         animations=[a['name'] for a in doc['animations']],source='Pond Journal original, tools/remaster_canids.py'))
    Path('tools/canid_model_stats.json').write_text(json.dumps(rows,indent=2)+'\n')
