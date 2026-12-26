extends "res://tests/phase32.gd"
## Inspect delivery, automatic tracking and clearance in purchased habitats.
func run():
	var out:=OS.get_environment("POND_VISUAL_DIR")
	if DisplayServer.get_name()=="headless" or OS.get_environment("XDG_DATA_HOME").is_empty() or out.is_empty():
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(out)
	root.size=Vector2i(844,390)
	for k in ["hyena"] if "--hyena" in OS.get_cmdline_user_args() else ["wolf","fox","dingo"] if "--canids" in OS.get_cmdline_user_args() else ["tiger","jaguar","leopard","snow_leopard","cheetah","eurasian_lynx"]:
		await fresh("user://felids-visual.cfg")
		p.sandbox=true
		p.guide.dismiss()
		var i:=buy(k)
		if p.population.records[i].species!=k:
			quit(1)
			return
		var cell:Vector2i=p.construction.cell(p.animals[i].position)
		print("DELIVERY ",k," ",cell," neighbors ",p.habitats.neighbors(cell).size())
		check(p.habitats.neighbors(cell).size()==4,k+" purchased away from fence")
		p.selected=i
		p.set_view(true)
		p.camera_control.track(p.animals[i])
		p.ui.visible=false
		await process_frame
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png(out.path_join(k+".png"))!=OK:failures+=1
	quit(int(failures>0))
