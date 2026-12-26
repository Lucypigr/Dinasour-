"""Author a new capybara skin around the project's licensed Animundo rig.
Run from repository root with Python 3 and NumPy. All dimensions in GLTF axes.
The original joint hierarchy, inverse bind matrices and clips stay byte-identical.
"""
import json
import struct
from math import pi, sin, cos
from pathlib import Path
import numpy as np

asset = Path("art/capybara.glb")
raw = asset.read_bytes()
length = struct.unpack_from("<I", raw, 12)[0]
g = json.loads(raw[20:20+length])
binary = raw[28+length:]
joints = {g["nodes"][n]["name"]: i for i,n in enumerate(g["skins"][0]["joints"])}
points, colors, bones, weights, faces = [], [], [], [], []


def rgb(code):
    return np.array(list(bytes.fromhex(code))) / 255.


def vertex(p, color, joint):
    points.append(p)
    colors.append([*(np.clip(color, 0, 1) ** 2.2), 1])
    if isinstance(joint, str):
        joint = {joint: 1}
    bones.append([joints[n] for n in joint] + [0]*(4-len(joint)))
    weights.append(list(joint.values()) + [0]*(4-len(joint)))


def loft(rings, segments, paint, upright=False):
    """Elliptic sections along the spine, or from sole to shoulder."""
    start = len(points)
    for row, (x, y, z, width, radius, joint) in enumerate(rings):
        for i in range(segments):
            theta = i*2*pi/segments
            a, b = cos(theta), sin(theta)
            p = (x+a*width,y,z-b*radius) if upright else (x+a*width,y+b*radius,z)
            vertex(p, paint(row,a,b) if callable(paint) else paint, joint)
            if row:
                u = start+(row-1)*segments+i
                v = start+(row-1)*segments+(i+1)%segments
                faces.extend([(u,v,u+segments),(v,v+segments,u+segments)])
    for i in range(1,segments-1):
        end = start+(len(rings)-1)*segments
        faces.extend([(start,start+i+1,start+i),(end,end+i,end+i+1)])


def oval(center, scale, joint, color, steps=6, segments=10):
    x,y,z = center
    w,h,d = scale
    rings = []
    for k in range(steps+1):
        angle = (k/steps-.5)*pi*.97
        rings.append((x,y,z+d*sin(angle),w*cos(angle),h*cos(angle),joint))
    loft(rings,segments,rgb(color))


def coat(row, a, b):
    base = rgb("94532f") * (1.04-.18*max(b,0))
    belly = max(0,-b-.34)**1.4
    base += (rgb("e0b784")-base)*belly
    if row>10:
        base += (rgb("c69059")-base)*.46
    if row>15:
        base += (rgb("51342b")-base)*min(1,(row-15)*.29)
    return base


# Substantial arched rump, narrower shoulders, high-set eyes and a blunt muzzle.
sections = [
    (-.497,.355,.018,.024),(-.48,.355,.112,.126),(-.443,.36,.194,.191),
    (-.375,.367,.252,.231),(-.27,.366,.282,.253),(-.155,.36,.284,.253),
    (-.04,.35,.269,.239),(.09,.348,.246,.225),(.18,.348,.218,.210),
    (.25,.363,.192,.184),(.297,.407,.173,.161),(.343,.45,.168,.148),
    (.39,.462,.178,.155),(.445,.462,.18,.153),(.5,.455,.172,.153),
    (.552,.451,.163,.14),(.61,.444,.151,.128),(.66,.438,.139,.123),
    (.679,.437,.125,.111),(.684,.437,.061,.06)]
loft([(0,y,z,w,h,{"body":1-t,"head":t}) for z,y,w,h in sections
      for t in [max(0,min(1,(z-.215)/.13))]],24,coat)

