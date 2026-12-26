"""Check actual canopy GLB joints and planted feet at each authored key."""
import hashlib
import json
from pathlib import Path
import numpy as np
from scipy.spatial.transform import Rotation


def validate(row):
    pterosaur=row['species'] in ('pteranodon','quetzalcoatlus','rhamphorhynchus')
    raw=Path(row['file']).read_bytes()
    assert hashlib.sha256(raw).hexdigest()==row['sha256']
    stop=20+int.from_bytes(raw[12:16],'little')
    doc=json.loads(raw[20:stop])
    def read(index):
        acc=doc['accessors'][index]
        view=doc['bufferViews'][acc['bufferView']]
        width=dict(VEC3=3,VEC4=4,MAT4=16)[acc['type']]
        dtype={5126:'<f4',5121:'u1'}[acc['componentType']]
        return np.frombuffer(raw,dtype,acc['count']*width,
            stop+8+view.get('byteOffset',0)+acc.get('byteOffset',0)).reshape(-1,width)
    def attr(key):
        return np.concatenate([read(m['primitives'][0]['attributes'][key]) for m in doc['meshes']])
    pos=attr('POSITION')
    joints=attr('JOINTS_0')
    weights=attr('WEIGHTS_0')
    inv=read(doc['skins'][0]['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
    nodes=doc['nodes']
    parent={child:i for i,n in enumerate(nodes) for child in n.get('children',[])}
    count={'great_white_pelican':22,'white_stork':22,'north_island_kiwi':11}.get(row['species'],16)
    assert len(doc['animations'])==row['animation_count']==count
    assert [a['name'] for a in doc['animations']]==row['animations']
    for anim in doc['animations']:
        clip=anim['name']
        if not (pterosaur and clip=='run') and clip not in ['idle','walk','eat','rest','perch','glide','drink','forage','nest','water_forage']:continue
        paths={(c['target']['node'],c['target']['path']):read(anim['samplers'][c['sampler']]['output'])
               for c in anim['channels']}
        y=np.zeros((33,len(pos)))
        matrices=[]
        for i in range(len(inv)):
            m=np.repeat(np.eye(4)[None],33,axis=0)
            m[:,:3,3]=paths.get((i,'translation'),nodes[i]['translation'])
            m[:,:3,:3]=Rotation.from_quat(paths[i,'rotation']).as_matrix()
            if (i,'scale') in paths:m[:,:3,:3]*=paths[i,'scale'][:,None,:]
            world=matrices[parent[i]]@m if i in parent else m
            matrices.append(world)
            v,slot=np.where((joints==i)&(weights>0))
            coords=(world@inv[i])[:,1]
            y[:,v]+=(np.einsum('ij,kj->ik',coords[:,:3],pos[v])+coords[:,3:])*weights[v,slot]
        def low(names):
            ids=[i for i,n in enumerate(nodes) if n['name'] in names]
            return y[:,np.isin(joints[:,0],ids)].min(axis=1)
        foot=low(['footL','footR'])
        if pterosaur and clip!='glide':
            # Ground contact on diagonally opposite limbs, including during a step.
            wrist=low(['L4','R4'])
            assert abs(wrist).max()<.002,(row['species'],clip,wrist.min(),wrist.max())
            if clip in ('walk','run'):
                cycle=.26 if clip=='walk' else .328
                for joint in ('footL','footR','L4','R4'):
                    contact=low([joint])<.002
                    dz=np.diff(matrices[next(i for i,n in enumerate(nodes) if n['name']==joint)][:,2,3])
                    planted=contact[:-1]&contact[1:]
                    assert planted.sum()==16 and np.allclose(dz[planted],-cycle/32,atol=.0001),joint
        if clip=='water_forage':
            surface=.255 if row['species']=='great_white_pelican' else .34
            tip=low(['head','pouch'])-surface
            skull=(np.abs(pos[:,0])>.047)&(joints[:,0]==next(i for i,n in enumerate(nodes) if n['name']=='head'))
            assert tip.min()<0<tip.max() and y[:,skull].min()>surface,(row['species'],tip.min(),tip.max())
        elif clip=='glide':
            assert foot.min()>.01, (row['species'],clip,foot.min())
        else:
            assert y.min()>-.002 and abs(foot).max()<.002,(row['species'],clip,y.min(),foot.max())
        if clip=='drink':
            assert 0<=low(['head','jaw','pouch']).min()<.015
        if clip=='eat':
            assert 0<=low(['head','jaw','pouch']).min()<.01
        print('PASS',row['species'],clip)


rows={r['species']:r for r in json.loads(Path('tools/bird_model_stats.json').read_text())}
for key in ('blue_yellow_macaw','scarlet_macaw','sulphur_cockatoo','african_grey','toco_toucan',
            'indian_peafowl','bald_eagle','snowy_owl','barn_owl','great_white_pelican','white_stork','north_island_kiwi',
            'pteranodon','quetzalcoatlus','rhamphorhynchus'):
    validate(rows[key])
