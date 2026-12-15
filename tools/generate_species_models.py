"""Original Pond Journal low-poly species meshes, rig and nine loop animations.
Run from project root: blender --background --python tools/generate_species_models.py
No downloaded inputs. Blender coordinates map forward X to glTF +Z.
"""
import bpy, math, os, json, struct
from mathutils import Vector
from math import sin, cos, pi
ROOT=os.path.abspath(os.path.join(os.path.dirname(__file__),'..'))
OUT=os.path.join(ROOT,'art','species');os.makedirs(OUT,exist_ok=True)
def coord(p): x,y,z=p;return Vector((y,-x,z))
def color(s): return tuple(int(s[i:i+2],16)/255 for i in (0,2,4))+(1,)
class Animal:
 def __init__(self,key,colors):
  bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
  self.key=key;self.v=[];self.f=[];self.weights=[];self.mi=[];self.bones={};self.mats=[]
  for name,c in colors.items():
   m=bpy.data.materials.new(name);m.diffuse_color=color(c);m.use_nodes=True
   m.node_tree.nodes.get('Principled BSDF').inputs['Base Color'].default_value=color(c)
   m.node_tree.nodes.get('Principled BSDF').inputs['Roughness'].default_value=.88
   self.mats.append(m)
  self.colors=list(colors)
 def bone(self,n,a,b,parent=None): self.bones[n]=(a,b,parent)
 def loft(self,rings,material,sides=8):
  # Rings: center, lateral radius, vertical/normal radius and bone name.
  start=len(self.v);idx=self.colors.index(material)
  for i,(p,r1,r2,b) in enumerate(rings):
   c=Vector(p);prev=Vector(rings[max(0,i-1)][0]);nxt=Vector(rings[min(len(rings)-1,i+1)][0])
   tangent=(nxt-prev).normalized();side=Vector((0,1,0));side=(side-tangent*side.dot(tangent)).normalized()
   if side.length<.5:side=Vector((1,0,0))
   up=tangent.cross(side).normalized()
   for j in range(sides):
    phase=(j+.5)*2*pi/sides
    self.v.append(coord(c+side*r1*cos(phase)+up*r2*sin(phase)))
    w={b:1.}
    if i>0 and rings[i-1][3]!=b:w={b:.65,rings[i-1][3]:.35}
    self.weights.append(w)
  for i in range(len(rings)-1):
   for j in range(sides):
    a=start+i*sides+j;b=start+i*sides+(j+1)%sides
    self.f.append((a,b,b+sides,a+sides));self.mi.append(idx)
  self.f.extend([tuple(reversed(range(start,start+sides))),tuple(range(start+(len(rings)-1)*sides,start+len(rings)*sides))]);self.mi.extend([idx,idx])
 def pod(self,center,scale,bone,mat,sides=8):
  x,y,z=center;a,b,c=scale
  self.loft([((x-a,y,z),.08*b,.08*c,bone),((x-a*.65,y,z),b*.75,c*.75,bone),((x,y,z),b,c,bone),((x+a*.65,y,z),b*.75,c*.75,bone),((x+a,y,z),.08*b,.08*c,bone)],mat,sides)
 def limb(self,name,a,b,c,d,thick,parent='body'):
  self.bone(name,a,b,parent);self.bone(name+'shin',b,c,name);self.bone(name+'foot',c,d,name+'shin')
  self.loft([(a,thick,thick,name),(b,thick*.72,thick*.72,name+'shin'),(c,thick*.43,thick*.45,name+'foot'),(d,thick*.55,thick*.35,name+'foot')],'skin',7)
  for off in [-.09,0,.09]:
   self.loft([((d[0]-.1,d[1]+off,d[2]),.047,.045,name+'foot'),((d[0]+.14,d[1]+off,d[2]-.015),.018,.018,name+'foot')],'dark',5)
 def finish(self):
  arm=bpy.data.armatures.new(self.key+'_rig');rig=bpy.data.objects.new(self.key+'_rig',arm);bpy.context.collection.objects.link(rig);bpy.context.view_layer.objects.active=rig;rig.select_set(True);bpy.ops.object.mode_set(mode='EDIT')
  for n,(a,b,p) in self.bones.items():
   e=arm.edit_bones.new(n);e.head=coord(a);e.tail=coord(b)
   if p:e.parent=arm.edit_bones[p]
  bpy.ops.object.mode_set(mode='OBJECT')
  mesh=bpy.data.meshes.new(self.key+'_mesh');mesh.from_pydata(self.v,[],self.f);mesh.update()
  obj=bpy.data.objects.new(self.key+'_body',mesh);bpy.context.collection.objects.link(obj)
  for m in self.mats:mesh.materials.append(m)
  for p,mi in zip(mesh.polygons,self.mi):p.material_index=mi
  for n in self.bones:obj.vertex_groups.new(name=n)
  for i,w in enumerate(self.weights):
   for n,val in w.items():obj.vertex_groups[n].add([i],val,'REPLACE')
  obj.parent=rig;mod=obj.modifiers.new('Skin','ARMATURE');mod.object=rig
  rig.animation_data_create()
  for clip in ['idle','walk','run','eat','rest','drink','alert','social','forage']+(['swim','dive','wade','bask','water_forage','bottom_walk'] if getattr(self,'water_clips',False) else [])+getattr(self,'extra_clips',[]):
   act=bpy.data.actions.new(clip);rig.animation_data.action=act
   frames=24 if clip=='run' else 36 if clip=='walk' else 60
   for f in range(0,frames+1,frames//4):
    phase=2*pi*f/frames
    if hasattr(self,"pose_bird"):bpy.context.scene.frame_set(f+1)
    for b in rig.pose.bones:
     n=b.name;b.rotation_mode='XYZ';b.rotation_euler=(0,0,0);b.location=(0,0,0);b.scale=(1,1,1)
     if n.startswith(('leg','arm')) and not n.endswith(('shin','foot')):
      sign=-1 if 'R' in n else 1
      if 'front' in n:sign=-sign
      if clip in ('walk','run'):b.rotation_euler.x=sign*(.42 if clip=='run' else .26)*cos(phase)
      if clip=='rest':b.rotation_euler.x=.32
     if n.endswith('shin') and clip in ('walk','run'):b.rotation_euler.x=max(0,sin(phase+ (pi if 'R' in n else 0)))*.34
     if n in ('neck','neck2','head'):
      b.rotation_euler.x={'eat':.24,'drink':.40,'rest':.16,'forage':.25,'alert':-.13}.get(clip,0)+.045*sin(phase)
      b.rotation_euler.z=.09*sin(phase) if clip in ('alert','social') else .025*sin(phase)
     if n=='jaw':b.rotation_euler.x=(.18+.12*sin(phase)) if clip=='eat' else .015
     if n.startswith('tail'):b.rotation_euler.z=.13*sin(phase)
     if n=='body' and clip=='rest':b.location.z=-.12
     # Phase 24.2 locomotion profile; keep earlier species' animation unchanged.
     if self.key=='red_kangaroo' and clip in ('walk','run'):
      if n.startswith('leg') and len(n)==4:b.rotation_euler.x=.48*cos(phase)
      if n.endswith('shin'):b.rotation_euler.x=.45*max(0,sin(phase))
      if n=='body':b.location.z=.08*sin(phase)**2
     if self.key in ('gorilla','chimpanzee','orangutan','japanese_macaque','ring_tailed_lemur','proboscis_monkey') and n.startswith('armfront') and not n.endswith(('shin','foot')):
      if clip=='social':b.rotation_euler.x=.30+.22*sin(phase);b.rotation_euler.z=.24*cos(phase)
      if clip in ('walk','run'):b.rotation_euler.x=(-1 if 'R' in n else 1)*.45*cos(phase)
     if self.key=='meerkat' and clip=='alert':
      if n=='body':b.rotation_euler.x=-.55
      if n in ('neck','head'):b.rotation_euler.x=.28

     if getattr(self,'water_clips',False):
      swim=clip in ('swim','dive','water_forage')
      if n.startswith(('leg','arm')) and not n.endswith(('shin','foot')) and swim:
       sign=-1 if 'R' in n else 1
       b.rotation_euler.x=.48*cos(phase+sign*.7);b.rotation_euler.z=sign*(.35+.12*sin(phase))
      if n.startswith('tail') or (self.key=='green_anaconda' and n.startswith('neck')):
       if swim or self.key=='green_anaconda' and clip in ('walk','run'):b.rotation_euler.z=.42*sin(phase+len(n)*.7)
      if n.startswith('leg') and not n.endswith(('shin','foot')) and clip in ('wade','bottom_walk'):b.rotation_euler.x=(-1 if 'R' in n else 1)*.30*cos(phase)
      if n=='head' and clip=='water_forage':b.rotation_euler.x=.30+.20*sin(phase)
      if n=='body' and clip=='bask':b.location.z=-.035
     if hasattr(self,'pose_bird'):self.pose_bird(b,clip,phase,f/frames)
     b.keyframe_insert('rotation_euler',frame=f+1,group=n);b.keyframe_insert('location',frame=f+1,group=n)
     if self.key=='moon_jelly':b.keyframe_insert('scale',frame=f+1,group=n)
   track=rig.animation_data.nla_tracks.new();track.name=clip;track.strips.new(clip,1,act);rig.animation_data.action=None
   if hasattr(self,'pose_bird'):track.mute=True
  for tr in rig.animation_data.nla_tracks:tr.mute=True
  bpy.context.scene.frame_set(1)
  bpy.ops.object.select_all(action='DESELECT');rig.select_set(True);obj.select_set(True);bpy.context.view_layer.objects.active=rig
  path=os.path.join(OUT,self.key+'.glb')
  bpy.ops.export_scene.gltf(filepath=path,export_format='GLB',use_selection=True,export_animations=True,export_animation_mode='NLA_TRACKS')
  if hasattr(self,'pose_bird'):
   rig.animation_data.action=next(tr.strips[0].action for tr in rig.animation_data.nla_tracks if tr.name=='idle')
   bpy.context.scene.frame_set(1)
  # Actual mesh render for catalogue thumbnail, using CPU Cycles (not an illustration).
  scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=6;scene.cycles.use_denoising=False;scene.render.resolution_x=64;scene.render.resolution_y=64;scene.render.resolution_percentage=100;scene.render.film_transparent=True
  allv=[v.co for v in mesh.vertices];lo=Vector(tuple(min(v[i] for v in allv) for i in range(3)));hi=Vector(tuple(max(v[i] for v in allv) for i in range(3)));center=(lo+hi)/2;extent=max(hi-lo)
  bpy.ops.object.camera_add(location=center+Vector((1,-1.3,.65))*extent*2);cam=bpy.context.object;cam.rotation_euler=(center-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=extent*1.15;scene.camera=cam
  bpy.ops.object.light_add(type='AREA',location=center+Vector((2,-2,4))*extent);bpy.context.object.data.energy=extent*extent*130;bpy.context.object.data.shape='DISK';bpy.context.object.data.size=extent*3;bpy.context.object.rotation_euler=(center-bpy.context.object.location).to_track_quat('-Z','Y').to_euler();scene.world.color=(.35,.35,.35)
  scene.render.filepath=os.path.join('/tmp','pond241_'+self.key+'.png');bpy.ops.render.render(write_still=True)
  with open(path,'rb') as f:
   f.seek(12);size=struct.unpack('<I',f.read(4))[0];f.read(4);gltf=json.loads(f.read(size))
  return dict(species=self.key,triangles=sum(len(p.vertices)-2 for p in mesh.polygons),materials=len(self.mats),bones=len(self.bones),bytes=os.path.getsize(path),gltf_materials=len(gltf['materials']),animations=[a['name'] for a in gltf['animations']])
def dinosaur(key):
 # Separate species-specific proportions, head and limb anatomy.
 cfg={
 'allosaurus':(1.60,1.16,.45,1.05,.62,1.95,'72835a','c89e69','99584b'),
 'dilophosaurus':(1.42,.94,.33,1.14,.50,1.90,'527e68','b9aa73','c86b43'),
 'iguanodon':(1.42,1.32,.55,.77,.49,1.66,'8c9561','d9be8b','886b44'),
 'gallimimus':(1.65,.76,.30,1.48,.29,1.64,'b39467','e3d2a4','86654a'),
 'brachiosaurus':(1.78,1.53,.62,2.55,.37,1.70,'72928a','b5c7ab','59776d')}[key]
 h,body,w,neck,head,tail,skin,belly,accent=cfg
 a=Animal(key,{'skin':skin,'belly':belly,'accent':accent,'dark':'39362f','eye':'e8c172','white':'e8dbb6'})
 a.bone('body',(-.5,0,h),(.55,0,h+.1));a.bone('neck',(.53,0,h+.13),(.85,0,h+.13+neck*.55),'body')
 hx=.92+neck*.23;hz=h+neck*.86
 a.bone('neck2',(.85,0,h+.13+neck*.55),(hx,0,hz),'neck');a.bone('head',(hx,0,hz),(hx+head,0,hz),'neck2');a.bone('jaw',(hx+.08,0,hz-.12),(hx+head,0,hz-.12),'head')
 a.bone('tail',(-body*.72,0,h-.03),(-body-tail*.4,0,h-.15),'body');a.bone('tail2',(-body-tail*.4,0,h-.15),(-body-tail,0,h-.32),'tail')
 a.loft([((-body*.85,0,h-.06),w*.52,w*.62,'body'),((-body*.45,0,h),w,w*1.18,'body'),((.1,0,h+.05),w*1.1,w*1.17,'body'),((body*.7,0,h+.15),w*.65,w*.8,'body')],'skin',10)
 a.loft([((.53,0,h+.13),w*.68,w*.68,'neck'),((.70,0,h+.27+neck*.25),w*.48,w*.54,'neck'),((.85,0,h+.13+neck*.55),w*.37,w*.39,'neck2'),((hx,0,hz),w*.37,w*.38,'neck2')],'skin',9)
 a.loft([((-body*.65,0,h-.03),w*.53,w*.54,'tail'),((-body-tail*.18,0,h-.10),w*.37,w*.35,'tail'),((-body-tail*.45,0,h-.17),w*.21,w*.23,'tail2'),((-body-tail,0,h-.32),.025,.035,'tail2')],'skin',8)
 # Head contours: long snout for theropods, narrow beak for gallimimus, herbivore beak for iguanodon.
 a.loft([((hx-.16,0,hz),head*.38,head*.40,'head'),((hx+.10,0,hz+.06),head*.52,head*.48,'head'),((hx+head*.58,0,hz-.015),head*.35,head*.27,'head'),((hx+head,0,hz-.10),head*.22,head*.16,'head')],'skin',9)
 a.loft([((hx,0,hz-.15),head*.39,head*.13,'jaw'),((hx+head*.72,0,hz-.18),head*.29,head*.12,'jaw'),((hx+head,0,hz-.17),head*.18,.035,'jaw')],'belly',7)
 for s in [-1,1]:
  a.pod((hx+.14,s*head*.43,hz+.08),(.09,.055,.085),'head','eye',6);a.pod((hx+.18,s*head*.47,hz+.08),(.04,.025,.045),'head','dark',6)
  if key=='allosaurus':a.loft([((hx+.04,s*head*.34,hz+.17),.10,.10,'head'),((hx+.13,s*head*.36,hz+.39),.035,.03,'head')],'accent',5)
  if key=='dilophosaurus':a.loft([((hx-.13,s*.14,hz+.10),.055,.12,'head'),((hx+.08,s*.16,hz+.48),.055,.19,'head'),((hx+.32,s*.13,hz+.24),.035,.08,'head')],'accent',5)
  label='L' if s>0 else 'R'
  a.limb('leg'+label,(-.38,s*w*.69,h-.16),(-.08,s*w*.79,h*.55),(-.48,s*w*.78,.26),(-.12,s*w*.78,.09),w*.48)
  if key=='brachiosaurus':
   a.limb('legfront'+label,(.78,s*w*.65,h+.23),(.79,s*w*.72,h*.55),(.80,s*w*.72,.27),(1.02,s*w*.72,.09),w*.44)
  elif key=='iguanodon':
   a.limb('arm'+label,(.75,s*w*.72,h+.02),(.90,s*w*.81,h*.59),(1.16,s*w*.80,.29),(1.38,s*w*.80,.12),w*.28)
   a.loft([((1.17,s*w*.80,.30),.08,.08,'arm'+label+'foot'),((1.30,s*(w*.80+.19),.48),.012,.012,'arm'+label+'foot')],'white',5)
  else:
   a.limb('arm'+label,(.60,s*w*.64,h+.07),(.79,s*w*.92,h-.28),(1.02,s*w*.89,h-.36),(1.18,s*w*.89,h-.38),w*.20)
 return a.finish()
def koala():
 a=Animal('koala',{'skin':'989e9e','belly':'dedbd0','accent':'bab7af','dark':'35383b','eye':'24272b','white':'eae6db'})
 a.bone('body',(-.2,0,.48),(.25,0,.61));a.bone('neck',(.22,0,.62),(.40,0,.83),'body');a.bone('head',(.40,0,.83),(.65,0,.88),'neck');a.bone('jaw',(.58,0,.76),(.75,0,.76),'head')
 a.loft([((-.54,0,.47),.19,.23,'body'),((-.27,0,.51),.36,.40,'body'),((.15,0,.57),.34,.35,'body'),((.38,0,.70),.23,.25,'neck')],'skin',10)
 a.pod((.13,0,.34),(.39,.28,.16),'body','belly')
 a.pod((.50,0,.85),(.36,.38,.32),'head','skin',10)
 a.pod((.77,0,.79),(.10,.17,.15),'head','dark',8)
 for s in [-1,1]:
  a.pod((.36,s*.37,1.04),(.14,.20,.23),'head','skin',9);a.pod((.44,s*.42,1.04),(.07,.13,.16),'head','white',8)
  a.pod((.67,s*.29,.91),(.06,.035,.05),'head','eye',6)
  label='L' if s>0 else 'R'
  a.limb('leg'+label,(-.30,s*.23,.45),(-.38,s*.33,.30),(-.29,s*.33,.13),(-.02,s*.33,.08),.15)
  a.limb('armfront'+label,(.21,s*.23,.57),(.38,s*.31,.36),(.45,s*.30,.16),(.65,s*.30,.09),.13)
 return a.finish()
if __name__=='__main__':
 # Explicitly original meshes, descriptions above are design tuning.
 result=[]
 for name in ['koala','allosaurus','dilophosaurus','iguanodon','gallimimus','brachiosaurus']:
  result.append(koala() if name=='koala' else dinosaur(name))
 with open(os.path.join(ROOT,'tools','species_model_stats.json'),'w') as f:json.dump(result,f,indent=2);f.write('\n')
 # Rebuild the six atlas cells from the original mesh renders, preserving existing species.
 atlas=bpy.data.images.load(os.path.join(ROOT,'art','species_atlas.png'),check_existing=False)
 pixels=list(atlas.pixels[:]);w,h=atlas.size
 for index,key in enumerate(['brachiosaurus','koala','allosaurus','dilophosaurus','iguanodon','gallimimus'],34):
  thumb=bpy.data.images.load(os.path.join('/tmp','pond241_'+key+'.png'),check_existing=False);t=list(thumb.pixels[:]);x=(index%8)*64;y=h-(index//8+1)*64
  for row in range(64):
   at=4*((y+row)*w+x);pixels[at:at+256]=t[row*256:(row+1)*256]
  bpy.data.images.remove(thumb)
 atlas.pixels[:]=pixels;atlas.filepath_raw=os.path.join(ROOT,'art','species_atlas.png');atlas.file_format='PNG';atlas.save()
