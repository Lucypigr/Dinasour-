extends RefCounted
## One vertex-colored surface per distant person. Original articulated nodes stay
## available for close observation, selection and all simulation operations.
var meshes:Dictionary={}
var material:=StandardMaterial3D.new()
var far_count:=0

func _init():
 material.vertex_color_use_as_albedo=true
 material.vertex_color_is_srgb=true
 material.roughness=.95

func merge_person(person:Node3D)->ArrayMesh:
 if person.has_meta("profile"):return preload("res://ParkPeople.gd").proxy(person.get_meta("profile"))
 var surface:=SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 var inverse:=person.global_transform.affine_inverse()
 for part:MeshInstance3D in person.find_children("*","MeshInstance3D",true,false):
  if not part.is_visible_in_tree() or part.mesh==null:continue
  var matrix:=inverse*part.global_transform
  var normal_matrix:=matrix.basis.inverse().transposed()
  for n in part.mesh.get_surface_count():
   var arrays:=part.mesh.surface_get_arrays(n)
   var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
   var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
   var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
   var mat:Material=part.get_active_material(n)
   var color:Color=mat.albedo_color if mat is StandardMaterial3D else Color.WHITE
   for j in (indices.size() if not indices.is_empty() else vertices.size()):
    var index:int=indices[j] if not indices.is_empty() else j
    surface.set_color(color)
    surface.set_normal((normal_matrix*normals[index]).normalized() if not normals.is_empty() else Vector3.UP)
    surface.add_vertex(matrix*vertices[index])
 surface.set_material(material)
 return surface.commit()

func set_far(person:Node3D,key:String,far:bool):
 if person.get_meta("crowd_far",false)==far:return
 var proxy:MeshInstance3D=person.get_node_or_null("CrowdLOD")
 if far:
  if proxy==null:
   if not meshes.has(key):meshes[key]=merge_person(person)
   if meshes[key]==null:return
   proxy=MeshInstance3D.new()
   proxy.name="CrowdLOD";proxy.mesh=meshes[key]
   if person.has_meta("profile"):
    var walker:=ShaderMaterial.new()
    walker.shader=preload("res://art/walker.gdshader")
    proxy.material_override=walker
    proxy.extra_cull_margin=.4
   person.add_child(proxy)
  var original:Array[Node3D]=[]
  for child in person.get_children():
   if child is Node3D and child!=proxy and child.visible:
    original.append(child);child.hide()
  person.set_meta("crowd_original",original)
  if person.has_meta("profile"):proxy.position.y=preload("res://ParkPeople.gd").DECK/person.scale.y
  proxy.show()
 else:
  for child in person.get_meta("crowd_original",[]):
   if is_instance_valid(child):child.show()
  person.remove_meta("crowd_original")
  if is_instance_valid(proxy):proxy.hide()
 person.set_meta("crowd_far",far)

func distant(park:Node,person:Node3D)->bool:
 # Conservative orthographic projected size; keep near zoom / selected details.
 if park.watching:return false
 if park.camera.projection==Camera3D.PROJECTION_ORTHOGONAL and person.has_meta("profile"):
  var viewport:Vector2=park.get_viewport().get_visible_rect().size
  var span:float=viewport.y if park.camera.keep_aspect==Camera3D.KEEP_HEIGHT else viewport.x
  var pixels:float=1.8*person.scale.x*span/park.camera.size
  if pixels<(28. if person.get_meta("crowd_far",false) else 24.):return true
 if park.camera.size<36:return false
 var distance:=Vector2(person.position.x-park.camera_control.center.x,person.position.z-park.camera_control.center.z).length()
 return distance>28 or (park.camera.size>58 and distance>10)

func update(park:Node):
 far_count=0
 for g in park.visitors:
  var far:bool=distant(park,g.node) and not park.guest_mode and g.get("state")!="transport_ride"
  set_far(g.node,"guest:"+str(g.get("type",0)),far)
  if far:far_count+=1
 for w in park.staff.workers:
  var far:bool=distant(park,w.node) and not park.staff_mode and not w.node.has_meta("patient")
  set_far(w.node,"staff:"+w.role,far)
  if far:far_count+=1
