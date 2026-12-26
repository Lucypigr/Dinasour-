extends SceneTree
var failures := 0
func check(ok: bool,label: String):
	print("PASS " if ok else "FAIL ",label)
	if not ok:
		failures += 1

func _initialize():
	call_deferred("run")

func run():
	var brain := preload("res://ParkAnimalBrain.gd").new(0)
	var sociable := preload("res://ParkAnimalBrain.gd").new(1)
	check(brain.personality != sociable.personality and brain.speed != sociable.speed and brain.social_chance < sociable.social_chance,"distinct individual personalities")
	var available := {"food":true,"water":true,"rest":true}
	check(brain.choose_need({"food":20.0,"water":10.0,"rest":70.0},available)=="water","most urgent need first")
	check(brain.choose_need({"food":10.0,"water":40.0,"rest":70.0},available)=="food","severe hunger precedes moderate thirst")
	check(brain.choose_need({"food":80.0,"water":1.0,"rest":20.0},{"food":true,"water":false,"rest":true})=="rest","unavailable need does not block other care")
	check(brain.choose_need({"food":90.0,"water":90.0,"rest":90.0},available)=="","satisfied animal can choose leisure")
	var curiosity_count := 0
	var social_count := 0
	for i in 1000:
		if brain.leisure(true)=="social": curiosity_count+=1
		if sociable.leisure(true)=="social": social_count+=1
	check(social_count>curiosity_count+200,"personality changes social propensity")
	check(brain.leisure(false)!="social","isolated animal cannot select a companion")
	var social_welfare := preload("res://ParkWelfare.gd").new(2)
	social_welfare.individuals[0].stress=20.0
	social_welfare.individuals[1].stress=20.0
	for i in 100:
		social_welfare.advance(0,0.1,60,70,100,false,false,true)
		social_welfare.advance(1,0.1,60,70,100,false,false,false)
	check(social_welfare.individuals[0].stress<social_welfare.individuals[1].stress,"social interaction has independent comfort benefit")
	var file := "user://phase05-test.cfg"
	DirAccess.remove_absolute(file)
	var park: Node = load("res://Park.tscn").instantiate()
	park.save_path=file
	root.add_child(park)
	park.set_process(false)
	park.set_speed(0)
	park.cash=1000
	check(park.available_needs(0,brain.THRESHOLDS).is_empty(),"no new care search at exact thresholds")
	var thirsty:Dictionary=park.available_needs(0,{"food":58.0,"water":54.9,"rest":50.0})
	check(thirsty.keys()==["water"] and thirsty.water==park.find_facility(0,"water"),"only requested water source below threshold")
	park.hunger=[90.0,90.0]
	park.animals[0].position=Vector3(-1,0,0)
	park.animals[1].position=Vector3(1,0,0)
	var minimum := INF
	for i in 180:
		park.move_animal(0,Vector3(1,0,0),1.0/30)
		park.move_animal(1,Vector3(-1,0,0),1.0/30)
		minimum=minf(minimum,park.animals[0].position.distance_to(park.animals[1].position))
	check(minimum>=0.60,"head-on movement maintains spacing")
	check(park.animals[0].position.x>0.6 and park.animals[1].position.x< -0.6,"animals pass without deadlock")
	park.animals[0].position=Vector3(-1,0,0)
	park.animals[1].position=Vector3(0,0,0)
	park.plan_goal(0,"social",Vector3(-1,0,0),1)
	park.brains[0].remaining=6.0
	park.welfare.individuals[0].stress=35.0
	park.step_animal(0,0.1)
	check(park.actions[0]=="同伴互動" and park.brains[0].state=="active","nearby companion triggers visible social state")
	check(park.welfare.individuals[0].stress<35.0,"social behavior reduces stress")
	park.choose(0)
	park.build()
	park.feed()
	park.hunger[0]=2.0
	park.brains[0].reconsider=0.0
	park.step_animal(0,1.0/30)
	check(park.brains[0].intent=="food","urgent food interrupts socializing")
	# Both hungry animals can share one feeder without duplicate transactions.
	park.hunger=[10.0,10.0]
	park.brains[0].reset()
	park.brains[1].reset()
	var original_stock: int=park.stock
	for i in 600:
		park.step_animal(0,1.0/30)
		park.step_animal(1,1.0/30)
	check(park.stock>=0 and park.stock<original_stock and park.hunger[0]>10 and park.hunger[1]>10,"both individuals reach and consume finite food")
	# Real two-cell-wide habitat with an internal divider blocking direct east crossing.
	park.enter_construction()
	var a:=Vector2i(6,2)
	var b:=Vector2i(9,4)
	var corners: Array[Vector2i]=[a,Vector2i(9,2),b,Vector2i(6,4),a]
	for i in 4:
		park.build_plan=park.construction.fence_preview(corners[i],corners[i+1])
		park.apply_construction()
	park.build_plan=park.construction.fence_preview(Vector2i(7,2),Vector2i(7,3))
	park.apply_construction()
	park.build_plan=park.construction.path_preview(Vector2i(6,1),Vector2i(6,1))
	park.apply_construction()
	park.build_plan=park.construction.gate_preview(park.construction.edge_center(Vector3i(6,2,0)))
	park.apply_construction()
	park.exit_construction()
	var dest:=Vector2i(7,2)
	var route: Array=park.habitats.route(a,dest)
	check(route.size()==4,"path routes around internal fence")
	var count: int=park.habitats.route_searches
	route.clear()
	check(park.habitats.route(a,dest).size()==4 and park.habitats.route_searches==count,"cached path is copied, not mutated")
	park.habitats.rebuild()
	check(park.habitats.route(a,dest).size()==4 and park.habitats.route_searches==count+1,"topology rebuild invalidates route cache")
	park.enter_habitat()
	park.choose_habitat_animal(0)
	park.select_habitat(park.construction.cell_world(a))
	park.transfer_animal()
	park.exit_habitat()
	check(not park.same_habitat(0,1) and not park.near_companion(0,1),"separate habitat prevents social contact")
	check(not park.safe_step(0,park.construction.cell_world(a),park.construction.cell_world(dest)),"movement rejects fenced edge")
	check(not park.safe_step(0,park.construction.cell_world(a),park.construction.cell_world(Vector2i(7,3))),"movement rejects diagonal corner")
	park.hunger[0]=95
	park.welfare.individuals[0].water=95
	park.welfare.individuals[0].energy=95
	park.plan_goal(0,"explore",dest)
	var stayed:=true
	var previous: Vector2i=park.construction.cell(park.animals[0].position)
	var arrived:=false
	for i in 480:
		park.step_animal(0,1.0/30)
		var current: Vector2i=park.construction.cell(park.animals[0].position)
		if current!=previous and not park.habitats.neighbors(previous).has(current):
			stayed=false
		previous=current
		if current==dest:
			arrived=true
			break
	check(stayed and arrived,"real animal routes around internal fence without clipping cell boundaries")
	park.enter_habitat()
	park.select_habitat(park.construction.cell_world(a))
	park.toggle_facilities()
	park.select_habitat(park.construction.cell_world(dest))
	park.place_facility("water")
	park.toggle_facilities()
	park.exit_habitat()
	park.welfare.individuals[0].water=5.0
	park.hunger[0]=80.0
	park.brains[0].reconsider=0
	park.step_animal(0,1.0/30)
	check(park.brains[0].intent=="water","new need interrupts exploration")
	# Second animal enters the same habitat and shares the water trough.
	park.enter_habitat()
	park.choose_habitat_animal(1)
	park.select_habitat(park.construction.cell_world(a))
	park.transfer_animal()
	park.exit_habitat()
	park.hunger=[95.0,95.0]
	park.welfare.individuals[0].water=5.0
	park.welfare.individuals[1].water=5.0
	park.welfare.individuals[0].energy=95.0
	park.welfare.individuals[1].energy=95.0
	park.brains[0].reset()
	park.brains[1].reset()
	var shared_stayed:=true
	var shared_spacing:=INF
	for i in 900:
		for j in 2:
			park.step_animal(j,1.0/30)
			if park.habitats.region_at(park.construction.cell(park.animals[j].position))!=park.habitats.region_at(a):
				shared_stayed=false
		shared_spacing=minf(shared_spacing,park.animals[0].position.distance_to(park.animals[1].position))
	check(park.welfare.individuals[0].water>75 and park.welfare.individuals[1].water>75 and shared_stayed,"two animals independently drink from same facility")
	check(shared_spacing>=0.60,"shared facility approach preserves spacing")
	park.welfare.individuals[0].water=5.0
	park.brains[0].reset()
	park.step_animal(0,1.0/30)
	check(park.brains[0].intent=="water","care reselected before removal")
	park.enter_habitat()
	park.select_habitat(park.construction.cell_world(dest))
	park.toggle_facilities()
	park.remove_facility()
	park.exit_habitat()
	park.step_animal(0,1.0/30)
	check(park.brains[0].intent!="water","removed facility invalidates current goal")
	park.brains[0].reset()
	park.brains[1].reset()
	park.hunger=[100.0,100.0]
	park.welfare.individuals[0].water=100.0
	park.welfare.individuals[1].water=100.0
	park.welfare.individuals[0].energy=100.0
	park.welfare.individuals[1].energy=100.0
	var visited: Dictionary={}
	var seen_states: Dictionary={}
	for i in 1200:
		for j in 2:
			park.step_animal(j,1.0/30)
			visited[park.construction.cell(park.animals[j].position)]=true
			seen_states[park.brains[j].intent]=true
	check(visited.size()>=3 and seen_states.has("explore") and seen_states.has("idle"),"satisfied animals vary autonomous exploration and pauses")
	check(park.habitats.route_cache.size()<=128,"route cache remains bounded")
	park.select_animal(0)
	root.size=Vector2i(820,400)
	await process_frame
	await process_frame
	check(park.banner.text.contains("好奇") and park.welfare_panel.visible,"personality and current action appear in inspector")
	var rng_state: int=park.brains[0].rng.state
	park.persist()
	park.queue_free()
	await process_frame
	var loaded: Node=load("res://Park.tscn").instantiate()
	loaded.save_path=file
	root.add_child(loaded)
	loaded.set_process(false)
	check(loaded.brains[0].rng.state==rng_state and loaded.brains[0].waypoints.is_empty(),"reload restores RNG but replans transient paths")
	check(loaded.relocated[0] and loaded.brains[0].personality=="好奇","existing assignments and stable personality retained")
	loaded.queue_free()
	await process_frame
	DirAccess.remove_absolute(file)
	print("Phase 05: %d failures"%failures)
	quit(0 if failures==0 else 1)
