"""Build original reef fish from lateral profiles. Run from project root."""
from math import sin, cos, pi
from pathlib import Path
import hashlib
import json
import numpy as np
from savanna_rig import Skin, rgb

TANG, CLOWN, THREAD, LION = FISH = 'blue_tang ocellaris_clownfish threadfin_butterflyfish lionfish'.split()
INK='141c31'
IVORY='fff6e6'
GOLD='ffcf22'
CLIPS = dict(idle=52, walk=31, run=19, eat=34, rest=79, drink=47, alert=21,
             social=38, forage=44, swim=29, swim_fast=18, dive=33, surface=36,
             water_forage=42, bottom_walk=48, bask=71, drift=68)


def paint(key):
    def pigment(x,y,z,u,v):
        def tint(mask,color):
            col[mask]=rgb(color)
        col=np.empty(x.shape+(3,))
        if key==TANG:
            col[:]=rgb('235af9')
            band=y-.05-.075*np.cos((z-.03)*6)
            tint(((band>-.042)&(z<.32))|((z<.05)&(y>-.028+.18*z)),INK)
            tint(((z+.04)/.144)**2+((y-.079)/.048)**2<1,'357bfa')
            tint((z<-.184)&(abs(y)<(-z-.184)*.49),GOLD)
        elif key==CLOWN:
            col[:]=rgb('fd6419')
            stripe=np.minimum.reduce([abs(z-.275+.06*y)-.038,
                abs(z-.006-.046*np.exp(-((y-.025)/.064)**2))-.041,
                abs(z+.245)-.023])
            tint(stripe<.012,INK)
            tint(stripe<0,IVORY)
        elif key==THREAD:
            col[:]=rgb('fff9da')
            tint((np.mod((z-.78*abs(y-.01))*18,1)<.19)&(z<.21),'544d44')
            tint(z<-.10+.32*y,GOLD)
            tint(abs(z-.309+.27*y)<.065,INK)

        else:
            col[:]=rgb('9e3527')
            k=6.75*z+.18*np.sin(14*y+3*z)+.1*np.sin(31*y)
            tint(np.mod(k,1)<.54,'f1d7b6')
            tint(np.mod(k+.23,1)<.16,'612327')
            tint(np.mod(k,1)<.11,'ba644a')
        # Countershading with broken iridescent scale edges.
        shimmer=np.cos(y*374)*np.sin(294*z+np.sin(187*y))
        gill=np.exp(-((z-.215-2.9*(y-.017)**2)/.008)**2-(y/.079)**4)
        rim=np.exp(-((z-.204-2.9*(y-.017)**2)/.009)**2-(y/.084)**4)
        belly=np.clip(-y*5,0,1)
        col+=(rgb('f6eedb')-col)*(.34*belly**2)[...,None]
        col+=(rgb('66818a')-col)*(.32*np.clip(y*5,0,1)**2)[...,None]
        return col*(.965-.36*y+.065*shimmer-.37*gill+.16*rim)[...,None]
    return pigment


