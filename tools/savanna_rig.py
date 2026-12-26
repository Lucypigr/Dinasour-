"""Pond Journal rig builder. Right handed metres, +Y up, +Z nose, GLB 2.0.
Procedural pigment is sampled on each UV island in the undeformed rest pose.
"""
from math import pi, sin, cos, atan2, acos, hypot
import json
from pathlib import Path
import struct
import zlib
import numpy as np


def rgb(hex_color):
    return np.frombuffer(bytes.fromhex(hex_color), dtype=np.uint8).astype(float)


def png(pixels):
    def chunk(name, data):
        return struct.pack('>I', len(data)) + name + data + struct.pack('>I', zlib.crc32(name+data))
    h,w,_=pixels.shape
    rows=b''.join(b'\0'+row.tobytes() for row in pixels)
    return (b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',w,h,8,2,0,0,0))
            +chunk(b'IDAT',zlib.compress(rows,9))+chunk(b'IEND',b''))


class Skin:
    def __init__(self, name):
        self.name=name
        self.xyz=[]
        self.uv=[]
        self.bind=[]
        self.weights=[]
        self.faces=[]
        self.joints={}
        self.tex=np.zeros((1024,1024,3),dtype='uint8')
        self.left=self.top=self.row=0
        self.solid={}

    def pivot(self,name,parent,x,y,z):
        self.joints[name]=(len(self.joints),parent,np.array([x,y,z],float))

    def island(self,data):
        h,w,_=data.shape
        if w+self.left+4>1024:
            self.top+=self.row
            self.row=self.left=0
        self.row=max(self.row,h+4)
        x,y=self.left,self.top
        assert y+self.row<=1024,(self.name,x,y,h,w)
        self.tex[y:y+h+4,x:x+w+4]=np.pad(np.clip(data,0,255).astype('uint8'),((2,2),(2,2),(0,0)),mode='edge')
        self.left+=w+4
        return np.array([x+2.5,y+2.5]),np.array([w-1,h-1])

    def loft(self,rings,segments,paint,up=False,res=(160,96)):
        # Successive rings perpendicular to Y or Z, using smoothly varied radii.
        start=len(self.xyz)
        n=len(rings)
        shape=np.asarray([r[:5] for r in rings])
        def sample(u,v):
            a=2*pi*u
            x,y,z,w,d=[np.interp(v*(n-1),np.arange(n),col) for col in shape.T]
            return x+w*np.cos(a),y+(0 if up else d*np.sin(a)),z-(d*np.sin(a) if up else 0)
        if isinstance(paint,str):
            if paint not in self.solid:
                self.solid[paint]=self.island(np.tile(rgb(paint),(6,6,1)))
            base,delta=self.solid[paint]
        else:
            u,v=np.meshgrid(np.linspace(0,1,res[0]),np.linspace(0,1,res[1]))
            base,delta=self.island(paint(*sample(u,v),u,v))
        u,v=np.meshgrid(np.linspace(0,1,segments+1),np.linspace(0,1,n))
        coords=np.stack(sample(u,v),axis=-1)
        for j,r in enumerate(rings):
            blend=r[5] if isinstance(r[5],dict) else {r[5]:1}
            ids=[self.joints[k][0] for k in blend]
            for i in range(segments+1):
                self.xyz.append(coords[j,i])
                self.uv.append((base+delta*(i/segments,j/(n-1)))/1024)
                self.bind.append(ids+[0]*(4-len(ids)))
                self.weights.append(list(blend.values())+[0]*(4-len(ids)))
                if i and j:
                    a=start+(j-1)*(segments+1)+i-1
                    b=a+segments+1
                    self.faces.extend([(a,a+1,b),(a+1,b+1,b)])
        e=start+(n-1)*(segments+1)
        for i in range(1,segments-1):
            self.faces.extend([(start,start+i+1,start+i),(e,e+i,e+i+1)])

    def oval(self,center,size,bone,color,n=10,tilt=0):
        x,y,z=center
        w,h,d=size
        rings=[]
        for a in np.linspace(-1.535,1.535,max(5,n//2+1)):
            rings.append((x,y+tilt*sin(a),z+d*sin(a),w*cos(a),h*cos(a),bone))
        self.loft(rings,n,color)

    def sheet_height(self):
        # Keep a power-of-two sheet and the island padding at every edge.
        return 512 if self.top+self.row<=512 and np.max(np.asarray(self.uv)[:,1])<.5 else 1024

    def save(self,pose,clips=None,category="Savanna"):
        # Keep mipmap alignment and pixels exact for tightly packed half-height sheets.
        tex=self.tex
        uv=np.asarray(self.uv)
        if self.sheet_height()==512:
            assert not self.tex[512:].any()
            uv=uv*np.array([1.,2.])
            tex=self.tex[:512]
        pts=np.array(self.xyz)
        tris=np.array(self.faces)
        a,b,c=pts[tris].transpose(1,0,2)
        normals=np.zeros_like(pts)
        for col in tris.T:
            np.add.at(normals,col,np.cross(b-a,c-a))
        # Share normal across wrap seams without merging the UVs.
        _,unique=np.unique(pts.round(6),axis=0,return_inverse=True)
        merged=np.zeros_like(pts)
        np.add.at(merged,unique.ravel(),normals)
        normals=merged[unique.ravel()]
        normals/=np.maximum(np.linalg.norm(normals,axis=1,keepdims=True),1e-10)
        assert len(pts)<65536 and np.allclose(np.sum(self.weights,axis=1),1)
        views,accessors,animations=[],[],[]
        buf=bytearray()
        def store(data):
            views.append(dict(buffer=0,byteOffset=len(buf),byteLength=len(data)))
            buf.extend(data)
            buf.extend(bytes(-len(buf)%4))
            return len(views)-1
        def attr(data,kind='VEC3',dtype='<f4',bounds=False):
            data=np.asarray(data,dtype)
            assert np.isfinite(data).all()
            acc=dict(bufferView=store(data.tobytes()),componentType={'<f4':5126,'u1':5121,'<u2':5123}[dtype],count=len(data),type=kind)
            if bounds:
                acc.update(min=np.atleast_1d(data.min(axis=0)).tolist(),max=np.atleast_1d(data.max(axis=0)).tolist())
            accessors.append(acc)
            return len(accessors)-1
        def mesh(faces):
            ids,index=np.unique(faces.ravel(),return_inverse=True)
            colors=np.ones((len(ids),4))
            if hasattr(self,'translucent'):
                colors[ids<self.translucent,3]=.71
            attrs=dict(POSITION=attr(pts[ids],bounds=True),NORMAL=attr(normals[ids]),
                       TEXCOORD_0=attr(uv[ids],'VEC2'),
                       COLOR_0=attr(colors,'VEC4'),
                       JOINTS_0=attr(np.asarray(self.bind)[ids],'VEC4','u1'),
                       WEIGHTS_0=attr(np.asarray(self.weights)[ids],'VEC4'))
            primitive=dict(attributes=attrs,indices=attr(index.ravel(),'SCALAR','<u2'),material=0)
            return dict(primitives=[primitive])
        if hasattr(self,'mane') or hasattr(self,'train'):
            start,end=self.train if hasattr(self,'train') else self.mane
            meshes=[mesh(np.concatenate([tris[:start],tris[end:]])),mesh(tris[start:end])]
        else:
            meshes=[mesh(tris)]
        nodes=[]
        inverse=[]
        for name,(index,parent,position) in self.joints.items():
            local=position if not parent else position-self.joints[parent][2]
            nodes.append(dict(name=name,translation=local.tolist()))
            if parent:nodes[self.joints[parent][0]].setdefault('children',[]).append(index)
            inv=np.eye(4)
            inv[3,:3]=-position
            inverse.append(inv)
        sk=dict(inverseBindMatrices=attr(inverse,'MAT4'),skeleton=0,joints=list(range(len(nodes))))
        roots=[0,len(nodes)]
        nodes.append(dict(name=self.name,mesh=0,skin=0))
        if len(meshes)>1:
            roots.append(len(nodes))
            nodes.append(dict(name="Train" if hasattr(self,"train") else "Mane",mesh=1,skin=0))
        for clip,ticks in clips or [('idle',49),('eat',25),('sleep',49),('walk',25),('run',17)]:
            times=np.linspace(0,ticks/24,33)
            frames=[pose(clip,i/32) for i in range(33)]
            clock=attr(times,'SCALAR',bounds=True)
            samplers=[]
            channels=[]
            for (joint,path) in frames[0]:
                index=self.joints[joint][0]
                values=np.array([f[joint,path] for f in frames],float)
                if path=='translation':values+=nodes[index]['translation']
                assert values.shape==(33,4 if path=="rotation" else 3),(joint,path,values.shape)
                sampler=attr(values,'VEC4' if path=='rotation' else 'VEC3')
                channels.append(dict(sampler=len(samplers),target=dict(node=index,path=path)))
                samplers.append(dict(input=clock,output=sampler))
            animations.append(dict(name=clip,channels=channels,samplers=samplers))
        image=dict(bufferView=store(png(tex)),mimeType="image/png")
        material=dict(name=self.name+'_coat',pbrMetallicRoughness=dict(baseColorTexture=dict(index=0),metallicFactor=0,roughnessFactor=.9))
        if hasattr(self,'translucent'):
            material.update(alphaMode="BLEND")
        gltf=dict(asset=dict(version="2.0",generator="Pond Journal / "+category),animations=animations,nodes=nodes,
                  skins=[sk],scene=0,scenes=[dict(nodes=roots)],materials=[material],
                  textures=[dict(source=0)],images=[image],accessors=accessors,bufferViews=views,
                  buffers=[dict(byteLength=len(buf))],meshes=meshes)
        meta=json.dumps(gltf,separators=(',',':')).encode()
        meta+=b' '*(-len(meta)%4)
        raw=struct.pack('<4s3I4s',b'glTF',2,28+len(meta)+len(buf),len(meta),b'JSON')+meta+struct.pack('<I4s',len(buf),b'BIN\0')+buf
        Path('art/species/'+self.name+'.glb').write_bytes(raw)
        print(self.name,len(pts),len(tris),len(raw))
