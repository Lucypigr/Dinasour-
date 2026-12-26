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
	var key:="ocellaris_clownfish"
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
	root.size=Vector2i(390,844)
	p.frame_subject()
	p.refresh()
	await view("portrait")
	check(p.welfare_panel.get_global_rect().end.y<root.size.y*.42,"portrait inspector clears swimmer")
	p.queue_free()
	await process_frame
	quit(int(fails>0))
