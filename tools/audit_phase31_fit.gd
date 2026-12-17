extends SceneTree
## Bake actual skin in native Compatibility renderer, not raw rest mesh bounds.
func _initialize():call_deferred("run")
func run():
 if DisplayServer.get_name()=="headless":quit(1);return
 var h:Node=preload("res://Habitat.gd").new()
 var stage:=Node3D.new();root.add_child(stage)
 var result:Dictionary={}
 for key in preload("res://ParkSpecies.gd").DATA:
  var b:Node3D=h.create_animal_visual(stage,1,key)
  var m:Node3D=b.get_meta("motion_model");var player:AnimationPlayer=b.get_meta("animation_player")
  player.play("idle");player.advance(0)
  var bounds:=AABB();var first:=true
  for piece:MeshInstance3D in m.find_children("*","MeshInstance3D",true,false):
   var baked:Mesh=piece.bake_mesh_from_current_skeleton_pose() if piece.skin!=null else null
   var aabb:AABB=baked.get_aabb() if baked!=null else piece.get_aabb()
   var box: AABB=(b.global_transform.affine_inverse()*piece.global_transform)*aabb
   bounds=box if first else bounds.merge(box);first=false
  var target:float=preload("res://ParkSpecies.gd").DATA[key].length
  var actual:float=maxf(bounds.size.x,bounds.size.z)
  var scale:float=m.scale.x
  var flight:Dictionary=preload("res://ParkSpecies.gd").FLIGHT
  var fit:float=target/maxf(.00001,actual)
  if flight.has(key) and float(flight[key][0])>0:fit=minf(target/maxf(.00001,bounds.size.x),float(flight[key][0])/maxf(.00001,bounds.size.z))
  # Only correct genuine large discrepancies. Existing suitable model proportions stay untouched.
  if key!="capybara" and (absf(fit-1)>.12 or absf(bounds.position.y)>maxf(.015,target*.06)):
   var s:float=scale*fit
   var y:float=(m.position.y-bounds.position.y)*fit
   var cx:float=(m.position.x-bounds.get_center().x)*fit
   var cz:float=(m.position.z-bounds.get_center().z)*fit
   result[key]=[s,y,cx,cz,bounds.size.y*fit*.45,target,actual,bounds.position.y]
  b.free()
  await process_frame
 print("FIT ",JSON.stringify(result))
 var f:=FileAccess.open(OS.get_environment("P31_FIT_FILE"),FileAccess.WRITE)
 f.store_string(JSON.stringify(result));f.close()
 h.free();stage.free();await process_frame;quit()
