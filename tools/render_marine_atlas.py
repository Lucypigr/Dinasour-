"""Render actual selected/imported models and preserve existing 85 atlas tiles."""
import bpy,os,sys,json,math,struct,hashlib
from mathutils import Vector
ROOT=os.path.abspath(os.path.join(os.path.dirname(__file__),'..'))
keys=['whale_shark','blacktip_reef_shark','scalloped_hammerhead','reef_manta','bottlenose_dolphin','dugong','california_sea_lion','ringed_seal','sea_otter','green_sea_turtle','hawksbill','ocellaris_clownfish','blue_tang','lionfish','threadfin_butterflyfish','giant_pacific_octopus','moon_jelly','mosasaurus','plesiosaurus','ichthyosaurus']
external={}
old=bpy.data.images.load(os.path.join(ROOT,'art/bird_atlas.png'));w,h=old.size;pixels=list(old.pixels[:]);newh=896;buf=[0.]*(w*newh*4)
for row in range(h):buf[(newh-h+row)*w*4:(newh-h+row+1)*w*4]=pixels[row*w*4:(row+1)*w*4]
stats=[]
for index,key in enumerate(keys,85):
 path=os.path.join(ROOT,'art/species',key+'.glb')
 bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
 bpy.ops.import_scene.gltf(filepath=path)
 for o in list(bpy.context.scene.objects):
  if o.animation_data:o.animation_data_clear()
  if o.type=='ARMATURE':
   for b in o.pose.bones:b.matrix_basis.identity()
 bpy.context.view_layer.update()
 dg=bpy.context.evaluated_depsgraph_get()
 meshes=[o.evaluated_get(dg) for o in bpy.context.scene.objects if o.type=='MESH']
 coords=[o.matrix_world@v.co for o in meshes for v in o.data.vertices]
 lo=Vector(tuple(min(v[i] for v in coords) for i in range(3)));hi=Vector(tuple(max(v[i] for v in coords) for i in range(3)));center=(lo+hi)/2;e=max(hi-lo)
 scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=8;scene.cycles.use_denoising=False;scene.render.resolution_x=64;scene.render.resolution_y=64;scene.render.resolution_percentage=100;scene.render.film_transparent=True;scene.world.color=(.5,.5,.5)
 bpy.ops.object.camera_add(location=center+Vector((1.6,-1.0,.54))*e*2);cam=bpy.context.object;cam.rotation_euler=(center-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=e*1.20;scene.camera=cam
 bpy.ops.object.light_add(type='AREA',location=center+Vector((2,-2,4))*e);light=bpy.context.object;light.data.energy=e*e*200;light.data.size=e*3;light.rotation_euler=(center-light.location).to_track_quat('-Z','Y').to_euler()
 scene.render.filepath='/tmp/pond245_'+key+'.png';bpy.ops.render.render(write_still=True)
 thumb=bpy.data.images.load(scene.render.filepath,check_existing=False);t=list(thumb.pixels[:]);x=index%8*64;y=newh-(index//8+1)*64
 for row in range(64):
  at=4*((y+row)*w+x);buf[at:at+256]=t[row*256:(row+1)*256]
 bpy.data.images.remove(thumb)
 raw=open(path,'rb').read();g=json.loads(raw[20:20+struct.unpack_from('<I',raw,12)[0]])
 tris=sum(g['accessors'][p['indices']]['count']//3 for m in g['meshes'] for p in m['primitives'] if 'indices' in p)
 accessors=[g['accessors'][pr['attributes']['POSITION']] for m in g['meshes'] for pr in m['primitives']]
 local_lo=[min(x['min'][i] for x in accessors) for i in range(3)];local_hi=[max(x['max'][i] for x in accessors) for i in range(3)]
 stats.append(dict(species=key,mesh_local_bounds_min=local_lo,mesh_local_bounds_max=local_hi,mesh_local_dimensions=[round(local_hi[i]-local_lo[i],6) for i in range(3)],triangles=tris,materials=len(g.get('materials',[])),bones=sum(len(s['joints']) for s in g['skins']),bytes=len(raw),sha256=hashlib.sha256(raw).hexdigest(),animations=[a['name'] for a in g['animations']],source='Animundo CC BY 4.0' if key in external else 'Pond Journal original reef' if key in ('blue_tang','lionfish','threadfin_butterflyfish','ocellaris_clownfish') else 'Pond Journal original pelagic' if key in ('whale_shark','blacktip_reef_shark','scalloped_hammerhead','reef_manta') else 'Pond Journal original marine mammals' if key in ('bottlenose_dolphin','dugong','california_sea_lion','ringed_seal','sea_otter') else 'Pond Journal original sea turtles' if key in ('green_sea_turtle','hawksbill') else 'Pond Journal original Blender',url='https://animundo.app/animals/'+external[key]+'/' if key in external else None))
 print('ATLAS',key,flush=True)
new=bpy.data.images.new('marine_atlas',width=w,height=newh,alpha=True);new.pixels[:]=buf;new.filepath_raw=os.path.join(ROOT,'art/marine_atlas.png');new.file_format='PNG';new.save()
with open(os.path.join(ROOT,'tools','marine_model_stats.json'),'w') as f:json.dump(stats,f,indent=2)
