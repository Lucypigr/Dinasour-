extends SceneTree
var failures:=0
const MOTION=preload("res://ParkAnimalMotion.gd")
func check(ok: bool,label: String):
	print("PASS " if ok else "FAIL ",label)
	if not ok: failures+=1
func _initialize():
	call_deferred("run")
func key_difference(a: Animation,b: Animation) -> bool:
	for i in a.get_track_count():
		var path:=a.track_get_path(i)
		var j:=b.find_track(path,a.track_get_type(i))
		if j>=0 and a.track_get_key_count(i)>0 and b.track_get_key_count(j)>0:
			if a.track_get_key_value(i,0)!=b.track_get_key_value(j,0): return true
	return false
func run():
	root.size=Vector2i(820,400)
	var file:="user://phase18-animal-life.cfg"
	if OS.get_environment("XDG_DATA_HOME").is_empty() or FileAccess.file_exists(file):
		push_error("Phase 18 requires fresh isolated data")
		quit(1)
		return
	var p: Node=load("res://Park.tscn").instantiate()
	p.save_path=file
	root.add_child(p)
	p.set_process(false)
	p.set_speed(0)
	p.cash=10000
	p.sandbox=true
	for key in preload("res://ParkSpecies.gd").DATA:
		var body: Node3D=p.create_animal_visual(p,1.0,key)
		var player: AnimationPlayer=body.get_meta("animation_player")
		var clips_ok:=true
		for clip in MOTION.CLIPS:
			if not player.has_animation(clip):
				clips_ok=false
				break
			player.play(clip)
			player.advance(.21)
			clips_ok=clips_ok and player.get_animation(clip).length>0
		check(clips_ok,"%s nine playable motion clips"%key)
		check(key_difference(player.get_animation("drink"),player.get_animation("idle")),"%s distinct drinking pose"%key)
		var shadow: MeshInstance3D=body.get_meta("contact_shadow")
		check(shadow.material_override is ShaderMaterial and shadow.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"%s soft shared shadow"%key)
		body.free()
	var trex: Node3D=p.create_animal_visual(p,1,"trex")
	var model: AnimationPlayer=trex.get_meta("animation_player")
	var sources: Dictionary=trex.get_meta("motion_sources")
	check(sources.run=="native" and sources.eat=="derived" and sources.drink=="derived","T rex native run and newly derived feeding motions")
	check(key_difference(model.get_animation("eat"),model.get_animation("idle")),"T rex feeding is not the old idle alias")
	var second: Node3D=p.create_animal_visual(p,1,"trex")
	var player2: AnimationPlayer=second.get_meta("animation_player")
	check(model.get_animation("drink")==player2.get_animation("drink"),"derived clips cached and shared between same species")
	trex.free()
	second.free()
	p.animals[0].position=Vector3(-1,0,0)
	p.animals[1].position=Vector3(0,0,0)
	p.plan_goal(0,"social",Vector3(-1,0,0),1)
	p.brains[0].remaining=7
	p.brains[0].reconsider=1
	check(p.behavior_tick(0,.1)=="social" and p.players[0].current_animation=="social","social behavior plays distinctive clip")
	p.brains[0].reset()
	p.brains[0].intent="idle"
	p.brains[0].activity="forage"
	p.brains[0].reconsider=1.0
	p.brains[0].remaining=1.0
	p.hunger[0]=90.0
	var hunger: float=p.hunger[0]
	p.behavior_tick(0,.1)
	check(p.players[0].current_animation=="forage" and p.actions[0]=="嗅聞地面" and p.hunger[0]==hunger,"leisure sniffing never grants free food")
	p.brains[0].reset()
	p.brains[0].intent="water"
	p.brains[0].reconsider=1.0
	check(p.behavior_tick(0,.1)=="water" and p.players[0].current_animation=="drink","actual drinking invokes drinking animation")
	p.brains[0].intent="rest"
	p.brains[0].reconsider=1.0
	check(p.behavior_tick(0,.1)=="rest" and p.players[0].current_animation=="rest","actual rest invokes rest animation")
	p.set_speed(3)
	check(is_equal_approx(p.players[0].speed_scale,3.0*MOTION.playback_rate("rest")),"three-times clock respects motion speed")
	p.set_speed(0)
	check(p.players[0].speed_scale==0,"pause freezes motion")
	p.market.open()
	p.market.select_species("raptor")
	check(p.market.quick_build() and p.market.buy(),"raptor in real enclosure")
	p.market.close()
	var i: int=p.animals.size()-1
	var d: RefCounted=p.construction
	var cell: Vector2i=d.cell(p.animals[i].position)
	var region: int=p.habitats.region_at(cell)
	p.hunger[i]=95
	p.welfare.individuals[i].energy=95
	p.welfare.individuals[i].water=95
	p.welfare.individuals[i].stress=0
	var found: Dictionary={}
	for _k in 70:
		p.brains[i].reset()
		p.decide_animal(i)
		found[p.brains[i].activity]=true
	check(found.has("patrol") and found.has("run") and found.has("alert"),"carnivore naturally chooses patrol, run and alert")
	var dest: Vector2i=cell
	for c: Vector2i in p.habitats.regions[region].cells:
		if c.distance_squared_to(cell)>dest.distance_squared_to(cell): dest=c
	p.animals[i].position=d.cell_world(cell)
	p.plan_goal(i,"explore",dest)
	p.brains[i].activity="run"
	p.brains[i].reconsider=10
	p.welfare.individuals[i].energy=95
	p.brains[i].waypoints=[p.cell_slot(i,dest)] if cell==dest else p.brains[i].waypoints
	for _k in 60:
		p.behavior_tick(i,1.0/30)
		if p.players[i].current_animation=="run": break
	check(p.players[i].current_animation=="run" and p.actions[i]=="短距離奔跑","free exploration uses native run in actual enclosure")
	check(p.habitats.region_at(d.cell(p.animals[i].position))==region,"running stays in enclosure")
	p.welfare.individuals[i].energy=40
	p.behavior_tick(i,.1)
	check(p.brains[i].activity!="run","tired animal stops running")
	p.brains[i].reset()
	p.hunger[i]=2
	p.decide_animal(i)
	check(p.brains[i].intent=="food","urgent needs precede natural behavior")
	p.select_animal(i)
	p.set_view(true)
	var large_distance: float=p.camera_control.eye_distance
	p.select_animal(0)
	check(p.camera_control.eye_distance<large_distance and p.camera_control.subject==0,"switching to smaller animal reframes camera")
	p.set_view(false)
	p.select_animal(i)
	p.camera_control.center=p.animals[i].position
	p.camera_control.apply_overview()
	var point: Vector2=p.camera.unproject_position(p.animal_focus_point(i))
	p.selected=-1
	p.tap(point)
	check(p.selected==i,"accurate size-aware picking of dinosaur")
	var g: Node=p.guide
	p.set_speed(2)
	g.open_gallery()
	await process_frame
	await process_frame
	check(g.gallery.get_global_rect().end.x<=820 and g.gallery.get_global_rect().end.y<=400,"expanded gallery fits mobile landscape")
	for key in g.DINOS:
		g.select_dino(key)
		for clip in ["run","drink","rest","alert"]:
			g.play_clip(clip)
			var player: AnimationPlayer=g.gallery_model.get_meta("animation_player")
			check(player.current_animation==clip and is_equal_approx(player.speed_scale,MOTION.playback_rate(clip)),"%s gallery %s"%[key,clip])
	var angle: float=g.angle
	var tilt: float=g.elevation
	var touch:=InputEventScreenTouch.new()
	touch.index=0
	touch.position=Vector2(100,100)
	touch.pressed=true
	g.gallery_input(touch)
	var drag:=InputEventScreenDrag.new()
	drag.index=0
	drag.position=Vector2(140,120)
	drag.relative=Vector2(40,20)
	g.gallery_input(drag)
	check(g.angle!=angle and g.elevation!=tilt,"gallery touch drag rotates model camera")
	touch=InputEventScreenTouch.new()
	touch.index=1
	touch.position=Vector2(240,120)
	touch.pressed=true
	g.gallery_input(touch)
	var magnification: float=g.magnification
	drag=InputEventScreenDrag.new()
	drag.index=1
	drag.position=Vector2(290,120)
	drag.relative=Vector2(50,0)
	g.gallery_input(drag)
	check(g.magnification>magnification,"gallery pinch out enlarges model")
	g.gallery_gesture.reset()
	var holder: Control=g.gallery_view.get_parent()
	var middle: Vector2=holder.get_global_rect().get_center()
	angle=g.angle
	var down:=InputEventMouseButton.new()
	down.position=middle
	down.button_index=MOUSE_BUTTON_LEFT
	down.pressed=true
	Input.parse_input_event(down)
	await process_frame
	var motion:=InputEventMouseMotion.new()
	motion.position=middle+Vector2(25,0)
	motion.relative=Vector2(25,0)
	motion.button_mask=MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(motion)
	await process_frame
	check(g.angle!=angle,"gallery receives real GUI-dispatched mouse drag")
	down=InputEventMouseButton.new()
	down.position=middle+Vector2(25,0)
	down.button_index=MOUSE_BUTTON_LEFT
	down.pressed=false
	Input.parse_input_event(down)
	await process_frame
	g.close_gallery()
	check(p.clock.speed==2 and g.gallery_gesture.touches.is_empty(),"gallery resumes park and clears gestures")
	p.persist()
	p.queue_free()
	await process_frame
	p=load("res://Park.tscn").instantiate()
	p.save_path=file
	root.add_child(p)
	p.set_process(false)
	check(p.population.records[-1].species=="raptor" and p.players[-1].has_animation("run"),"same save reloads with expanded animation vocabulary")
	p.queue_free()
	await process_frame
	print("Phase 18: %d failures"%failures)
	quit(failures)
