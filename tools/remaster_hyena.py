"""Spotted hyena: broad muzzle, rounded pinnae and high withers."""
import numpy as np
from math import pi, cos, sin
from remaster_canids import Canid
from remaster_savanna import author,mix
from savanna_rig import rgb

class Hyena:
    lynx=False
    tail_drop=.513
    fur,cream,ink='a27850','d5b88e','2d2223'
    width,depth,leg,face,muzzle=.233,.301,.093,.206,.392
    name='hyena'
    thick,tail=.076,.467
    tail_pose=Canid.tail_pose
    tail_mesh=Canid.tail_mesh
    eye=Canid.eye
    def __init__(self):
        self.rng=np.random.default_rng(1837)
    def pigment(self,zone):
        def paint(x,y,z,u,v):
            grain=self.rng.normal(0,4,x.shape)
            shade=rgb('49332d')
            base=rgb(self.fur)
            if zone=='head':
                f=(z-self.head_z)/self.muzzle
                h=(y-self.head_y)/self.face
                c=mix(rgb(self.cream),base,(h+.42)*3.5)
                c=mix(c,rgb(self.ink),(f-.33-h*.27)*5)
                return c+grain[...,None]
            if zone=='tail':
                c=mix(rgb(self.ink),base,(v-.58)*4)
                return c+grain[...,None]
            c=mix(rgb(self.cream),base,(y-.52)*5)
            a=z+.035*np.cos(12*y)+.37*np.sign(x)
            b=y+.024*np.sin(16*z)
            if zone=='limb':
                a=u*.49
                c=mix(rgb(self.ink),base,(y-.08)*6)
            # Locally jittered cell centres, with a second pass over cell boundaries.
            a=a*8.1
            b=b*8.5
            dist=np.full_like(x,6.)
            for j in [-1,0,1]:
                for k in [-1,0,1]:
                    s=np.floor(a)+j
                    t=np.floor(b)+k
                    offset=.3*np.sin(s*83+t*331)
                    r=.17+.1*np.cos(s*13+t*28)
                    dist=np.minimum(dist,np.hypot(a-s-.5-offset,b-t-.5-.3*np.cos(s*213+t*72))-r)
            c=mix(c,shade,(.05-dist)*10*np.clip((y-.17)*7,0,1))
            if zone=='neck':c=mix(c,shade,(z-.55)*1.6)
            return c+grain[...,None]
        return paint
    def cheek(self,m,hp):
        for side in (-1,1):
            m.oval(hp(side*.645,.165,.536),(.048,.055,.059),'head',self.ink,12)
            m.oval(hp(side*.26,-.153,.833),(.077,.066,.085),'head','40302c',14)
        for side in [-1,1]:
            m.loft([(side*.032,.982+.15*z+.104*cos(z*3),z,.074,.119,'body')
                    for z in np.linspace(-.34,.54,11)],10,'7e543b')
        for i in range(23):
            z=-.24+i*.036
            y=1.166+.211*z-.32*(z-.15)**2
            m.loft([(0,y-.085,z,.059,.047,'body'),(0,y-.011,z-.037,.039,.024,'body'),
                    (0,y+.018+.007*cos(i*23),z-.091,.017,.013,'body')],7,'624533',True)

if __name__=='__main__':author('hyena',Hyena())
