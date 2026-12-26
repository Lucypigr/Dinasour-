"""Verify lossless packed sheets against a reference project root."""
import csv,io,json,struct,sys
from pathlib import Path
import numpy as np
from PIL import Image

def read(path):
    data=path.read_bytes()
    length=struct.unpack_from('<I',data,12)[0]
    doc=json.loads(data[20:20+length])
    start=28+length
    views=[data[start+v.get("byteOffset",0):start+v.get("byteOffset",0)+v["byteLength"]] for v in doc['bufferViews']]
    del doc['bufferViews'],doc['buffers']
    return doc,views

def compare(a,b):
    old,A=read(a)
    new,B=read(b)
    assert old==new and len(A)==len(B),'layout'
    image=old['images'][0]['bufferView']
    uv={old['accessors'][p['attributes']['TEXCOORD_0']]['bufferView'] for mesh in old['meshes'] for p in mesh['primitives']}
    for j,(x,y) in enumerate(zip(A,B)):
        if j==image:
            large=np.array(Image.open(io.BytesIO(x)))
            small=np.array(Image.open(io.BytesIO(y)))
            assert large.shape==(1024,1024,3) and small.shape==(512,1024,3),'size'
            assert not large[512:].any() and np.array_equal(large[:512],small),'pixel'
        elif j in uv:
            src=np.frombuffer(x,'<f4').reshape(-1,2)
            dest=np.frombuffer(y,'<f4').reshape(-1,2)
            assert np.array_equal(src*(1.,2.),dest) and np.min(dest)>=0 and np.max(dest)<=1,'uv'
        else:assert x==y,('geometry or animation',j)
base=Path(sys.argv[1])
with Path("docs/remaster/atlas/frames.csv").open() as f:
    expected={row["species"] for row in csv.DictReader(f)}
verified=set()
failed=0
for p in sorted(Path('art/species').glob('*.glb')):
    if p.read_bytes()==(base/p).read_bytes():continue
    try:compare(base/p,p)
    except Exception as e:
        failed+=1
        print('FAIL',p,e)
    else:verified.add(p.stem)
assert not failed and verified==expected,verified.symmetric_difference(expected)
assert np.array_equal(np.asarray(Image.open(base/'art/peahen.png'))[:512],np.asarray(Image.open('art/peahen.png')))
print("Verified",len(verified),"rigs and peahen")
