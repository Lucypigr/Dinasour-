extends SceneTree
const S=preload("res://ParkSpecies.gd")
const M=preload("res://ParkAnimalMotion.gd")
var failures:=0
var p:Node
func check(ok:bool,label:String):
	print("PASS " if ok else "FAIL ",label)
	if not ok:failures+=1
func _initialize():call_deferred("run")
func fresh(file:String,erase:=true):
	if is_instance_valid(p):
		p.queue_free()
		await process_frame
	if erase:DirAccess.remove_absolute(file)
	p=load("res://Park.tscn").instantiate()
	p.save_path=file
	root.add_child(p)
	p.set_process(false)
	p.set_speed(0)
	p.cash=50000
	p.guide.dismiss()
func frames():
	for j in 3:await process_frame
func run():
	root.size=Vector2i(820,400)
	var keys:Array=S.NEW_MODERN+S.NEW_DINOS
	check(S.DATA.size()==17+keys.size()+S.EXTRA_MODERN.size()+S.EXTRA_DINOS.size()+S.PTEROSAURS.size()+S.MARINE_REPTILES.size() and S.ECOLOGY.size()==S.DATA.size(),"catalog complete; no placeholder species")
	check(S.DINOS.size()==8+S.NEW_DINOS.size()+S.EXTRA_DINOS.size() and not S.is_dinosaur("ostrich"),"bird is not prehistoric research")
	check(S.DATA.ostrich.mode=="egg" and S.matches("ostrich",2,"",true),"natural egg-laying bird category")
	check(S.matches("wild_boar",5,"野豬",true) and not S.matches("wild_boar",4,"",true),"omnivore category and search")
	for k:String in keys:
		var file:="user://phase29-"+k+".cfg"
		await fresh(file)
		var d:Dictionary=S.DATA[k]
		var m:Node=p.market
		check(S.META.has(k) and S.ecology(k)!=S.ecology("capybara") and d.rate>0 and d.water_rate>0 and d.upkeep>0,k+" distinct profile")
		check(S.thumbnail(k)!=null and m.cards.has(k) and m.cards[k].icon!=null,k+" actual thumbnail and market")
		if k in p.research.LOCKED:
			check(not p.research.unlocked(k),k+" locked before research")
			if S.is_dinosaur(k):
				p.research.lab_built=true
				for n in 3:
					check(p.research.start("expedition",k),k+" expedition")
					p.research.step(18)
					check(p.research.start("analysis",k),k+" analysis")
					p.research.step(12)
			else:
				p.research.lab_built=true
				p.research.reputation=60
				check(p.research.start("modern",k),k+" modern research")
				p.research.step(30)
			check(p.research.unlocked(k),k+" research unlock")
		m.open()
		m.select_species(k)
		check(m.quick_build(),k+" valid paid habitat")
		var id:int=m.destination()
		if not p.habitats.usable(id):
			check(false,k+" habitat topology")
			continue
		var before:int=p.cash
		if not m.buy():
			check(false,k+" paid purchase")
			continue
		check(p.cash==before-d.price,k+" one purchase debit")
		var i:int=p.animals.size()-1
		var uid:int=p.population.records[i].id
		check(p.population.records[i].species==k and p.relocated[i] and p.crisis.home_id(i)==id,k+" actual animal in habitat")
		var body:Node3D=p.animals[i]
		var player:AnimationPlayer=p.players[i]
		var rigs:=body.find_children("*","Skeleton3D",true,false)
		check(not rigs.is_empty() and body.find_children("*","MeshInstance3D",true,false).size()>1,k+" real skinned model")
		for clip:String in M.CLIPS:
			var animation:=player.get_animation(clip)
			check(animation!=null and animation.get_track_count()>0 and animation.length>0,k+" anim "+clip)
			player.play(clip)
			player.advance(.2)
		var idle:=player.get_animation("idle")
		var drink:=player.get_animation("drink")
		var changed:=false
		for track in mini(idle.get_track_count(),drink.get_track_count()):
			if idle.track_get_type(track)==Animation.TYPE_ROTATION_3D and drink.track_get_type(track)==Animation.TYPE_ROTATION_3D and not idle.rotation_track_interpolate(track,.2).is_equal_approx(drink.rotation_track_interpolate(track,.2)):changed=true
		check(changed,k+" drinking bone motion differs from idle")
		check(p.ecology.report(i).parts.size()==11,k+" ecology and welfare")
		p.hunger[i]=20
		var food:Variant=p.food_source(i)
		check(food!=null,k+" food source")
		if food!=null:
			# Travel via legitimate path until arriving; no direct welfare writes.
			p.plan_goal(i,"food",food)
			for n in 300:
				p.step_animal(i,.1)
				if p.eating[i]>0:break
			check(p.hunger[i]>25 and p.eating[i]>0,k+" travel and consumption")
		if d.diet=="mixed":
			p.add_habitat_food(m.target,"meat")
			check(p.food_at(i,m.target) in ["plant","meat"] and S.mixing(k,"deer").level==2,k+" mixed diet conservative safety")
		p.welfare.individuals[i].water=20
		p.eating[i]=0
		p.brains[i].reset()
		for n in 400:
			p.step_animal(i,.1)
			if p.welfare.individuals[i].water>25:break
		check(p.welfare.individuals[i].water>25,k+" reachable drinking")
		p.welfare.individuals[i].energy=20
		p.welfare.individuals[i].water=90
		p.hunger[i]=90
		p.brains[i].reset()
		for n in 400:
			p.step_animal(i,.1)
			if p.welfare.individuals[i].energy>25:break
		check(p.welfare.individuals[i].energy>25,k+" reachable resting")
		check(p.economy.upkeep_rate()>=d.upkeep,k+" actual upkeep")
		check(p.staff.build("prep"),k+" caretaker facility")
		var kind:String=p.feed_kind(i)
		p.food_supply(kind)[m.target]=0
		var job:Dictionary={}
		for j in p.staff.job_candidates({"zone":null}):
			if j.get("kind")=="feed" and j.get("diet")==kind and not j.get("starter",false):job=j;break
		var balance:int=p.cash
		if not job.is_empty():p.staff.complete_job({"job":job})
		check(not job.is_empty() and p.cash==balance-p.feed_cost(kind) and p.food_supply(kind).get(m.target,0)>0,k+" keeper real paid feed")
		p.guests.refresh_views()
		var view:Dictionary={}
		for v in p.guests.views:
			if i in v.animals:view=v;break
		check(not view.is_empty() and p.guests.interest({"type":1},view)>0,k+" public viewing attraction")
		check(p.crisis.build_clinic() and p.crisis.infect(i) and p.crisis.treat(i),k+" actual vet treatment")
		p.crisis.step(18.1)
		check(not p.crisis.ill(i),k+" actual recovery")
		var mate:Dictionary=p.population.founder(9999,d.name,"M",float(d.adult)+1,.5,k)
		var child:Dictionary=p.population.offspring(p.population.records[i],mate)
		check(child.species==k and child.parents==[uid,9999] and child.genes.size()==5,k+" heritable traits and genealogy")
		if k=="hippo" or k=="tapir":
			var pair:Array=[]
			for c:Vector2i in p.habitats.regions[id].cells:
				if not p.habitat_art.free_cell(c):continue
				for dir in [Vector2i.RIGHT,Vector2i.DOWN]:
					if p.habitat_art.free_cell(c+dir) and p.habitats.region_at(c+dir)==id:pair=[c,c+dir];break
				if not pair.is_empty():break
			check(pair.size()==2 and p.habitat_art.place("wallow",pair[0]) and p.habitat_art.place("wallow",pair[1]),k+" functional bathing pool")
			if pair.size()==2:
				p.ecology.invalidate()
				check(p.ecology.report(i).parts["水景"]>0 and p.habitat_art.pool_usable(pair[0]),k+" actual pool welfare")
				p.hunger[i]=90
				p.welfare.individuals[i].water=90
				p.welfare.individuals[i].energy=90
				p.brains[i].reset()
				p.plan_goal(i,"enrich",pair[0])
				p.brains[i].remaining=4.0
				var bathed:=false
				for n in 300:
					p.step_animal(i,.1)
					if p.actions[i]=="浸水休息":bathed=true;break
				check(bathed,k+" travels to pool and actually bathes")
		m.close()
		p.guide.open_gallery()
		p.guide.select_dino(k)
		check(p.guide.species==k and is_instance_valid(p.guide.gallery_model),k+" isolated 3D observation")
		p.guide.close_gallery()
		p.persist()
		await fresh(file,false)
		i=p.population.index_of(uid)
		check(i>=0 and p.population.records[i].species==k and p.relocated[i] and p.players[i].has_animation("drink"),k+" save reload")
		if k in S.NEW_DINOS:
			p.research.hatchery_built=true
			var c:Vector2i=p.construction.cell(p.animals[i].position)
			p.market.open()
			p.market.sell_mode()
			p.market.sale_id=uid
			check(p.market.sell(),k+" legitimate sale frees hatch space")
			var price:int=p.cash
			check(p.research.hatch(k,"F",c) and p.cash==price-p.research.hatch_cost(k),k+" DNA egg transaction")
			p.population.step(float(d.incubation)+.1)
			check(p.population.records[-1].species==k and p.population.records[-1].age<d.adult,k+" actual hatched juvenile")
		if k=="ostrich":
			p.research.hatchery_built=true
			check(not p.research.hatch(k,"F",p.construction.cell(p.animals[i].position)),"ostrich cannot use dinosaur DNA")
			p.population.records[i].pregnancy={"remaining":.1,"child":p.population.offspring(p.population.records[i],mate)}
			p.population.step(.2)
			check(p.population.eggs.size()==1 and p.population.eggs[0].child.species==k,"ostrich natural egg laid")
			p.population.step(float(d.incubation)+.1)
			check(p.population.records[-1].species==k and p.population.records[-1].age<d.adult,"ostrich egg hatches without DNA")

	for k:String in ["tiger","elephant","spinosaurus"]:
		var b:Node3D=p.create_animal_visual(p,1.0,k)
		check(not b.find_children("*","Skeleton3D",true,false).is_empty() and b.get_meta("motion_sources").idle=="native",k+" replaced with native rig")
		b.queue_free()
	p.market.open()
	for extent:Vector2i in [Vector2i(390,844),Vector2i(844,390),Vector2i(820,400),Vector2i(1280,720)]:
		root.size=extent
		await frames()
		var rect:Rect2=p.market.panel.get_global_rect()
		check(rect.position.x>=-1 and rect.end.x<=extent.x+1 and rect.position.y>=-1 and rect.end.y<=extent.y+1,"market responsive "+str(extent))
	p.market.category.select(2)
	p.market.filter_cards()
	check(p.market.cards.ostrich.visible and not p.market.cards.trex.visible,"bird filter")
	p.market.close()
	check(p.population.MAX_ANIMALS==24,"capacity unchanged")
	print("Phase 24 species failures: ",failures)
	p.queue_free()
	await process_frame
	quit(failures)
