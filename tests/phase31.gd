extends SceneTree
const S=preload("res://ParkSpecies.gd")
const M=preload("res://ParkAnimalMotion.gd")
const A=preload("res://ParkArboreal.gd")
var p:Node
var failures:=0
func check(ok:bool,label:String):
	print("PASS " if ok else "FAIL ",label)
	if not ok:failures+=1
func _initialize():call_deferred("run")
func fresh(file:String,erase:=true):
	if is_instance_valid(p):p.queue_free();await process_frame
	if erase:DirAccess.remove_absolute(file)
	p=load("res://Park.tscn").instantiate()
	p.save_path=file
	root.add_child(p)
	p.set_process(false)
	p.set_speed(0)
	if erase:p.cash=50000
func unlock(k:String):
	p.research.lab_built=true
	p.research.reputation=60
	if k in S.DINOS:
		for n in 3:
			check(p.research.start("expedition",k),k+" fossil expedition")
			p.research.step(18)
			check(p.research.start("analysis",k),k+" DNA analysis")
			p.research.step(12)
	else:
		check(p.research.start("modern",k),k+" modern research")
		p.research.step(30)
	check(p.research.unlocked(k),k+" unlocked")
func buy(k:String)->int:
	p.market.open();p.market.select_species(k)
	check(p.market.quick_build(),k+" authentic paid habitat")
	check(p.market.buy(),k+" actual animal acquisition")
	p.market.close()
	return p.animals.size()-1
func verify_rig(i:int,k:String):
	var model:Node3D=p.animals[i]
	var rigs:=model.find_children("*","Skeleton3D",true,false)
	check(rigs.size()==1 and rigs[0].get_bone_count()>=15,k+" full bone hierarchy")
	var meshes:=model.find_children("*","MeshInstance3D",true,false)
	check(meshes.any(func(m):return m.skin!=null and m.mesh!=null),k+" weighted skinned mesh")
	var player:AnimationPlayer=p.players[i]
	for clip in M.CLIPS:
		check(player.has_animation(clip) and player.get_animation(clip).get_track_count()>10,k+" animation "+clip)
		player.play(clip);player.advance(.2)
	var idle:Animation=player.get_animation("idle")
	var walk:Animation=player.get_animation("walk")
	var changed:=false
	for t in mini(idle.get_track_count(),walk.get_track_count()):
		if idle.track_get_type(t)==Animation.TYPE_ROTATION_3D and walk.track_get_type(t)==Animation.TYPE_ROTATION_3D and not idle.rotation_track_interpolate(t,.2).is_equal_approx(walk.rotation_track_interpolate(t,.2)):changed=true
	check(changed,k+" walk differs from idle")
