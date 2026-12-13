extends SceneTree
const SPECIES=preload("res://ParkSpecies.gd")
var failures:=0
func check(ok: bool,label: String):
	print("PASS " if ok else "FAIL ",label)
	if not ok: failures+=1
func _initialize():
	call_deferred("run")
func healthy(p: Node,i: int):
	p.hunger[i]=100.0
	p.welfare.individuals[i].water=100.0
	p.welfare.individuals[i].energy=100.0
	p.welfare.individuals[i].health=100.0
	p.brains[i].reset()
	p.brains[i].social_cooldown=0.0
func add_animal(p: Node,key: String,pos: Vector3,age: float,parents: Array=[]):
	var r: Dictionary=p.population.founder(p.population.next_id,SPECIES.DATA[key].name,"F",age,.5,key)
	p.population.next_id+=1
	r.parents=parents
	p.population.records.append(r)
	p.append_individual(r,pos,false)
	p.population_changed()
func run():
	root.size=Vector2i(820,400)
	var file:="user://phase22-test.cfg"
	DirAccess.remove_absolute(file)
	var p: Node=load("res://Park.tscn").instantiate()
	p.save_path=file
	root.add_child(p)
	p.set_process(false)
	p.set_speed(0)
	var ec: RefCounted=p.ecology
	var profiles: Dictionary={}
	for key in SPECIES.DATA:
		var profile:=SPECIES.ecology(key)
		check(profile.size()==14 and profile.ideal<=profile.max_group and not profile.enrich.is_empty(),"profile "+key)
		profiles[str(profile)]=true
	check(profiles.size()==p.population.SPECIES.size() and p.population.MAX_ANIMALS==24,"17 distinct profiles; capacity unchanged")
	check(SPECIES.mixing("zebra","giraffe").level==0,"compatible savanna animals")
	check(SPECIES.mixing("deer","zebra").level==1,"conditional herbivores")
	check(SPECIES.mixing("capybara","elephant").level==2,"incompatible size and water")
	check(SPECIES.mixing("wolf","tiger").level==2,"existing predator safety")
	for i in 2: healthy(p,i)
	p.animals[0].position=Vector3(-3,0,0)
	p.animals[1].position=Vector3(3,0,0)
	ec.elapsed=0.0
	ec.refresh()
	check(ec.leader(1)==0,"stable adult group leader")
	check(ec.group_goal(1) and p.brains[1].intent=="herd","follower receives real route")
	var distance: float=p.animals[1].position.distance_to(p.animals[0].position)
	for a in 90: p.behavior_tick(1,1.0/30)
	check(p.animals[1].position.distance_to(p.animals[0].position)<distance,"actual movement toward companion")
	p.choose(0)
	p.build()
	p.stock=3
	p.hunger[1]=10
	p.decide_animal(1)
	check(p.brains[1].intent=="food","starvation interrupts group activity")
	var stock: int=p.stock
	healthy(p,1)
	p.animals[1].position=p.animals[0].position+Vector3(.7,0,0)
	ec.elapsed=9.0
	ec.group_goal(0)
	ec.group_goal(1)
	p.behavior_tick(0,.1)
	p.behavior_tick(1,.1)
	check(p.actions[0]=="群體覓食" and p.actions[1]=="群體覓食","coordinated group forage")
	check(p.stock==stock,"group forage cannot generate or consume free food")
	healthy(p,0); healthy(p,1)
	ec.elapsed=0.0
	ec.group_goal(0); ec.group_goal(1)
	p.behavior_tick(0,.1); p.behavior_tick(1,.1)
	check(p.actions[0]=="集體休息" and p.actions[1]=="集體休息","coordinated group rest")
	healthy(p,0); healthy(p,1)
	ec.elapsed=18.0
	check(not ec.group_goal(1),"periodic independent dispersal")
	var initial: Dictionary=ec.report(0)
	check(initial.parts.size()==11 and initial.count==2,"actual multi-factor habitat report")
	add_animal(p,"capybara",Vector3(0,0,0),.3,[1,2])
	healthy(p,2)
	ec.refresh()
	check(ec.leader(2)==0 and ec.group_goal(2) and p.brains[2].activity=="parent","juvenile follows actual parent ID")
	p.cash=10000
	var m: Node=p.market
	m.open(); m.select_species("zebra")
	check(m.quick_build() and m.buy(),"real new habitat")
	m.close()
	var z: int=p.animals.size()-1
	var cell: Vector2i=p.construction.cell(p.animals[z].position)
	var id: int=ec.home(z)
	ec.refresh()
	var before: float=ec.report(z).score
	var original: Dictionary=ec.report(z).parts.duplicate()
	p.habitat_art.terrain[cell]="alpine"
	p.habitat_art.update_biome_mix()
	ec.invalidate()
	check(ec.report(z).parts["地表"]<original["地表"],"terrain preference responds to actual surface")
	var placed:=false
	for c in p.habitats.regions[id].cells:
		if not p.welfare.facilities.has(c) and not p.habitat_art.items.has(c):
			p.habitat_art.items[c]="tree"
			placed=true
			break
	ec.invalidate()
	check(placed and ec.report(z).parts["植被"]>original["植被"],"vegetation changes suitability")
	check(ec.report(z).score!=before,"real environment modifies total score")
	healthy(p,z)
	p.welfare.individuals[z].stress=0.0
	p.step_animal(z,1.0)
	check(p.welfare.individuals[z].stress>0,"actual habitat fit affects existing welfare stress")
	check(m.mixing_warning("deer",id).contains("有條件"),"market presents conditional mixing reason")
	check(not p.same_habitat(0,z) and ec.leader(z)==z,"groups cannot cross enclosure")
	# Legacy overcrowded enclosure: test conflict without bypassing safety in player market.
	add_animal(p,"tiger",Vector3(-1,0,1),4)
	add_animal(p,"tiger",Vector3(0,0,1),4)
	var t: int=p.animals.size()-2
	var u: int=t+1
	healthy(p,t); healthy(p,u)
	ec.refresh()
	check(ec.leader(t)==-1 and ec.report(t).parts["社交"]<100,"solitary adults prefer distance")
	check(ec.group_goal(t) and p.brains[t].intent=="avoid","solitary animal moves away")
	healthy(p,t); healthy(p,u)
	var old: float=p.welfare.individuals[u].health
	check(ec.conflict(t,u,true),"crowded territorial animals can conflict")
	check(p.welfare.individuals[u].health<old and p.welfare.individuals[u].stress>0,"conflict causes actual health loss and stress")
	check(not ec.conflict(t,u,true),"conflict cooldown prevents repeated attacks")
	var uid: int=p.population.records[u].id
	check(p.crisis.ill(u) and p.crisis.sick[uid].kind=="injury","severe injury uses existing medical record")
	check(p.crisis.build_clinic() and p.crisis.treat(u),"injury uses existing paid veterinary treatment")
	p.crisis.step(18.0)
	check(not p.crisis.ill(u),"veterinary treatment completes")
	check(ec.snapshot().cooldown.has(uid),"stable ID cooldown save")
	var scans: int=ec.scans
	ec.timer=2.0
	for a in 20: ec.step(.02)
	check(ec.scans==scans,"ecology scan not every frame")
	p.guide.open_encyclopedia("tiger",t)
	await process_frame
	await process_frame
	check(p.guide.gallery.visible and p.guide.encyclopedia_label.text.contains("目前個體"),"live individual encyclopedia")
	check(p.guide.gallery.size.x<=820 and p.guide.encyclopedia_scroll.size.x>=260 and p.guide.gallery_view.size.x>=280 and p.guide.gallery.size.y<=400,"mobile landscape encyclopedia layout")
	for key in SPECIES.DATA:
		p.guide.select_dino(key)
		check(is_instance_valid(p.guide.gallery_model) and p.guide.encyclopedia_label.text.contains(SPECIES.DATA[key].name),"3D encyclopedia "+key)
	p.guide.close_gallery()
	p.guide.open_gallery()
	check(not p.guide.encyclopedia_mode and p.guide.gallery_cards.size()==p.guide.DINOS.size(),"original dinosaur observation unchanged")
	p.guide.close_gallery()
	p.management.open()
	p.management.open_catalog()
	check(p.guide.encyclopedia_mode and p.guide.modal=="gallery","management catalog entry")
	p.guide.close_gallery()
	p.persist()
	var snapshot: Dictionary=ec.snapshot()
	p.queue_free()
	await process_frame
	var q: Node=load("res://Park.tscn").instantiate()
	q.save_path=file
	root.add_child(q)
	q.set_process(false)
	check(q.ecology.encounters==snapshot.encounters and q.ecology.cooldown.has(uid),"new save restores ecology cooldown and encounter count")
	check(q.animals.size()==u+1 and q.population.records[u].id==uid,"stable population after load")
	q.queue_free()
	await process_frame
	DirAccess.remove_absolute(file)
	print("PHASE 22 ", "OK" if failures==0 else "FAILED "+str(failures))
	quit(failures)
