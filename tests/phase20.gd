extends SceneTree
var failures:=0
func check(ok: bool, label: String):
	print("PASS " if ok else "FAIL ",label)
	if not ok: failures+=1
func _initialize():
	call_deferred("run")
func run():
	root.size=Vector2i(820,400)
	var p: Node=load("res://Park.tscn").instantiate()
	p.save_path="user://phase20-management.cfg"
	if OS.get_environment("XDG_DATA_HOME").is_empty() or FileAccess.file_exists(p.save_path):
		quit(1)
		return
	root.add_child(p)
	p.set_process(false)
	p.set_speed(2)
	var m: Node=p.management
	m.open()
	await process_frame
	check(m.panel.visible and p.clock.speed==0,"management pauses")
	check(m.panel.get_rect().end.x<=820 and m.panel.get_rect().end.y<=400,"management fits landscape")
	check(m.animal_matches(0),"all animals")
	m.filter=1
	check(not m.animal_matches(0),"dinosaur filter excludes capybara")
	m.filter=2
	check(m.animal_matches(0),"modern filter")
	p.hunger[0]=10.0
	m.filter=3
	check(m.animal_matches(0),"low welfare filter")
	check(m.alerts().any(func(t):return t.contains("缺飼料")),"food shortage warning")
	m.choose_tab(1)
	check(m.listing.get_child_count()>0,"habitat list")
	m.choose_tab(2)
	check(m.listing.get_child_count()>0,"visitor list")
	m.choose_tab(3)
	check(m.listing.get_child_count()>0,"alerts list")
	m.close()
	check(p.clock.speed==2 and p.guide.modal.is_empty(),"restore speed")
	p.guests.occupancy={Vector2i(1,1):4}
	m.heat_on=true
	m.refresh_heat()
	check(m.heat.get_child_count()==1,"heat overlay")
	var item: Node=m.heat.get_child(0)
	m.refresh_heat()
	check(m.heat.get_child(0)==item,"unchanged heat reuses mesh")
	m.heat_on=false
	m.refresh_heat()
	check(m.heat.get_child_count()==0,"heat off clears overlay")
	m.open()
	m.locate(0)
	check(p.watching and p.selected==0 and not m.panel.visible,"locate animal")
	await process_frame
	p.free()
	await process_frame
	quit(1 if failures else 0)
