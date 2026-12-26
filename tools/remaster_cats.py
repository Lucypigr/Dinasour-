"""Original coats, faces and tails for the six remaining felids."""
from pathlib import Path
import hashlib,json
import numpy as np
from math import pi,sin,cos,atan2,hypot,sqrt
from remaster_savanna import author, mix
from savanna_rig import rgb
# Species-specific shoulder, rib cage, face and tail dimensions in rig space.
PROFILES={
 'tiger':('ba6023','ebd9b7',.237,.292,.094,.213,.363,.973,.058),
 'jaguar':('b67425','e4d1a5',.256,.298,.098,.213,.325,.81,.053),
 'leopard':('c88a3c','e9d8b9',.203,.261,.082,.179,.321,1.11,.044),
 'snow_leopard':('9a9889','deded1',.223,.275,.096,.196,.305,1.38,.087),
 'cheetah':('c28a45','eeddb6',.166,.244,.069,.152,.278,1.17,.043),
 'eurasian_lynx':('91552f','e1ceb2',.19,.26,.091,.188,.282,.253,.065)}
KEYS=tuple(PROFILES)

class Felid:
    def __init__(self,key):
        self.name=key
        (self.fur,self.cream,self.width,self.depth,self.leg,self.face,self.muzzle,self.tail,self.thick)=PROFILES[key]
        self.ink='241c1d' if key!='snow_leopard' else '373639'
        self.lynx=key=='eurasian_lynx'
        self.seed=219+KEYS.index(key)*197
        self.rng=np.random.default_rng(self.seed)
    def pigment(self,zone):
        def paint(x,y,z,u,v):
            # Project two independent noise fields on the flanks to avoid mirrored spots.
            side=np.sign(x)
            a=z+.034*np.sin(y*18+z*7)+.103*side
            b=y+.023*np.cos(13*z+side)+.014*np.sin(z*32)
            if zone=='limb':a=2*pi*u*self.leg
            if zone=='tail':
                a=v*self.tail
                b=u*2*pi*self.thick
            cream=rgb(self.cream)
            base=rgb(self.fur)
            ink=rgb(self.ink)
            if zone=='body':
                c=mix(cream,base,(y-.82+self.depth*.65)*16)
                if self.name=='snow_leopard':c=mix(c,rgb('7c8080'),.4*np.maximum(0,y-.78)*5)
            elif zone=='neck':c=mix(cream,base,(y-.71-z*.186)*10)
            elif zone=='limb':c=mix(cream,base,(y-.092)*11)
            else:c=np.broadcast_to(base,(*x.shape,3))
            if self.name=='tiger':
                w=z*49+2.5*np.sin(y*7+z*3)+.44*np.sin(26*y+5*z)+1.1*side
                if zone=='limb':w=y*42+np.cos(2*pi*u)
                if zone=='tail':w=v*53+np.cos(2*pi*u)
                strength=.68+.23*np.cos(y*13-z*10)
                stripe=np.maximum(np.cos(w)-strength,np.cos(w*1.63+2*y)-.91+.12*np.sin(z*8))
                mask=np.clip(stripe*12+.2,0,1)
                if zone=='body':mask*=np.clip((y-.608)*11,0,1)
                if zone=='limb':mask*=np.clip((y-.17)*12,0,1)
            else:
                large=zone in ('body','neck')
                step={'jaguar':.197,'leopard':.139,'snow_leopard':.172,'cheetah':.109,'eurasian_lynx':.138}[self.name]
                if not large:step*=.66
                a,b=a/step,b/step
                d=np.full_like(x,10.)
                for i in [-1,0,1]:
                    for j in [-1,0,1]:
                        k=(np.floor(a)+i)*173.31+(np.floor(b)+j)*71.47+self.seed
                        dx=a-np.floor(a)-i-.16-.68*np.mod(np.sin(k)*13715,1)
                        dy=b-np.floor(b)-j-.16-.68*np.mod(np.sin(k*8)*14951,1)
                        d=np.minimum(d,np.hypot(dx,dy))
                if large and self.name not in ['cheetah','eurasian_lynx']:
                    ring=np.minimum(.399-d,d-.222)+.043*np.sin(97*b+28*a)
                    mask=np.clip(17*ring+.34+.39*np.sin(14*a+9*b),0,1)
                    c=mix(c,c*.72,(.35-d)*7)
                    if self.name=='jaguar':mask=np.maximum(mask,np.clip((.10-d)*18,0,1))
                else:mask=np.clip((.216-d)*19,0,1)
                if zone=='tail':
                    mask=mix(mask[...,None],np.clip((np.sin(48*v+.52*np.cos(2*pi*u))-.055)*9,0,1)[...,None],(.42-v)*17)[...,0]
                    if self.lynx:mask=np.clip((.45-v)*15,0,1)
                if zone=='limb':mask*=np.clip((y-.128)*14,0,1)
            if zone=='head':
                q=np.abs(x)/self.face
                brow=(y-self.head_y)/self.face
                f=(z-self.head_z)/self.muzzle
                mask*=.45
                c=mix(c,cream,np.maximum((-brow-.13)*4,(.33-np.abs(brow-.43))*np.maximum(0,q-.21)*5))
                if self.name=='cheetah':
                    mask=np.maximum(mask,np.minimum((.105-np.abs(q-.665+.22*f))*26,(f-.332)*11))
                else:
                    bars=np.cos(14*brow+5*f+q*4.4+np.sin(f*16))
                    mask=np.maximum(mask,np.minimum((bars-(.51 if self.name=="tiger" else .77))*7,(.40-f)*9))
                ridge=np.abs(brow-.329-.26*(q-.52))
                c=mix(c,cream,np.minimum((.126-ridge)*11,(f-.27)*8))
                if self.name=="tiger":
                    mask=np.maximum(mask,np.minimum((np.cos(18*brow+4*q)-.41)*8,(brow-.44)*8))
                if self.name=="cheetah":
                    mask=np.maximum(mask,np.minimum((.09-np.abs(q-.48+.284*brow))*19,(f-.54)*12))
            c=mix(c,ink,mask)
            return c+self.rng.normal(0,2.7,x.shape)[...,None]
        return paint
    def tail_mesh(self,m,height,span,depth):
        start=height+.17*depth
        rings=[]
        self.centers=[]
        for i in range(17):
            t=i/16
            b='tail'+str(i)
            z=-span*1.193-self.tail*t*.88
            y=start-(.185 if self.lynx else .45)*sin(t*2.13)
            r=self.thick*(.88+.12*cos(t*6)) if i<16 else .012
            m.pivot(b,'body',0,y,z)
            self.centers.append((y,z))
            rings.append((0,y,z,r,r,b))
        m.loft(rings[::-1],16,self.pigment('tail'),res=(132,206))
    def tail_pose(self,result,p,rest,eat,drop):
        # Integrate true segment lengths so a curled tail can lie on the floor.
        x=0
        y,z=self.centers[0]
        for i,(cy,cz) in enumerate(self.centers):
            b='tail'+str(i)
            result[b,'translation']=(x,y-cy,z-cz)
            if i<16:
                dy,dz=self.centers[i+1][0]-cy,self.centers[i+1][1]-cz
                ds=hypot(dy,dz)
                yaw=1.85*i/16 if rest and not self.lynx else .35*sin(p-.245*i)
                vy=-min(ds*.85,max(0,y-drop-self.thick-.019)) if rest else dy*(.655 if eat else .91)
                flat=sqrt(max(0,ds*ds-vy*vy))
                elev=atan2(vy,flat)-atan2(dy,-dz)
                x-=flat*sin(yaw)
                y+=vy
                z-=flat*cos(yaw)
            result[b,'rotation']=(sin(elev/2)*cos(yaw/2),cos(elev/2)*sin(yaw/2),-sin(elev/2)*sin(yaw/2),cos(elev/2)*cos(yaw/2))
    def eye(self,m,hp,side):
        iris='7a9c8f' if self.name=='snow_leopard' else 'be822c'
        m.oval(hp(side*.563,.233,.594),(.048,.034,.027),'head',self.ink,16)
        m.oval(hp(side*.563,.231,.651),(.029,.024,.018),'head',iris,14)
        m.oval(hp(side*.553,.232,.690),(.015,.019,.009),'head','181316',12)
        m.oval(hp(side*.524,.275,.709),(.006,.006,.005),'head','fff7e1',8)
    def cheek(self,m,hp):
        if self.lynx:
            for side in [-1,1]:
                ear='ear_l' if side==1 else 'ear_r'
                m.loft([(*hp(side*(x-.17),y,-.15),w,w*.58,ear) for x,y,w in [(1.,1.09,.034),(1.09,1.49,.017),(1.18,1.84,.001)]],10,self.ink,True)
                m.loft([(*hp(side*x,y,z),w,w*.57,'head') for x,y,z,w in [(1.28,-.76,-.04,.003),(1.02,-.35,.09,.071),(.85,.07,.11,.054)]],10,self.cream,True)
def inventory():
    ledger=Path("tools/world_model_stats.json")
    world=json.loads(ledger.read_text())
    stats=[]
    for key in KEYS:
        data=Path('art/species/'+key+'.glb').read_bytes()
        doc=json.loads(data[20:20+int.from_bytes(data[12:16],'little')])
        stats.append(dict(species=key,triangles=sum(doc['accessors'][p['indices']]['count']//3 for mesh in doc['meshes'] for p in mesh['primitives']),
                          materials=len(doc['materials']),bones=len(doc['skins'][0]['joints']),bytes=len(data),sha256=hashlib.sha256(data).hexdigest(),
                          animations=[a['name'] for a in doc['animations']],source='Pond Journal original, tools/remaster_cats.py',url=None))
        for entry in world:
            if entry["species"]==key:
                entry.clear()
                entry.update(stats[-1])
    ledger.write_text(json.dumps(world,indent=2)+"\n")
    Path("tools/felid_model_stats.json").write_text(json.dumps(stats,indent=2)+"\n")

if __name__=='__main__':
    for k in KEYS:author(k,Felid(k))
    inventory()
