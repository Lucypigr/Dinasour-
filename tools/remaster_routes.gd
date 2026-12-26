extends SceneTree
## Report actual observation opportunities in a .pond file without altering it.
const Slots = preload("res://ParkSaveSlots.gd")
func _initialize():
	call_deferred("run")

func run():
	if OS.get_cmdline_user_args().is_empty() or OS.get_environment("XDG_DATA_HOME").is_empty():
		quit(2)
		return
	var id := Slots.import_slot(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	if id.is_empty():
		quit(3)
		return
	var p = load("res://Park.tscn").instantiate()
	p.save_path = Slots.path(id)
	root.add_child(p)
	p.set_speed(0)
	var transport = p.transport
	print("day=",p.economy.day," animals=",p.animals.size()," views=",p.guests.views.size())
	for route in transport.routes.values():
		var nearest := INF
		var best := -1.0
		var reach := 10.0 if route.kind=="cable" else 6.5
		for i in route.nodes.size():
			var pos:Vector3 = transport.world(route,i)
			for animal in p.animals:
				nearest = minf(nearest,pos.distance_to(animal.position))
			for view in p.guests.views:
				if transport.distance(transport.m().cell(pos),transport.m().physical_cell(view.cell))<=6:
					best = maxf(best,p.guests.view_sample(view,pos,reach).quality)
		print(route.kind," min_m=",nearest," reach_m=",reach," best=",best," riders=",route.delivered," views=",route.views)
	quit()