def build(key):
    fish=Skin(key)
    tang,clown,thread,lion=[key==k for k in FISH]
    fish.pivot('spine',None,0,0,0)
    fish.pivot('peduncle','spine',0,0,-.07)
    fish.pivot('caudal','peduncle',0,0,-.288)
    fish.pivot('jaw','spine',0,-.042,.36)
    def bind(z):
        t=np.clip((-z+.04)/.26,0.,1.)
        q=np.clip((-z-.24)/.1,0.,1.)
        return {'spine':1-t,'peduncle':t-q,'caudal':q}
    h=[.206,.161,.254,.174][FISH.index(key)]
    w=[.082,.091,.068,.133][FISH.index(key)]
    nose=-.057 if thread else -.028
    profile=[(-.33,.031,.04,0),(-.28,.032,.052,0),(-.22,w*.54,h*.57,.012),
             (-.138,.73*w,.79*h,.015),(-.055,.88*w,.94*h,.015),(.05,w,h,.011),
             (.13,w,.98*h,.009),(.221,.94*w,.87*h,.01),(.292,.81*w,.75*h,.005),
             (.354,.66*w,.55*h,0),(.409,.43*w,.29*h,nose*.4),(.47,.19*w,.016,nose)]
    if thread:
        profile[-2]=(.404,.025,.037,-.043)
    fish.loft([(0,y,z,a,b,bind(z)) for z,a,b,y in profile],32,paint(key),res=(320,420))
    fish.oval((0,nose-.014,.443),(.022,.007,.034),'spine',INK)
    fish.oval((0,nose-.023,.425),(.03,.014,.048),'jaw','deb37b' if lion else 'e6b055' if not tang else '547adc')
    def fin(x,y,z,u,v):
        col=np.empty(x.shape+(3,))
        col[:]=rgb(['2346b6','ef7821','ffd835','ddad94'][FISH.index(key)])
        if lion:
            col[np.sin(66*z+5*y)>0]=rgb('8a3528')
            col[np.cos(130*z)*np.sin(135*y)>.49]=rgb('44181c')
        if tang:
            col[z<-.31]=rgb(GOLD)
        if thread:
            col[(z+.081)**2+(y-.238)**2<.025**2]=rgb(INK)
        if not lion:
            col[(np.abs(np.sin(2*pi*u))>.925)|(v<.058)]=rgb(INK if not thread else 'd97c27')
        rays=np.sin(y*97/(.36-z+.27)) if z.max()<-.2 else np.sin(z*116+y*21)
        return col*(.95+.09*rays)[...,None]
    # Rounded, truncated and emarginate caudal outlines.
    tail=[(.52,.012),(.51,.07),(.488,.11),(.44,.119),(.38,.078),(.31,.032)]
    if tang or thread:
        tail=[(.512,.128),(.494,.136),(.466,.132),(.44,.108),(.38,.071),(.31,.037)]
    tail_start=len(fish.xyz)
    fish.loft([(0,0,-z,.009,r,bind(-z)) for z,r in tail],20,fin)
    if tang or thread:
        for i in range(tail_start,len(fish.xyz)):
            x,y,z=fish.xyz[i]
            fish.xyz[i]=(x,y,z+(.057 if tang else .012)*max(0,(-z-.34)/.17)**2*(1-(y/.14)**2))
    for sign in (1,-1):
        contour=[(-.264,.056,.004),(-.232,.099,.028),(-.18,.127,.051),
                 (-.108,.146,.069),(-.018,.158,.063),(.057,.168,.057),
                 (.123,.182,.059),(.185,.167,.041),(.231,.143,.005)]
        if sign<0:contour=contour[:5]+[(.031,.162,.005)]
        if lion:contour=contour[:4]+[(-.05,.146,.014)]
        fish.loft([(0,sign*a*h/.18+.009,z,.008,r*(.92 if sign==1 else .78),bind(z))
                   for z,a,r in contour],12,fin)
    if thread:
        fish.loft([(0,y,z,.006,d,bind(z)) for z,y,d in [
            (-.11,.245,.046),(-.155,.292,.026),(-.222,.324,.013),
            (-.29,.345,.006),(-.324,.346,.004)]],8,GOLD,True)
    if lion:
        for i in range(13):
            z=.248-i*.028
            y=h*(.81+.2*sin(i*.24))
            span=.089+.133*sin(.24*i)
            fish.loft([(0,y+span*t,z-(.04+.008*i)*t,.009*(1.05-t),.019*(1.04-t),'spine')
                       for t in (0,.26,.65,1)],8,fin,True,res=(28,44))
    for side,k in [(1,'port'),(-1,'starboard')]:
        eye=.34 if not lion else .302
        x=side*w*.65
        y=.052 if not thread else .059
        r=.028 if not lion else .036
        for offset,size,color in [(0,1.16,INK),(.006,1,'bf8e48'),(.012,.79,'081526')]:
            fish.oval((x+side*offset,y,eye),(.014,r*size,r*size),'spine',color,14)
        fish.oval((x+side*.026,y+.01,eye+.008),(.003,.007,.007),'spine','fff9ee')
        fish.pivot(k,'spine',side*w,-.034,.186)
        if lion:
            for i in range(12):
                # Fan rays curve outwards, separating at the tips.
                d=i/11
                fish.loft([(side*(w*.8+(.265-.11*d)*sin(t*1.45)),
                    -.035+t*(.116-.33*d),.185-t*(.444-.29*d),
                    .006*(1.2-t),(.006+.026*sin(pi*t))*(1-.5*d),k)
                    for t in [1,.87,.59,.33,0]],8,fin,res=(48,60))
            fish.loft([(x*.85,y+.039+.074*t,eye-.034*t,.014*(1.03-t),.013*(1.1-t),'spine')
                       for t in (0,.42,.86,1)],8,'9f4429',True)
        else:
            fish.loft([(side*(w*(1-.1*t)+.064*t),-.031-.038*t,.19-.193*t,
                        .009,.014+.04*sin(pi*t*.99),k)
                       for t in [1,.96,.78,.55,.27,0]],12,fin)
            if tang:fish.oval((side*(w+.053),-.063,.024),(.01,.025,.019),k,GOLD)
        fish.loft([(side*w*.42,-h*(1.21-.34*t),.06+.096*t,.008,.028*t+.002,'spine')
                   for t in (.01,.68,1)],8,INK,True)

    def pose(clip,t):
        phase=2*pi*t
        effort={'rest':.12,'drift':.22,'idle':.41,'swim_fast':1.34,'run':1.31,
                'bask':.18,'water_forage':.62}.get(clip,.85)
        if lion:effort*=.69
        feeding=clip in ('eat','forage','water_forage','drink')
        pitch={'surface':-.13,'dive':.14}.get(clip,0)+(.21 if feeding else .026)*(.5-.5*cos(phase))
        yaw=.083*effort*sin(phase)
        def turn(a):
            return (0,sin(a/2),0,cos(a/2))
        out={('spine','rotation'):(sin(pitch/2)*cos(yaw/2),cos(pitch/2)*sin(yaw/2),
                                  -sin(pitch/2)*sin(yaw/2),cos(pitch/2)*cos(yaw/2)),
             ('peduncle','rotation'):turn(.344*effort*sin(phase-1.45)),
             ('caudal','rotation'):turn(.51*effort*sin(phase-2.74))}
        jaw=(.163 if feeding else .024)*(1-cos(2*phase))
        out['jaw','rotation']=(sin(jaw/2),0,0,cos(jaw/2))
        for side,k in [(1,'port'),(-1,'starboard')]:
            out[k,'rotation']=turn(-side*(.075+.21*sin(phase+side*.33)))
        return out
    fish.save(pose,[(name,ticks+int(lion)*12) for name,ticks in CLIPS.items()],'Reef')
    return fish



