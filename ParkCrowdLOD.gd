extends RefCounted
## Distant people retain recognizable body/head/legs with one shared instanced material.
## They still use the actual simulation node, routes, queues and animations.
var sphere:MultiMeshInstance3D
var boxes:MultiMeshInstance3D
var hidden:Dictionary={}
var count:=0

func batch(park:Node,mesh:Mesh)->MultiMeshInstance3D:
 var mat:=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 var out:=MultiMeshInstance3D.new()
 var data:=MultiMesh.new()
 data.transform_format=MultiMesh.TRANSFORM_3D
 data.use_colors=true
 data.mesh=mesh
 out.multimesh=data
 out.material_override=mat
 out.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 park.add_child(out)
 return out

func update(park:Node):
 if not is_instance_valid(park.camera_control):return
 if not is_instance_valid(sphere):
  var low:=SphereMesh.new();low.radial_segments=6;low.rings=3;low.radius=.5;low.height=1.0
  sphere=batch(park,low);boxes=batch(park,BoxMesh.new())
 var people:Array=[]
 var present:Dictionary={}
 for g in park.visitors:people.append([g.node,Color(["844c42","397e76","698451","cc9852","566c99","8264a0"][park.guests.EXP.type_of(g)])])
 for w in park.staff.workers:people.append([w.node,Color(park.staff.ROLES[w.role].color)])
 var far:Array=[]
 for pair in people:
  var node:Node3D=pair[0]
  if not is_instance_valid(node):continue
  var id:=node.get_instance_id()
  present[id]=true
  var dist:=Vector2(node.position.x-park.camera_control.center.x,node.position.z-park.camera_control.center.z).length()
  var lod:bool=not park.watching and park.camera.size>=38 and (dist>18 or park.camera.size>=70)
  if lod:
   if not hidden.has(id):hidden[id]=node;node.hide()
   far.append(pair)
  elif hidden.has(id):
   node.show();hidden.erase(id)
 for id in hidden.keys():
  if not present.has(id):hidden.erase(id)
 count=far.size()
 # Grow only when needed; visible count does not reallocate the GPU buffer each frame.
 for group in [sphere,boxes]:
  if group.multimesh.instance_count<count*2:
   group.multimesh.instance_count=maxi(count*2,group.multimesh.instance_count*2)
  group.multimesh.visible_instance_count=count*2
 for i in count:
  var person:Node3D=far[i][0]
  var t:=person.transform
  sphere.multimesh.set_instance_transform(i*2,t*Transform3D(Basis.from_scale(Vector3(.36,.50,.29)),Vector3(0,.61,0)))
  sphere.multimesh.set_instance_color(i*2,far[i][1])
  sphere.multimesh.set_instance_transform(i*2+1,t*Transform3D(Basis.from_scale(Vector3(.29,.32,.27)),Vector3(0,.93,0)))
  sphere.multimesh.set_instance_color(i*2+1,Color("d2aa84"))
  for leg in 2:
   boxes.multimesh.set_instance_transform(i*2+leg,t*Transform3D(Basis.from_scale(Vector3(.16,.42,.19)),Vector3(-.1 if leg==0 else .1,.22,0)))
   boxes.multimesh.set_instance_color(i*2+leg,Color("4c5156"))
