extends "res://tests/phase32.gd"
## Fixed camera on a purchased animal and functional elevated feeder.
func run():
	if DisplayServer.get_name()=="headless" or OS.get_environment("XDG_DATA_HOME").is_empty():
		quit(2)
		return
	var out:=OS.get_environment("POND_VISUAL_DIR")
	if out.is_empty():
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(out)
	root.size=Vector2i(640,360)
	for k in ["red_panda","sun_bear"]:
		await fresh("user://forest-visual.cfg")
		unlock(k)
		var i:=buy(k)
		var uid:int=p.population.records[i].id
		var id:int=p.habitats.region_at(p.construction.cell(p.animals[i].position))
		var rack:Variant=null
		for c in p.habitats.regions[id].cells:
			if p.habitat_art.free_cell(c) and p.habitat_art.place("hanging_feeder",c):
				rack=c
				break
		if rack==null:
			push_error("No site")
			quit(1)
			return
		var kind:String=p.diet(i)
		p.add_habitat_food(rack,kind)
		var stock:int=p.food_supply(kind)[rack]
		p.hunger[i]=20
		p.welfare.individuals[i].water=100
		p.arboreal.release(uid)
		check(p.arboreal.start(i,rack,true),k+" feeder route")
		p.guide.dismiss()
		p.ui.visible=false
		p.set_speed(1)
		p.set_view(false)
		var camera:Camera3D=root.get_camera_3d()
		var center:Vector3=p.construction.cell_world(rack)+Vector3.UP*.98
		camera.projection=Camera3D.PROJECTION_ORTHOGONAL
		camera.size=4.8
		camera.position=center+Vector3(2,1.45,4)
		camera.look_at(center)
		p.players[i].callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		await process_frame
		var frame:=0
		var seen:Dictionary={}
		for j in 500:
			if not p.arboreal.states.has(uid):break
			var phase:String=p.arboreal.states[uid].phase
			seen[phase]=true
			p.step_animal(i,.1)
			p.players[i].advance(.1)
			if phase=="walk" or j%2:continue
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_png(out.path_join("%s-%04d.png"%[k,frame]))!=OK:failures+=1
			frame+=1
		print(k," ",frame," ",seen)
		check(seen.has("up") and seen.has("perch") and seen.has("down") and not p.arboreal.states.has(uid),k+" climb and return")
		check(p.hunger[i]>45 and p.food_supply(kind)[rack]==stock-1,k+" elevated food consumed once")
	quit(int(failures>0))