func run():
	if OS.get_environment("XDG_DATA_HOME").is_empty():quit(1);return
	root.size=Vector2i(820,400)
	check(S.DATA.size()==40+S.PHASE242.size()+S.PHASE243.size()+S.PHASE244.size()+S.PHASE245.size()+S.REPTILES_11.size() and S.DINOS.size()==16 and S.THUMB_KEYS.size()==S.DATA.size(),"40 unique animals and 16 dinosaurs")
	for k in S.DATA:check(S.thumbnail(k)!=null and S.ECOLOGY.has(k),"catalog "+k)
	for k:String in S.EXTRA_DINOS+["brachiosaurus"]:
		var file:="user://phase31-"+k+".cfg"
		await fresh(file)
		unlock(k)
		var i:=buy(k)
		verify_rig(i,k)
		var uid:int=p.population.records[i].id
		var c:Vector2i=p.construction.cell(p.animals[i].position)
		var mate:Dictionary=p.population.founder(9999,k,"M",float(S.DATA[k].adult)+1,.5,k)
		check(p.population.offspring(p.population.records[i],mate).species==k,k+" genetic offspring")
		p.guide.open_gallery();p.guide.select_dino(k)
		check(p.guide.species==k and is_instance_valid(p.guide.gallery_model),k+" real observation entry")
		p.guide.close_gallery();p.persist()
		await fresh(file,false)
		i=p.population.index_of(uid)
		check(i>=0 and p.population.records[i].species==k,k+" save reload")
		verify_rig(i,k)
		p.market.open();p.market.sell_mode();p.market.sale_id=uid
		check(p.market.sell(),k+" animal sale")
		p.market.close();p.research.hatchery_built=true
		check(p.research.hatch(k,"F",c),k+" actual DNA incubation")
		p.population.step(float(S.DATA[k].incubation)+.1)
		check(p.population.records[-1].species==k,k+" juvenile hatch")
	await fresh("user://phase31-koala.cfg")
	unlock("koala")
	var i:=buy("koala")
	verify_rig(i,"koala")
	var uid:int=p.population.records[i].id
	var id:int=p.habitats.region_at(p.construction.cell(p.animals[i].position))
	var rack:Vector2i=p.arboreal.rack(id)
	check(p.habitat_art.items[rack]=="leaf_rack" and p.habitat_eucalyptus.get(rack,0)==3,"special rack and purchased leaves")
	p.hunger[i]=20
	p.add_habitat_food(rack,"plant")
	var before:int=p.habitat_food[rack]
	var max_height:=0.0
	for n in 500:
		p.step_animal(i,.1)
		max_height=maxf(max_height,p.animals[i].position.y)
		if p.hunger[i]>40 and not p.arboreal.states.has(uid):break
	check(max_height>1 and p.hunger[i]>40 and p.habitat_eucalyptus.get(rack,0)==2 and p.habitat_food[rack]==before,"real climbing, eating, descending; grass untouched")
	p.welfare.individuals[i].energy=45
	p.hunger[i]=95
	var high:=false
	for n in 500:
		p.step_animal(i,.1)
		if p.actions[i]=="樹上休息":high=true;break
	check(high and p.animals[i].position.y>1,"actual elevated rest")
	var cell:Vector2i=p.arboreal.states.get(uid,{}).get("cell",rack)
	check(p.habitat_art.remove(cell) and not p.arboreal.states.has(uid) and p.animals[i].position.y==p.construction.height_at(p.animals[i].position),"remove occupied tree grounds safely")
	p.habitat_eucalyptus[rack]=0
	p.hunger[i]=20
	p.welfare.individuals[i].energy=95
	for n in 50:p.step_animal(i,.1)
	check(p.hunger[i]<20 and p.habitat_food[rack]==before,"no normal feed substitute")
	check(p.staff.build("prep"),"staff prep building")
	var job:Dictionary={}
	for j in p.staff.job_candidates({"zone":null}):
		if j.get("diet")=="eucalyptus":job=j;break
	check(not job.is_empty(),"keeper special feed job")
	if not job.is_empty():
		var cash:int=p.cash
		p.staff.complete_job({"job":job})
		check(p.habitat_eucalyptus[rack]==3 and p.cash==cash-20,"real paid keeper refill")
	p.persist()
	await fresh("user://phase31-koala.cfg",false)
	check(p.habitat_eucalyptus.get(rack,0)==3 and p.population.index_of(uid)>=0,"leaves and koala saved")
	i=p.population.index_of(uid)
	# Multiple animals reserve individual nodes; disease interrupts climbing safely.
	var baby:Dictionary=p.population.offspring(p.population.records[i],p.population.founder(9999,"koala","M",4,.5,"koala"))
	var cell2:Vector2i=p.construction.cell(p.animals[i].position)
	p.population.add_child_record(baby,p.cell_slot(p.animals.size(),cell2),true)
	var j:int=p.population.index_of(baby.id)
	check(p.population.stage(p.population.records[j])=="幼年" and p.population.records[j].parents.size()==2,"koala offspring and bloodline")
	check(p.arboreal.start(i,rack,true) and not p.arboreal.start(j,rack,true),"node reservation excludes second koala")
	check(p.crisis.infect(i),"koala disease system")
	p.step_animal(i,.1)
	check(not p.arboreal.states.has(uid) and not p.arboreal.reservations.has(rack),"illness clears climbing reservation")
	check(p.crisis.build_clinic() and p.crisis.treat(i),"koala actual veterinary treatment")
	p.crisis.step(19)
	check(not p.crisis.ill(i),"koala recovery")
	p.guide.open_encyclopedia("koala");p.guide.close_gallery()
	check(p.ecology.report(i).parts.has("樹棲"),"arboreal welfare score")
	for extent in [Vector2i(390,844),Vector2i(844,390)]:
		root.size=extent;p.market.open()
		await process_frame;await process_frame
		check(p.market.cards.size()==S.DATA.size() and p.market.panel.get_global_rect().end.x<=extent.x,"40 market responsive "+str(extent))
		p.market.close()
	p.queue_free();await process_frame
	quit(failures)
