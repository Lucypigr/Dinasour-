extends "res://tests/marine_suite.gd"
## Guard native jaw and tail strokes against legacy animation overrides.
func sweep(anim:Animation,joint:String)->float:
	for i in anim.get_track_count():
		if anim.track_get_type(i)!=Animation.TYPE_ROTATION_3D or not str(anim.track_get_path(i)).ends_with(":"+joint):continue
		var start:Quaternion=anim.track_get_key_value(i,0)
		var peak:=0.
		for n in anim.track_get_key_count(i):
			peak=maxf(peak,start.angle_to(anim.track_get_key_value(i,n)))
		return peak
	return -1.

func run():
	var stage:=Node3D.new()
	root.add_child(stage)
	var factory:=preload("res://Habitat.gd").new()
	for key in ["blue_tang","ocellaris_clownfish","threadfin_butterflyfish","lionfish"]:
		var body:=factory.create_animal_visual(stage,1,key)
		var player:AnimationPlayer=body.get_meta("animation_player")
		var feeding:=player.get_animation("water_forage")
		var swim:=player.get_animation("swim")
		check(body.get_meta("motion_sources").water_forage=="authored/native",key+" native forage")
		check(sweep(feeding,"jaw")>.25 and sweep(swim,"jaw")<.08,key+" food intake jaw")
		check(sweep(swim,"caudal")>.4 and sweep(swim,"caudal")>sweep(player.get_animation("drift"),"caudal"),key+" tail thrust")
		check(sweep(swim,"port")>.15 and sweep(swim,"starboard")>.15,key+" pectoral fins")
		var mesh:MeshInstance3D=body.find_children("*","MeshInstance3D",true,false)[0]
		check(mesh.mesh.get_surface_count()==1 and mesh.get_active_material(0).albedo_texture!=null,key+" pigment atlas")
		body.free()
	for child in [factory.camera,factory.sun,factory.bowl,factory.starter_gate]:child.free()
	factory.free()
	stage.free()
	quit(int(fails>0))
