extends "res://tools/remaster_water.gd"

func run():
	if DisplayServer.get_name()=="headless" or OS.get_environment("XDG_DATA_HOME").is_empty():quit(2);return
	out=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	root.size=Vector2i(844,390)
	seed(470)
	await scene()
	p.ui.show()
	var c:=build_enclosure()
	var key:String=OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size()>1 else "ocellaris_clownfish"
	if not p.research.unlocked(key):unlock(key)
	setup_tank(key,c)
	p.construction_view.rebuild()
	p.market.open()
	p.market.select_species(key)
	await view("market")
	p.market.target=c
	check(p.market.buy(),"purchase")
	p.market.close()
	p.guide.open_encyclopedia(key)
	await view("guide")
	p.guide.close_gallery()
	var i:int=p.animals.size()-1
	p.selected=i
	for n in 18:p.step_animal(i,.1)
	p.set_view(true)
	p.refresh()
	await view("close")
	if "film" in OS.get_cmdline_user_args():
		p.set_speed(1)
		p.set_process(true)
		var start:float=p.elapsed
		var initial:Vector3=p.animals[i].position
		for frame in 96:
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_png(out.path_join("%03d.png"%frame))!=OK:
				quit(4)
				return
			if frame%12==0:print("tick ",frame," ",p.elapsed," ",p.players[i].current_animation," ",p.players[i].current_animation_position," ",p.animals[i].position)
		check(p.elapsed-start>3.8 and initial.distance_to(p.animals[i].position)>.25,"live simulation and tracking")
		p.set_process(false)
		p.set_speed(0)
	root.size=Vector2i(390,844)
	p.frame_subject()
	p.refresh()
	await view("portrait")
	check(p.welfare_panel.get_global_rect().end.y<root.size.y*.42,"portrait inspector clears swimmer")
	p.queue_free()
	await process_frame
	quit(int(fails>0))
