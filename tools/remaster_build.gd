extends SceneTree
var p:Node
var out:String
func _initialize():
	call_deferred("run")
func snap(tag:String,frames:=5):
	for i in frames:
		await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(out.path_join(tag+".png"))!=OK:
		quit(2)
	print(tag," ",p.ux.bottom.get_global_rect()," ",p.ux.scroll.get_global_rect())
func run():
	if OS.get_environment("XDG_DATA_HOME").is_empty() or DisplayServer.get_name()=="headless":quit(2);return
	out=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	root.size=Vector2i(390,844)
	p=load("res://Park.tscn").instantiate()
	p.save_path="user://build-sample-"+str(Time.get_ticks_usec())+".cfg"
	root.add_child(p)
	p.guide.dismiss()
	p.set_speed(0)
	p.ux.open_category("build")
	await snap("path")
	var tabs:Dictionary=p.ux.tab_buttons
	tabs.fence.pressed.emit()
	await snap("fence",14)
	root.size=Vector2i(844,390)
	await snap("wide")
	tabs.more.pressed.emit()
	await snap("more")
	tabs.fence.pressed.emit()
	for button in p.buttons.get_children():
		if button.get_meta("building_material","")=="mesh":
			button.pressed.emit()
			break
	var c:=Vector2i(7,5)
	p.camera_control.center=p.construction.vertex_world(c+Vector2i(2,0))
	p.camera_control.overview_size=12
	p.camera_control.apply_overview()
	p.construction_tap(p.construction.vertex_world(c))
	p.construction_tap(p.construction.vertex_world(c+Vector2i(4,0)))
	await snap("placing")
	if p.confirm_build.disabled:quit(3);return
	p.confirm_build.pressed.emit()
	await snap("built")
	p.queue_free()
	await process_frame
	quit()
