extends SceneTree
var failures:=0
func check(ok: bool,label: String):
	print("PASS " if ok else "FAIL ",label)
	if not ok: failures+=1
func _initialize():
	call_deferred("run")
func run():
	root.size=Vector2i(820,400)
	# The genuine fresh-save branch auto-starts; test uses its own XDG_DATA_HOME.
	var file:="user://pond-v1.cfg"
	# Never erase a real park save when someone runs this test outside CI.
	if OS.get_environment("XDG_DATA_HOME").is_empty() or FileAccess.file_exists(file):
		push_error("Phase 16 requires a fresh isolated XDG_DATA_HOME; existing save left untouched.")
		quit(1)
		return
	var park: Node=load("res://Park.tscn").instantiate()
	root.add_child(park)
	park.set_process(false)
	var g: Node=park.guide
	await process_frame
	await process_frame
	check(g.modal=="help" and g.step==0 and park.clock.speed==0,"new game starts with paused tutorial")
	check(g.help_panel.get_global_rect().end.x<=820 and g.help_panel.get_global_rect().end.y<=400,"tutorial fits landscape")
	check(g.help_button.text.contains("1/17"),"tutorial progress label")
	g.practice()
	check(g.modal.is_empty() and park.clock.speed==1 and g.step==0,"practice resumes prior speed")
	park.rotate_camera()
	park.pan(Vector2(20,0))
	park.zoom(.9)
	park.fit_park()
	check(g.step==1,"all camera actions advance tutorial")
	park.choose(0)
	park.build()
	check(g.step==2 and park.site==0,"actual feeder purchase advances tutorial")
	park.feed()
	check(g.step==2 and park.stock==3,"paid feed requires actual consumption")
	for i in 200: park.simulate(.1)
	park.refresh()
	park.select_animal(0)
	check(g.step==4,"animal inspection advances tutorial")
	park.market.open()
	check(g.step==4,"market opening cannot advance tutorial")
	park.market.close()
	park.research.open()
	check(g.step==4,"research opening cannot advance tutorial")
	park.research.close()
	park.show_book()
	check(g.step==4,"account screen cannot complete tutorial")
	park.show_book()
	var balance: int=park.cash
	var ledger: Array=park.ledger.duplicate()
	var count: int=park.animals.size()
	var elapsed: float=park.elapsed
	var path: String=park.save_path
	park.set_speed(3)
	g.open_gallery()
	await process_frame
	await process_frame
	check(g.modal=="gallery" and g.gallery.visible and park.clock.speed==0,"gallery pauses park")
	check(g.gallery.get_global_rect().end.x<=820 and g.gallery.get_global_rect().end.y<=400,"gallery fits landscape")
	check(g.gallery_view.size.x>=280 and g.gallery_view.size.y>=180,"large 3D model viewport")
	check(g.gallery_cards.size()==g.DINOS.size() and g.species=="trex","eight dinosaurs directly accessible")
	for key in g.DINOS:
		g.select_dino(key)
		var player: AnimationPlayer=g.gallery_model.get_meta("animation_player")
		check(g.gallery_model.get_parent()==g.gallery_root and g.species==key and player.has_animation("idle") and player.has_animation("walk") and player.has_animation("eat"),"actual dinosaur and animations: "+key)
		g.play_clip("walk")
		check(player.current_animation=="walk","walking preview: "+key)
		g.play_clip("eat")
		check(player.current_animation=="eat","feeding preview: "+key)
	var yaw: float=g.angle
	var size: float=g.gallery_camera.size
	g.turn(1)
	g.zoom(1.2)
	check(g.angle>yaw and g.gallery_camera.size<size,"rotation and zoom")
	check(park.cash==balance and park.ledger==ledger and park.animals.size()==count and park.elapsed==elapsed and park.save_path==path,"gallery does not modify simulation or save path")
	g.close_gallery()
	check(g.modal.is_empty() and not g.gallery.visible and park.clock.speed==3 and g.gallery_model==null,"return restores simulation speed and frees preview")
	g.open_help()
	check(g.step==4 and g.modal=="help","returning players resume tutorial")
	g.manual_step(1)
	check(g.step==4 and g.review_step==4,"manual next cannot skip current task")
	g.manual_step(-1)
	check(g.step==4 and g.review_step==3,"manual previous is review only")
	g.dismiss()
	check(g.step==-1 and park.clock.speed==3,"optional tutorial dismiss restores speed")
	park.persist()
	park.queue_free()
	await process_frame
	park=load("res://Park.tscn").instantiate()
	root.add_child(park)
	park.set_process(false)
	check(park.guide.step==-1 and park.guide.modal.is_empty(),"acknowledged tutorial persists")
	check(park.cash==balance and park.animals.size()==count,"park save unchanged by gallery")
	park.queue_free()
	await process_frame
	var old:=ConfigFile.new()
	old.set_value("park","cash",170)
	old.save(file)
	park=load("res://Park.tscn").instantiate()
	root.add_child(park)
	park.set_process(false)
	check(park.guide.step==-1 and park.guide.modal.is_empty() and park.cash==170,"legacy save loads without forced onboarding")
	park.queue_free()
	await process_frame
	DirAccess.remove_absolute(file)
	print("Phase 16: %d failures"%failures)
	quit(0 if failures==0 else 1)
