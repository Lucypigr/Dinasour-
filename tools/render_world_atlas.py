"""Render actual selected GLBs in Blender. Use existing atlas, extending to 8x8."""
import bpy, os, json, math, struct, hashlib
from mathutils import Vector
ROOT=os.path.abspath(os.path.join(os.path.dirname(__file__),'..'))
keys=['giant_panda','red_panda','snow_leopard','sun_bear','japanese_macaque','bactrian_camel','gorilla','chimpanzee','orangutan','ring_tailed_lemur','proboscis_monkey','tufted_capuchin','cheetah','cape_buffalo','meerkat','red_kangaroo','tree_kangaroo','eurasian_lynx','cassowary','thomson_gazelle']
external={'tufted_capuchin':'tufted_capuchin','cheetah':'cheetah','cape_buffalo':'cape_buffalo','tree_kangaroo':'lumholtz_tree_kangaroo','eurasian_lynx':'lynx','cassowary':'southern_cassowary','thomson_gazelle':'gazelle'}
atlas_path=os.path.join(ROOT,'art/species_atlas.png')
old=bpy.data.images.load(atlas_path,check_existing=False);w,h=old.size;pixels=list(old.pixels[:]);newh=512
buf=[0.0]*(512*512*4)
for row in range(h):
 orig=row*w*4;dst=(newh-h+row)*w*4;buf[dst:dst+w*4]=pixels[orig:orig+w*4]
stats=[]
for index,key in enumerate(keys,40):
 path=os.path.join(ROOT,'art','species',key+'.glb')
 bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
 bpy.ops.import_scene.gltf(filepath=path)
 meshes=[o for o in bpy.context.scene.objects if o.type=='MESH']
 coords=[o.matrix_world@Vector(v) for o in meshes for v in o.bound_box]
 lo=Vector(tuple(min(v[i] for v in coords) for i in range(3)));hi=Vector(tuple(max(v[i] for v in coords) for i in range(3)));center=(lo+hi)/2;extent=max(hi-lo)
 for o in bpy.context.scene.objects:
  if o.animation_data:o.animation_data_clear()
 scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=12;scene.cycles.use_denoising=False;scene.render.resolution_x=64;scene.render.resolution_y=64;scene.render.resolution_percentage=100;scene.render.film_transparent=True;scene.world.color=(.45,.45,.45)
 bpy.ops.object.camera_add(location=center+Vector((1,-1.4,.55))*extent*2);cam=bpy.context.object;cam.rotation_euler=(center-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=extent*1.20;scene.camera=cam
 bpy.ops.object.light_add(type='AREA',location=center+Vector((2,-2,4))*extent);light=bpy.context.object;light.data.energy=extent*extent*200;light.data.shape='DISK';light.data.size=extent*3;light.rotation_euler=(center-light.location).to_track_quat('-Z','Y').to_euler()
 scene.render.filepath='/tmp/pond242_'+key+'.png';bpy.ops.render.render(write_still=True)
 thumb=bpy.data.images.load(scene.render.filepath,check_existing=False);t=list(thumb.pixels[:]);x=(index%8)*64;y=newh-(index//8+1)*64
 for row in range(64):
  at=4*((y+row)*512+x);buf[at:at+256]=t[row*256:(row+1)*256]
 bpy.data.images.remove(thumb)
 raw=open(path,'rb').read();g=json.loads(raw[20:20+struct.unpack_from('<I',raw,12)[0]])
 tris=sum(g['accessors'][p['indices']]['count']//3 for m in g['meshes'] for p in m['primitives'] if 'indices' in p)
 stats.append(dict(species=key,triangles=tris,materials=len(g['materials']),bones=sum(len(s['joints']) for s in g['skins']),bytes=len(raw),sha256=hashlib.sha256(raw).hexdigest(),animations=[a['name'] for a in g['animations']],source='Animundo CC BY 4.0' if key in external else 'original Blender',url='https://animundo.app/animals/'+external[key]+'/' if key in external else None))
new=bpy.data.images.new('species_atlas_60',width=512,height=512,alpha=True);new.pixels[:]=buf;new.filepath_raw=atlas_path;new.file_format='PNG';new.save()
with open(os.path.join(ROOT,'tools','world_model_stats.json'),'w') as f:json.dump(stats,f,indent=2);f.write('\n')
