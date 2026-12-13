extends SceneTree
var failures:=0
func check(ok: bool,label: String):
	print("PASS " if ok else "FAIL ",label)
	if not ok: failures+=1
func _initialize():
	call_deferred("run")
func run():
	var file:="user://phase10-test.cfg"
	DirAccess.remove_absolute(file)
	var park: Node=load("res://Park.tscn").instantiate()
	park.save_path=file
	root.add_child(park)
	park.set_process(false)
	park.set_speed(0)
	var m: Node=park.market
	m.open()
	check(m.SPECIES.size()>=17,"17 distinct species")
	for key in m.SPECIES:
		var b: Node3D=park.spawn_body(Vector3.ZERO,1.0,key)
		var player: AnimationPlayer=park.players[-1]
		check(player.has_animation("walk") and player.has_animation("idle") and player.has_animation("eat") and b.find_children("*","MeshInstance3D",true,false).size()>0,"model and clips "+key)
		player.play("walk")
		player.advance(0.1)
		park.animals.pop_back()
		park.players.pop_back()
		b.queue_free()
	park.cash=1000
	m.select_species("deer")
	var before: int=park.cash
	check(m.buy() and park.cash==before-55 and park.population.records[-1].species=="deer","buy deer in starter")
	m.select_species("trex")
	check(not m.buy() and park.cash==before-55,"reject predator in starter without charging")
	var plan: Dictionary=m.blueprint()
	check(not plan.is_empty(),"quick-build available")
	var cost: int=plan.cost
	before=park.cash
	check(m.quick_build() and park.cash==before-cost,"atomic enclosure bundle")
	var id: int=m.destination()
	check(park.habitats.usable(id) and park.welfare.facilities.size()==2 and park.habitat_meat[m.target]==3,"enclosure gate water rest meat")
	check(park.guests.reachable.has(Vector2i(6,1)),"visitor road connected")
	before=park.cash
	check(m.buy() and park.cash==before-220 and park.relocated[-1],"buy tyrannosaur")
	var i: int=park.animals.size()-1
	check(park.diet(i)=="meat" and park.food_source(i)==m.target,"predator seeks meat")
	park.habitat_food[m.target]=3
	park.habitat_meat[m.target]=0
	check(park.food_source(i)==null,"predator ignores plant feed")
	park.add_habitat_food(m.target,"meat")
	park.plan_goal(i,"food",m.target)
	park.use_food(i)
	check(park.habitat_meat[m.target]==2 and park.habitat_food[m.target]==3,"meat consumption isolated")
	check(not m.rejection("deer",id).is_empty() and not m.rejection("lion",id).is_empty(),"incompatible mixed housing rejected")
	park.habitat_meat[m.target]=0
	park.staff.prep_built=true
	var jobs: Array=park.staff.job_candidates({"zone":null})
	var job: Dictionary={}
	for j in jobs:
		if j.get("diet")=="meat": job=j
	check(not job.is_empty(),"keeper identifies meat supply")
	before=park.cash
	if not job.is_empty(): park.staff.complete_job({"job":job})
	check(park.cash==before-18 and park.habitat_meat[m.target]==3,"keeper buys meat at correct expense")
	var uid: int=park.population.records[i].id
	park.persist()
	park.queue_free()
	await process_frame
	park=load("res://Park.tscn").instantiate()
	park.save_path=file
	root.add_child(park)
	park.set_process(false)
	i=park.population.index_of(uid)
	check(i>=0 and park.population.records[i].species=="trex" and park.players[i].has_animation("walk") and park.habitat_meat.size()==1,"save restores species models and diet stock")
	m=park.market
	m.open()
	m.sell_mode()
	m.sale_id=uid
	var value: int=m.sale_value(i)
	before=park.cash
	check(value>0 and m.sell() and park.cash==before+value and park.economy.animal_sales==value,"animal sale updates cash and ledger")
	m.show_species()
	root.size=Vector2i(820,400)
	await process_frame
	await process_frame
	check(m.panel.get_global_rect().end.x<=820 and m.panel.get_global_rect().end.y<=300 and m.panel.get_global_rect().position.y>=0,"mobile market grid fits")
	m.close()
	print("Phase 10 failures: ",failures)
	park.queue_free()
	await process_frame
	quit(failures)
