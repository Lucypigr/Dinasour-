extends SceneTree
func _initialize():call_deferred("run")
func run():
	if OS.get_environment("XDG_DATA_HOME").is_empty():quit(2);return
	var out:=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	root.size=Vector2i(844,390)
	seed(67)
	var p:Node=load("res://Park.tscn").instantiate()
	p.save_path="user://quality.cfg"
	root.add_child(p)
	p.set_process(false);p.performance_mode.set_process(false)
	p.guide.tutorial.start(true);p.guide.dismiss()
	p.cash=1200;p.choose(0);p.build();p.feed()
	p.crisis.build_clinic();p.crisis.infect(0);p.crisis.open()
	p.set_speed(1)
	p.crisis.treat(0)
	for j in 301:
		p.simulate(.1)
		if j%10==0:
			p.refresh()
			for frame in 2:await process_frame
			if DisplayServer.get_name()!="headless":await RenderingServer.frame_post_draw
			var n:Node3D=p.crisis.medics.get(p.crisis.id_at(0))
			print(j," ",p.animals[0].position," ",p.actions[0]," ",n.position if n else "-")
			if DisplayServer.get_name()!="headless":root.get_texture().get_image().save_png(out.path_join("%02d.png"%(j/10)))
	quit()
