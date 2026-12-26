extends SceneTree
## Buy each animal into the same starter park. Isolate test currency and saves.
func _initialize():
	call_deferred("run")

func run():
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or OS.get_environment("XDG_DATA_HOME").is_empty():
		quit(2)
		return
	var out:=args[0]
	DirAccess.make_dir_recursive_absolute(out)
	root.size=Vector2i(844,390)
	for key in ["lion","giraffe","zebra"]:
		seed(3377)
		var path:String="user://field-"+key+"-"+str(Time.get_ticks_usec())+".cfg"
		var p:Node=load("res://Park.tscn").instantiate()
		p.save_path=path
		root.add_child(p)
		p.guide.dismiss()
		p.set_speed(0)
		p.cash=2000
		var m:Node=p.market
		m.open()
		m.select_species(key)
		if key=="lion":m.switch_sex()
		if not m.quick_build():
			push_error("build "+key+" "+m.status)
			quit(3)
			return
		var before:int=p.cash
		if not m.buy() or before-p.cash!=m.SPECIES[key].price:
			push_error("purchase "+key+" "+m.status)
			quit(4)
			return
		m.close()
		var i:int=p.animals.size()-1
		var uid:int=p.population.records[i].id
		var cash:int=p.cash
		p.select_animal(i)
		p.set_view(true)
		p.refresh()
		print(key," close ",p.camera.global_position," cash ",cash," home ",p.crisis.home_id(i))
		if DisplayServer.get_name()!="headless":
			for j in 5:await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_png(out.path_join(key+".png"))!=OK:
				quit(5)
				return
		p.persist()
		p.queue_free()
		await process_frame
		p=load("res://Park.tscn").instantiate()
		p.save_path=path
		root.add_child(p)
		p.set_speed(0)
		i=p.population.index_of(uid)
		if i<0 or p.population.records[i].species!=key or p.cash!=cash or not p.habitats.usable(p.crisis.home_id(i)):
			push_error("reload "+key)
			quit(6)
			return
		print("PASS ",key," purchase and reload")
		p.queue_free()
		await process_frame
	quit()
