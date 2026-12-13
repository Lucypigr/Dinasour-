extends SceneTree
var failures:=0
func check(ok: bool,label: String):
	print("PASS " if ok else "FAIL ",label)
	if not ok: failures+=1
func _initialize():
	call_deferred("run")
func new_park(file: String) -> Node:
	var p: Node=load("res://Park.tscn").instantiate()
	p.save_path=file
	root.add_child(p)
	p.set_process(false)
	p.set_speed(0)
	return p
func healthy(p: Node,i: int):
	p.hunger[i]=100.0
	p.welfare.individuals[i]={"water":100.0,"energy":100.0,"health":100.0,"stress":0.0}
	p.population.records[i].cooldown=0.0
	p.brains[i].reset()
	p.brains[i].social_cooldown=0.0
func run():
	root.size=Vector2i(820,400)
	var file:="user://phase23-test.cfg"
	DirAccess.remove_absolute(file)
	var p:=new_park(file)
	var pop: RefCounted=p.population
	var a: Dictionary=pop.records[0]
	var b: Dictionary=pop.records[1]
	for k in pop.GENE_KEYS:
		a.genes[k]=.25
		b.genes[k]=.75
	healthy(p,0); healthy(p,1)
	check(pop.GENE_KEYS.size()==5 and pop.genetic_text(0).contains("抗病"),"five real genetic scores")
	for n in 12:
		var child: Dictionary=pop.offspring(a,b)
		check(child.genes.values().all(func(v):return v>=.38 and v<=.62) and child.parents==[1,2] and child.generation==1,"bounded biparental inheritance "+str(n))
	var low: float=p.animals[0].scale.x
	a.genes.size=1.0
	pop.apply_traits(0)
	check(p.animals[0].scale.x>low,"size gene modifies model")
	a.genes.vitality=0.0
	pop.apply_traits(0)
	var velocity: float=p.brains[0].speed
	a.genes.vitality=1.0
	pop.apply_traits(0)
	check(p.brains[0].speed>velocity,"vitality gene modifies speed")
	a.genes.adaptation=0.0
	b.genes.adaptation=1.0
	for i in 2: p.welfare.advance(i,10,100,100,100,false,false,false,100,0,float(pop.records[i].genes.adaptation))
	check(p.welfare.individuals[0].stress>p.welfare.individuals[1].stress,"adaptation affects habitat stress")
	healthy(p,0); healthy(p,1)
	a.genes.resistance=0.0
	b.genes.resistance=1.0
	p.crisis.infect(0); p.crisis.infect(1)
	p.crisis.step(4.0)
	check(p.crisis.sick[1].severity>p.crisis.sick[2].severity,"disease resistance affects illness")
	p.crisis.sick.clear()
	healthy(p,0); healthy(p,1)
	check(pop.set_preferred(1,2) and pop.records[0].preferred==2,"stable preferred partner")
	check(not pop.set_preferred(1,1),"self pairing forbidden")
	check(pop.set_breeding(2,false) and not pop.compatible(0,1) and not pop.conceive(0,1),"disabled partner cannot conceive")
	check(pop.set_breeding(2,true) and pop.compatible(0,1),"enable preserves ordinary eligibility")
	p.animals[0].position=Vector3(-1,0,0)
	p.animals[1].position=Vector3(0,0,0)
	a.genes.fertility=0.0; b.genes.fertility=0.0
	for t in 16: pop.step(.5)
	check(a.pregnancy.is_empty() and a.court>=7,"low fertility requires longer courtship")
	a.genes.fertility=1.0; b.genes.fertility=1.0
	pop.step(.5)
	check(not a.pregnancy.is_empty(),"high fertility shortens actual courtship")
	var uid: int=a.pregnancy.child.id
	check(pop.set_breeding(1,false) and a.pregnancy.child.id==uid and pop.pending_count()==3,"disable does not cancel pregnancy")
	pop.step(float(a.pregnancy.remaining)+.01)
	var index: int=pop.index_of(uid)
	check(index>=0 and pop.births==1 and pop.pending_count()==3,"real birth with reserved capacity")
	var kid: Dictionary=pop.records[index]
	check(pop.family(uid).parents==[1,2] and pop.related(kid,a),"family parent links")
	check(pop.conservation_status("capybara")[0] and pop.claim("capybara",0),"actual birth conservation award")
	var points: int=p.research.conservation
	check(not pop.claim("capybara",0) and p.research.conservation==points,"no repeat award")
	check(not pop.claim("capybara",4),"plan completion locked until tasks claimed")
	var grand: Dictionary=pop.offspring(kid,b)
	pop.archive(kid,"出售")
	pop.archive(grand,"死亡")
	var great: Dictionary=pop.offspring(grand,b)
	check(pop.related(a,great) and pop.related(grand,great),"three-generation archived ancestry")
	check(pop.family(grand.id).grandparents.has(1),"grandparents from archived links")
	var cousin: Dictionary=pop.founder(999,"test","M",4,.5)
	cousin.parents=[a.id]
	check(pop.related(cousin,great),"shared ancestor cousin restriction")
	check(pop.member_text(grand.id).contains("死亡"),"historic status accessible")
	# Parent care comes from actual same-habitat proximity and an on-site keeper visit.
	healthy(p,index)
	p.animals[index].position=p.animals[0].position+Vector3(.5,0,0)
	pop.sample_care()
	check(pop.parent_index(index)==0 and pop.care_stress(index)<0,"young receives real parent care")
	check(pop.dependency(index)>.9,"newborn high dependence")
	healthy(p,0)
	pop.sample_care()
	check(pop.parental_goal(0) and p.brains[0].activity=="parent_care","parent receives real care movement")
	# Use existing sale operation to remove both parents.
	p.cash=10000
	p.market.sale_id=1
	check(p.market.sell() and pop.history[1].status=="出售","market archives sold parent")
	p.market.sale_id=2
	check(p.market.sell() and pop.history[2].status=="出售","second parent leaves")
	index=pop.index_of(uid)
	check(pop.family(uid).parents==[1,2] and pop.lookup(1).genes.size()==5,"sold parents stay in family")
	pop.sample_care()
	check(pop.needs_keeper(index) and pop.care_stress(index)>0,"orphan requires keeper")
	check(p.staff.hire("keeper"),"hire care worker")
	var worker: Dictionary=p.staff.workers[0]
	var jobs: Array=p.staff.job_candidates(worker)
	var nursery: Array=jobs.filter(func(j):return j.kind=="nursery")
	check(nursery.size()==1 and nursery[0].uid==uid,"real nursery task queued by ID")
	p.staff.decide(worker)
	var tended:=false
	for n in 1000:
		p.staff.step(.1)
		if pop.records[index].care>0: tended=true; break
	check(tended and not pop.needs_keeper(index),"keeper arrives and completes care")
	kid=pop.records[index]
	kid.age=pop.profile(kid).adult*.65
	check(pop.dependency(index)<.2,"dependence falls with age")
	kid.age=pop.profile(kid).adult+.2
	check(pop.dependency(index)==0 and pop.parent_index(index)==-1,"adult ends dependence")
	healthy(p,index)
	pop.step(.5)
	check(pop.conservation_status("capybara")[1],"healthy grown offspring evidence")
	check(pop.claim("capybara",1),"healthy next generation reward")
	check(p.research.release(index) and pop.history[uid].status=="野放","actual release archives individual")
	check(pop.conservation_status("capybara")[3] and pop.claim("capybara",3),"wild release conservation mission")
	var m: Node=p.market
	m.open(); m.select_species("capybara")
	var selected_sex: String=m.sex
	var original: Dictionary=pop.candidate("capybara",m.sex)
	m.close(); m.open(); m.select_species("capybara")
	check(pop.candidate("capybara",m.sex).genes==original.genes,"market preview stable across reopen")
	var current_age: float=pop.market_age
	pop.market_age+=pop.MARKET_PERIOD
	check(pop.candidate("capybara",m.sex).genes!=original.genes,"new candidate only on simulated market refresh")
	pop.market_age=current_age
	await process_frame
	await process_frame
	check(m.candidate_label.text.contains("抗病"),"market candidate genetics visible")
	check(m.candidate_label.get_global_rect().end.x<=820 and m.panel.get_global_rect().position.y>=p.ui.get_child(0).get_global_rect().end.y and m.panel.get_global_rect().end.y<=p.ui.get_child(1).get_global_rect().position.y,"market candidate header does not overlap controls")
	check(m.buy(),"buy inspected animal")
	var bought: Dictionary=pop.records[-1]
	check(bought.genes==original.genes and bought.age==original.age and bought.sex==original.sex,"purchased exact candidate attributes")
	check(m.sale_value(0)<pop.profile(bought).price,"sale cannot exceed purchase")
	var next: Dictionary=pop.candidate("capybara",m.sex)
	check(next.genes!=original.genes,"successful purchase advances market slot")
	var st: Dictionary=pop.stats("capybara")
	check(st.count==1 and st.F+st.M==1 and st["成年"]==1,"live population counts")
	m.close()
	p.management.open()
	p.management.choose_tab(5)
	await process_frame
	await process_frame
	check(p.management.panel.get_global_rect().end.x<=820 and p.management.panel.get_global_rect().end.y<=400,"mobile breeding management fits")
	p.management.view_family(1)
	check(p.management.family_uid==1,"archived family selectable")
	p.management.choose_tab(6)
	await process_frame
	check(p.management.listing.size.x<=820,"population stats fit")
	p.management.choose_tab(7)
	await process_frame
	check(p.management.listing.size.x<=820,"conservation fits")
	p.management.close()
	p.persist()
	var snap: Dictionary=pop.snapshot()
	p.queue_free()
	await process_frame
	var q:=new_park(file)
	check(q.population.history.has(1) and q.population.history.has(uid),"archive persists across reload")
	check(q.population.claimed==snap.claimed and not q.population.claim("capybara",0),"claimed reward persistent")
	check(q.population.candidate("capybara",selected_sex).genes==next.genes,"candidate slot persists")
	# direct legacy migration retains exactly three original values, adds neutral defaults.
	var old: Dictionary=q.population.snapshot()
	old.records[0].genes.erase("resistance"); old.records[0].genes.erase("adaptation")
	old.records[0].erase("breeding")
	var original_size: float=old.records[0].genes.size
	check(q.population.restore(old),"old record migration")
	check(q.population.records[0].genes.size==original_size and q.population.records[0].genes.resistance==.5 and q.population.records[0].genes.adaptation==.5,"legacy genes preserved with neutral defaults")
	q.population.records[0].parents=[1,2]
	for n in 600:
		var r: Dictionary=q.population.founder(10000+n,"歷史","F",3,.5)
		q.population.archive(r,"死亡")
	q.population.prune_history()
	check(q.population.history.size()<=q.population.HISTORY_LIMIT,"bounded compact archive")
	check(q.population.history.has(1) and q.population.history.has(2),"pruning protects active three-generation ancestry")
	q.queue_free()
	await process_frame
	DirAccess.remove_absolute(file)
	var z:=new_park(file)
	var zp: RefCounted=z.population
	z.cash=10000
	z.enter_construction()
	var origin:=Vector2i(7,2)
	var corners: Array[Vector2i]=[origin,Vector2i(13,2),Vector2i(13,6),Vector2i(7,6),origin]
	z.build_plan=z.construction.path_preview(Vector2i(6,1),Vector2i(7,1))
	z.apply_construction()
	for i in 4:
		z.build_plan=z.construction.fence_preview(corners[i],corners[i+1])
		z.apply_construction()
	z.build_plan=z.construction.gate_preview(z.construction.edge_center(Vector3i(7,2,0)))
	z.apply_construction()
	z.exit_construction()
	z.enter_habitat()
	z.select_habitat(z.construction.cell_world(origin))
	z.transfer_animal()
	z.choose_habitat_animal(1)
	z.transfer_animal()
	z.exit_habitat()
	z.market.open()
	z.market.select_species("capybara")
	z.market.sex="M"
	z.market.target=origin
	check(z.market.buy(),"third independent bloodline introduced through market")
	z.market.close()
	for i in 3:
		healthy(z,i)
		z.animals[i].position=z.cell_slot(i,Vector2i(8,3))
	z.ecology.invalidate()
	var chosen: int=zp.records[2].id
	check(zp.room(0) and zp.set_preferred(1,chosen),"space for preferred partner")
	zp.step(.5)
	check(zp.records[0].mate==chosen and zp.records[0].pregnancy.is_empty(),"preferred partner selected without immediate conception")
	check(zp.stats("capybara").count==3 and zp.stats("capybara").diversity>=65,"actual diverse mixed-sex group")
	check(not zp.claim("capybara",2),"diversity reward not instantaneous")
	for n in 6: zp.sample_diversity(5.0)
	check(zp.conservation_status("capybara")[2] and zp.claim("capybara",2),"30 second population maintenance award")
	check(not zp.claim("capybara",2),"diversity reward once")
	zp.records[0].court=0.0
	zp.profiles.capybara.mode="egg"
	check(zp.conceive(0,2),"oviparous conception with preferred mate")
	zp.set_breeding(1,false)
	zp.step(float(zp.records[0].pregnancy.remaining)+.01)
	check(zp.eggs.size()==1 and zp.pending_count()==4,"disabled breeding keeps reserved egg")
	zp.step(float(zp.eggs[0].remaining)+.01)
	check(zp.births==1 and zp.eggs.is_empty() and zp.records[-1].parents==[1,chosen],"egg hatches with inherited identity")
	var hatched: int=zp.records[-1].id
	zp.records[-1].age=2.0
	healthy(z,z.animals.size()-1)
	zp.step(.5)
	check(zp.claim("capybara",0) and zp.claim("capybara",1),"other actual conservation milestones")
	check(z.research.release(zp.index_of(hatched)) and zp.claim("capybara",3),"release completes fourth task")
	check(zp.claim("capybara",4) and not zp.claim("capybara",4),"species plan completion once")
	# Actual natural death retains pedigree, not only explicit archive calls.
	zp.records[1].age=100
	var dead: int=zp.records[1].id
	zp.step(.1)
	check(zp.index_of(dead)<0 and zp.history[dead].status=="死亡","natural death archives bloodline")
	# Independent prehistoric plan uses a naturally bred dinosaur, never release.
	while not zp.records.is_empty():
		zp.records[0].pregnancy={}
		z.market.sale_id=zp.records[0].id
		if not z.market.sell(): break
	z.research.dna["raptor"]=100
	z.market.open()
	z.market.select_species("raptor")
	z.market.target=origin
	z.market.sex="F"
	var introduced: bool=z.market.buy()
	z.market.sex="M"
	introduced=introduced and z.market.buy()
	z.market.close()
	check(introduced and zp.records.size()==2,"real prehistoric breeding pair")
	for i in 2:
		healthy(z,i)
		z.animals[i].position=z.cell_slot(i,Vector2i(8,3))
	z.ecology.invalidate()
	check(zp.conceive(0,1),"dinosaur conception respects existing egg lifecycle")
	zp.set_breeding(zp.records[0].id,false)
	zp.step(float(zp.records[0].pregnancy.remaining)+.01)
	zp.step(float(zp.eggs[0].remaining)+.01)
	var di: int=zp.records.size()-1
	zp.records[di].age=3
	healthy(z,di)
	zp.step(.5)
	check(zp.conservation_status("raptor")[0] and zp.conservation_status("raptor")[3],"prehistoric project uses real healthy adult offspring")
	check(not z.research.release(di) and zp.claim("raptor",3),"prehistoric conservation independent of wild release")
	z.queue_free()
	await process_frame
	DirAccess.remove_absolute(file)
	print("PHASE 23 ", "OK" if failures==0 else "FAILED "+str(failures))
	quit(failures)