def inventory(species=FISH, source='Pond Journal original reef'):
    tools=Path(__file__).parent
    stats=tools/'marine_model_stats.json'
    originals=tools/'marine_original_stats.json'
    models=json.loads(stats.read_text())
    rows=json.loads(originals.read_text())
    for key in species:
        raw=Path('art/species',key+'.glb').read_bytes()
        meta=json.loads(raw[20:20+int.from_bytes(raw[12:16],'little')])
        primitive=meta['meshes'][0]['primitives'][0]
        bounds=meta['accessors'][primitive['attributes']['POSITION']]
        lo,hi=bounds['min'],bounds['max']
        fields=dict(species=key,triangles=meta['accessors'][primitive['indices']]['count']//3,
                    materials=len(meta['materials']),bones=len(meta['skins'][0]['joints']),bytes=len(raw),
                    animations=[a['name'] for a in meta['animations']])
        model=next(r for r in models if r['species']==key)
        model.update(**fields,sha256=hashlib.sha256(raw).hexdigest(),source=source,
                     url=None,mesh_local_bounds_min=lo,mesh_local_bounds_max=hi,
                     mesh_local_dimensions=[round(b-a,6) for a,b in zip(lo,hi)])
        row=next((r for r in rows if r['species']==key),None)
        if row is None:
            row={}
            rows.append(row)
        row.update(**fields,gltf_materials=fields['materials'])
    stats.write_text(json.dumps(models,indent=2))
    originals.write_text(json.dumps(rows,indent=2))


if __name__=='__main__':
    for species in FISH:
        build(species)
    inventory()
