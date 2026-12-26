extends SceneTree
## Model-space audit of the visible skinned extents. Offsets are relative to
## each animal's origin. Flight and water data are not floor-contact claims.
const Species=preload("res://ParkSpecies.gd")
const N=12
const RestFit=preload("res://ParkRestFit.gd")

func _initialize():
	call_deferred("run")

func run():
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless" or args.is_empty():
		quit(2)
		return
	var report:=FileAccess.open(args[0],FileAccess.WRITE)
	if not report:
		quit(2)
		return
	report.store_csv_line(["species","name","clip","domain","minimum_y_m","maximum_low_y_m","maximum_y_m","vertex_count","samples","low_points_m"])
	var factory:=preload("res://Habitat.gd").new()
	var stage:=Node3D.new()
	root.add_child(stage)
	root.size=Vector2i(64,64)
	var camera:=Camera3D.new()
	stage.add_child(camera)
	camera.position=Vector3(0,1,9)
	camera.look_at(Vector3.UP)
	var verify:=args.size()>1 and args[1]=="--check-rest"
	var samples:=24 if verify else N
	var failed:=false
	var keys:=Species.DATA.keys()
	if verify:keys.assign(RestFit.Y.keys()+["lion","giraffe","zebra"])
	elif args.size()>1:keys.assign(args.slice(1))
	for key in keys:
		var body:Node3D=factory.create_animal_visual(stage,1,key)
		var player:AnimationPlayer=body.get_meta("animation_player")
		var model:Node3D=body.get_meta("motion_model")
		var pieces:=model.find_children("*","MeshInstance3D",true,false)
		var aquatic:=Species.MARINE.has(key)
		var domain:="marine" if aquatic else "aviary" if Species.FLIGHT.has(key) else "other"
		var clips:=["idle","swim","water_forage","drift"] if aquatic else ["idle","walk","eat","rest"]
		player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		if verify:clips=["rest"]
		for clip in clips:
			var low:Array[float]=[]
			var top:float=-INF
			var vertices:=0
			player.play(clip,0)
			player.advance(0)
			for i in samples:
				player.seek(player.current_animation_length*i/samples,true)
				await RenderingServer.frame_post_draw
				var floor_y:=INF
				vertices=0
				for part:MeshInstance3D in pieces:
					if not part.is_visible_in_tree() or not part.mesh:continue
					var mesh:Mesh=part.bake_mesh_from_current_skeleton_pose() if part.skin else part.mesh
					if not mesh:
						quit(3)
						return
					var transform:=body.global_transform.affine_inverse()*part.global_transform
					for s in mesh.get_surface_count():
						var points:PackedVector3Array=transform*mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
						vertices+=points.size()
						for point:Vector3 in points:
							floor_y=minf(floor_y,point.y)
							top=maxf(top,point.y)
				if not is_finite(floor_y) or not is_finite(top):
					quit(4)
					return
				low.append(snappedf(floor_y,.0001))
			if verify:
				var grounded:=absf(low.min())<=.002 and absf(low.max())<=.002
				print("PASS " if grounded else "FAIL ",key," rest ",low.min()," .. ",low.max())
				failed=failed or not grounded
			report.store_csv_line([key,Species.DATA[key].name,clip,domain,str(low.min()),str(low.max()),str(snappedf(top,.0001)),str(vertices),str(samples),str(low)])
		report.flush()
		body.queue_free()
		await process_frame
	for child in [factory.camera,factory.sun,factory.bowl,factory.starter_gate]:
		child.free()
	factory.free()
	report.close()
	quit(1 if failed else 0)
