extends "res://tests/reef.gd"
## Check the native skeleton after all runtime motion patches are installed.
func run():
	var stage:=Node3D.new()
	root.add_child(stage)
	var factory:=preload("res://Habitat.gd").new()
	for key in ["whale_shark","blacktip_reef_shark","scalloped_hammerhead","reef_manta"]:
		var body:=factory.create_animal_visual(stage,1,key)
		var player:AnimationPlayer=body.get_meta("animation_player")
		var feeding:=player.get_animation("water_forage")
		var swim:=player.get_animation("swim")
		var drift:=player.get_animation("drift")
		check(body.get_meta("motion_sources").water_forage=="authored/native",key+" native forage")
		check(sweep(feeding,"jaw")>.2 and sweep(swim,"jaw")<.06,key+" active jaw")
		if key=="reef_manta":
			for wing in ["L","R"]:
				check(sweep(swim,wing)>.4 and sweep(swim,wing+"2")>.5 and sweep(swim,wing+"3")>.4,wing+" wing chain")
				check(sweep(feeding,wing+"horn")>.3,wing+" cephalic feeding fin")
		else:
			check(sweep(swim,"trunk")>.1 and sweep(swim,"tail")>.34,key+" trunk to peduncle")
			check(sweep(swim,"fin")>.48 and sweep(drift,"fin")<.25,key+" cruise versus drift")
		var seamless:=true
		for clip in [feeding,swim,drift]:
			for i in clip.get_track_count():
				if clip.track_get_type(i)!=Animation.TYPE_ROTATION_3D:continue
				var first:Quaternion=clip.track_get_key_value(i,0)
				var last:Quaternion=clip.track_get_key_value(i,clip.track_get_key_count(i)-1)
				if first.angle_to(last)>.002:seamless=false
		check(seamless,key+" continuous cycle")
		body.free()
	for child in [factory.camera,factory.sun,factory.bowl,factory.starter_gate]:child.free()
	factory.free()
	stage.free()
	quit(int(fails>0))