for side in [-1,1]:
    suffix = "l" if side==1 else "r"
    for back in [True,False]:
        joint = "leg_"+("b_" if back else "f_")+suffix
        x,z = (.179,-.294) if back else (.156,.234)
        radii = [(.022,.045,.053,.032),(.063,.051,.059,.01),(.109,.046,.057,-.009),
                 (.177,.063,.069,-.015),(.255,.092,.098,.013),(.34,.105,.122,.012),(.409,.031,.048,0)]
        def leg_color(row,a,b):
            return rgb(["39261e","543729","7c482a","905331","9f5f36","9c5831","90532c"][row])
        loft([(x*side*(1-.38*blend),y,z+dz,w*(1.14 if back else .86),h*(1.2 if back else .86),
               {joint:1-blend,"body":blend}) for y,w,h,dz in radii
              for blend in [max(0,min(1,(y-.21)/.19))]],12,leg_color,True)
        count = 3 if back else 4
        for i in range(count):
            spread = i-(count-1)*.5
            oval((x*side+.024*spread,.024,z+.069-.011*abs(spread)),(.016,.021,.05),joint,"4b3126",4,6)
            oval((x*side+.026*spread,.02,z+.11-.011*abs(spread)),(.011,.012,.018),joint,"2d2421",3,6)
    ear = "ear_"+suffix
    oval((side*.139,.587,.327),(.056,.06,.028),ear,"583626")
    oval((side*.14,.59,.345),(.043,.046,.013),ear,"34221f")
    oval((side*.136,.58,.354),(.027,.031,.008),ear,"a76f53")
    oval((side*.152,.523,.45),(.023,.022,.032),"head","643e28")
    oval((side*.164,.523,.455),(.017,.016,.025),"head","211715")
    oval((side*.178,.529,.464),(.004,.004,.005),"head","e9d6b5",4,6)
    oval((side*.076,.501,.676),(.034,.023,.016),"head","593a30")
    oval((side*.075,.502,.688),(.021,.012,.008),"head","231c19",4,8)
    oval((side*.049,.39,.682),(.054,.005,.006),"head","35261f",4,8)
    for j in range(3):
        oval((side*(.126+.006*j),.418+.014*j,.665-.009*j),(.005,.005,.005),"head","462b23",3,6)

# Short vertical lip groove between paired muzzle pads.
oval((0,.417,.686),(.005,.028,.004),"head","3e291e",5,6)
p = np.array(points)
tri = np.array(faces)
a,b,c = p[tri].transpose(1,0,2)
n = np.cross(b-a,c-a)
normals = np.zeros_like(p)
for column in tri.T:
    np.add.at(normals,column,n)
normals /= np.maximum(np.linalg.norm(normals,axis=1,keepdims=True),1e-9)
arrays = [p.astype('<f4'), normals.astype('<f4'), (np.array(colors)*65535).round().astype('<u2'),
          np.array(bones,'u1'), np.array(weights,'<f4'), tri.flatten().astype('<u2')]
assert len(p)<65536 and np.allclose(arrays[4].sum(axis=1),1)
assert [g['accessors'][i]['bufferView'] for i in range(6)] == list(range(6))
out = bytearray()
for i,view in enumerate(g['bufferViews']):
    start = view['byteOffset']
    blob = binary[start:start+view['byteLength']]
    if i<6:
        blob = arrays[i].tobytes()
        g['accessors'][i]['count'] = len(arrays[i])
    view.update(byteLength=len(blob),byteOffset=len(out))
    out.extend(blob)
    out.extend(bytes(-len(out)%4))
# Bind coat flow to rest coordinates rather than the moving skeleton.
primitive = g['meshes'][0]['primitives'][0]
if 'TEXCOORD_0' not in primitive['attributes']:
    primitive['attributes']['TEXCOORD_0'] = len(g['accessors'])
    g['accessors'].append(dict(bufferView=len(g['bufferViews']),componentType=5126,type='VEC2'))
    g['bufferViews'].append(dict(buffer=0,target=34962))
accessor = g['accessors'][primitive['attributes']['TEXCOORD_0']]
view = g['bufferViews'][accessor['bufferView']]
if 'byteOffset' in view:
    assert view['byteOffset']+view['byteLength']==len(out)
    del out[view['byteOffset']:]
accessor['count'] = len(p)
uv = np.column_stack((p[:,2]+p[:,0]*.41,p[:,1]-.25*np.abs(p[:,0])-.16*p[:,2]))
view.update(byteOffset=len(out), byteLength=8*len(p))
out.extend(uv.astype('<f4').tobytes())
g['accessors'][0].update(min=p.min(axis=0).tolist(),max=p.max(axis=0).tolist())
g['buffers'][0]['byteLength']=len(out)
meta=json.dumps(g,separators=(',',':')).encode()
meta+=b' '*(-len(meta)%4)
asset.write_bytes(struct.pack('<4s3I4s',b'glTF',2,28+len(meta)+len(out),len(meta),b'JSON')+
                  meta+struct.pack('<I4s',len(out),b'BIN\0')+out)
print(len(points),"vertices",len(faces),"triangles")
