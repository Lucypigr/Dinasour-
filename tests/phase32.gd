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
	check(rigs.size()==1 and rigs[0].get_bone_count()>=6,k+" full bone hierarchy")
	var meshes:=model.find_children("*","MeshInstance3D",true,false)
	check(meshes.any(func(m):return m.skin!=null and m.mesh!=null),k+" weighted skinned mesh")
	var player:AnimationPlayer=p.players[i]
	for clip in M.CLIPS:
		check(player.has_animation(clip) and player.get_animation(clip).get_track_count()>3,k+" animation "+clip)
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
	check(S.DATA.size()==60+S.PHASE243.size()+S.PHASE244.size()+S.PHASE245.size()+S.REPTILES_11.size() and S.THUMB_KEYS.size()==S.DATA.size() and S.DINOS.size()==16,"60 species / 16 dinosaurs")
	check(S.META.tapir.scientific=="Tapirus terrestris","tapir exact source ID unchanged")
	for k:String in S.PHASE242:
		var file:="user://phase32-"+k+".cfg"
		await fresh(file)
		unlock(k)
		var i:=buy(k)
		if p.population.records[i].species!=k:check(false,k+" acquisition");continue
		verify_rig(i,k)
		var uid:int=p.population.records[i].id
		var cell:Vector2i=p.construction.cell(p.animals[i].position)
		var id:int=p.habitats.region_at(cell)
		check(p.relocated[i] and p.habitats.usable(id),k+" valid home")
		p.guide.open_encyclopedia(k)
		check(p.guide.species==k and is_instance_valid(p.guide.gallery_model),k+" real gallery")
		p.guide.close_gallery()
		var kind:String=p.diet(i)
		var food:Variant=p.food_source(i)
		check(food!=null and p.food_supply(kind).get(food,0)>0,k+" dedicated feed stocked")
		if food!=null:
			var before:int=p.food_supply(kind).get(food,0)
			p.hunger[i]=20
			var orig:Vector3=p.animals[i].position
			for n in 650:
				p.step_animal(i,.1)
				if p.food_supply(kind).get(food,0)<before:break
			check(p.hunger[i]>20 and p.food_supply(kind).get(food,0)<before,k+" actual food consumed")
			check(p.animals[i].position.distance_to(orig)>.05 or p.construction.cell(orig)==food,k+" movement to food")
		p.welfare.individuals[i].water=25
		for n in 600:
			p.step_animal(i,.1)
			if p.welfare.individuals[i].water>40:break
		check(p.welfare.individuals[i].water>40,k+" actual drinking")
		p.ecology.refresh()
		check(p.ecology.report(i).parts.has("溫度"),k+" temperature fitness")
		if k in ["giant_panda","sun_bear","gorilla"]:
			check(p.staff.build("prep"),k+" staff food prep")
			var target:Variant=p.feed_target(id,kind)
			for f in p.food_supply(kind).keys():
				if p.habitats.region_at(f)==id:p.food_supply(kind)[f]=0
			p.hunger[i]=20
			var job:Dictionary={}
			for candidate in p.staff.job_candidates({"zone":null}):
				if candidate.get("diet")==kind:job=candidate;break
			check(not job.is_empty(),k+" specialist staff job")
			if not job.is_empty():
				var cash:int=p.cash
				p.staff.complete_job({"job":job})
				check(p.food_supply(kind).get(target,0)==3 and p.cash==cash-p.feed_cost(kind),k+" actual paid specialist refill")
		if k=="snow_leopard":
			for c in p.habitats.regions[id].cells:
				if p.habitat_art.free_cell(c):
					p.animals[i].position=p.construction.grounded(p.construction.cell_world(c))
					p.habitat_art.terrain[c]="grass"
					var before:float=p.ecology.temperature_fit(i)
					check(p.habitat_art.place("cool_zone",c) and p.ecology.temperature_fit(i)>before,k+" cooling changes fitness")
					break
		var mate:Dictionary=p.population.founder(9999,k,"M",float(S.DATA[k].adult)+1,.5,k)
		var child:Dictionary=p.population.offspring(p.population.records[i],mate)
		check(child.species==k and child.parents.size()==2,k+" genetic offspring")
		p.population.records[i].pregnancy={"remaining":0.1,"child":child}
		p.population.finish_pregnancy(i)
		if S.DATA[k].mode=="egg":p.population.step(float(S.DATA[k].incubation)+.1)
		check(p.population.index_of(child.id)>=0 and p.population.stage(p.population.records[p.population.index_of(child.id)])=="幼年",k+" birth or hatching path")
		p.persist()
		await fresh(file,false)
		i=p.population.index_of(uid)
		check(i>=0 and p.population.records[i].species==k and p.population.index_of(child.id)>=0,k+" old-format save roundtrip")
		if kind in p.specialist_food:check(p.specialist_food[kind].size()>0,k+" specialist stock saved")
		check(p.crisis.infect(i),k+" disease integration")
		check(p.crisis.build_clinic() and p.crisis.treat(i),k+" veterinarian")
		p.crisis.step(19)
		check(not p.crisis.ill(i),k+" treatment completed")
	# New props and paid dedicated feed for arboreal animal.
	await fresh("user://phase32-tree.cfg")
	unlock("orangutan")
	var i:=buy("orangutan")
	var id:int=p.habitats.region_at(p.construction.cell(p.animals[i].position))
	var props:Array=["rope_high","tree_bridge","climb_tower","hanging_feeder","primate_nest","puzzle_feeder","cool_zone","warm_zone"]
	var placed:Dictionary={}
	for k in props:
		for c in p.habitats.regions[id].cells:
			if p.habitat_art.free_cell(c):
				if p.habitat_art.place(k,c):placed[k]=c;break
		check(placed.has(k),k+" actual construction")
	var rack:Variant=placed.get("hanging_feeder")
	if rack!=null:
		p.add_habitat_food(rack,"primate")
		p.hunger[i]=20
		p.welfare.individuals[i].water=100
		p.arboreal.start(i,rack,true)
		var height:=0.0
		for n in 600:
			p.step_animal(i,.1);height=maxf(height,p.animals[i].position.y)
			if p.hunger[i]>45 and not p.arboreal.states.has(p.population.records[i].id):break
		check(height>1.0 and p.specialist_food.primate.get(rack,0)==2,"orangutan elevated feeding real consumption")
		check(p.habitat_art.remove(rack),"occupied food facility removal")
	var puzzle:Variant=placed.get("puzzle_feeder")
	if puzzle!=null:
		for f in p.specialist_food.primate.keys():p.specialist_food.primate[f]=0
		p.add_habitat_food(puzzle,"primate")
		p.hunger[i]=20;p.welfare.individuals[i].water=100;p.welfare.individuals[i].stress=50
		p.arboreal.release(p.population.records[i].id)
		var uses:int=p.habitat_art.uses
		for n in 650:
			p.step_animal(i,.1)
			if p.specialist_food.primate.get(puzzle,0)<3:break
		check(p.specialist_food.primate.get(puzzle,0)==2 and p.habitat_art.uses>uses,"puzzle feeder actual food and enrichment interaction")
	check(p.economy.upkeep_rate()>=4,"thermal facility upkeep")
	# Temperature is local and operational, not merely a decorative label.
	var warm:Variant=placed.get("warm_zone")
	if warm!=null:
		p.animals[i].position=p.construction.grounded(p.construction.cell_world(warm))
		p.habitat_art.terrain[warm]="alpine"
		var adjusted:float=p.ecology.temperature_fit(i)
		p.habitat_art.remove(warm)
		check(adjusted>p.ecology.temperature_fit(i),"local warm zone actually improves temperature fitness")
	# Two adjacent, same-height nodes are needed for a safe crossing.
	var rope:Variant=placed.get("rope_high")
	var bridge:Variant=placed.get("tree_bridge")
	if rope!=null and bridge!=null:
		p.habitat_art.remove(bridge)
		var adjacent:Variant=null
		for d in [Vector2i.RIGHT,Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN]:
			if p.habitat_art.free_cell(rope+d):adjacent=rope+d;break
		if adjacent!=null:
			check(p.habitat_art.place("tree_bridge",adjacent),"adjacent bridge placed")
			p.hunger[i]=100;p.welfare.individuals[i].water=100;p.welfare.individuals[i].energy=45
			p.arboreal.release(p.population.records[i].id)
			check(p.arboreal.start(i,rope,false),"rope route reserved")
			var crossed:=false
			for n in 900:
				p.step_animal(i,.1)
				var state:Dictionary=p.arboreal.states.get(p.population.records[i].id,{})
				if state.get("cell")==adjacent and p.animals[i].position.y>1.0:crossed=true;break
			check(crossed,"actual elevated cross-platform traversal")
			p.habitat_art.remove(adjacent)
			check(not p.arboreal.states.has(p.population.records[i].id),"bridge deletion clears reservation")
		else:check(false,"adjacent bridge space")

	for extent in [Vector2i(390,844),Vector2i(844,390)]:
		root.size=extent;p.market.open();await process_frame;await process_frame
		check(p.market.cards.size()==S.DATA.size() and p.market.panel.get_global_rect().end.x<=extent.x,"60 market responsive "+str(extent))
		p.market.close()
	p.queue_free();await process_frame
	quit(failures)
