extends SceneTree
const PARK=preload("res://Park.gd")
const CHALLENGE=preload("res://ParkChallenge.gd")
var failures:=0
var p:Node
func check(ok:bool,label:String):
	print("PASS " if ok else "FAIL ",label)
	if not ok:failures+=1
func _initialize():call_deferred("run")
func fresh(key:String):
	if is_instance_valid(p):
		p.queue_free()
		await process_frame
	PARK.session_challenge=key
	p=load("res://Park.tscn").instantiate()
	root.add_child(p)
	p.set_process(false)
	if p.guide.modal=="help":p.guide.dismiss()
func run():
	if OS.get_environment("XDG_DATA_HOME").is_empty() or FileAccess.file_exists(PARK.SAVE):
		push_error("isolated fresh XDG_DATA_HOME required");quit(1);return
	root.size=Vector2i(820,400)
	await fresh("")
	p.cash=123
	p.persist()
	check(p.challenge.id.is_empty(),"normal mode unchanged")
	p.ux.open_category("manage")
	await process_frame
	check(p.guide.find_button(p.ui,"挑戰模式")!=null,"management entry wired")
	p.set_speed(2)
	p.challenge.open()
	check(p.guide.modal=="challenge" and p.clock.speed==0 and p.challenge.panel.visible,"challenge modal pauses")
	p.challenge.close()
	check(p.clock.speed==2 and p.guide.modal.is_empty(),"modal returns previous speed")
	for key in CHALLENGE.SCENARIOS:
		await fresh(key)
		check(p.save_path==CHALLENGE.path(key) and p.cash==CHALLENGE.SCENARIOS[key].cash and not p.sandbox,"independent scenario "+key)
		check(p.guide.tutorial.status=="not_started" and p.economy.grants==0,"no tutorial subsidy "+key)
		p.challenge.step(15)
		p.cash+=17
		p.persist()
		await fresh(key)
		check(p.challenge.seconds==15 and p.cash==CHALLENGE.SCENARIOS[key].cash+17,"resume timer and cash "+key)
		p.challenge.open()
		for extent in [Vector2i(390,844),Vector2i(844,390),Vector2i(820,400),Vector2i(1280,720)]:
			root.size=extent
			await process_frame
			await process_frame
			check(p.challenge.panel.get_global_rect().end.x<=extent.x and p.challenge.panel.get_global_rect().end.y<=extent.y,"responsive "+key+" "+str(extent))
		p.challenge.close()
		p.challenge.step(CHALLENGE.SCENARIOS[key].limit)
		check(p.challenge.status=="lost" and p.challenge.medal==0,"deadline cannot award unachieved goals "+key)
		p.challenge.step(100)
		check(p.challenge.seconds==CHALLENGE.SCENARIOS[key].limit,"finished timer frozen "+key)
		await fresh(key)
		check(p.challenge.status=="lost","deadline saved "+key)
	# Exercise the real starter operations and simulation in a fresh care scenario.
	DirAccess.remove_absolute(CHALLENGE.path("care"))
	await fresh("care")
	p.choose(0)
	p.build()
	p.feed()
	p.hire_staff()
	check(p.site==0 and p.stock==3 and p.staff.workers.size()==1,"actual build, feed and hire in challenge")
	for i in 2400:
		if p.stock<3 and p.cash>=12:p.feed()
		p.simulate(.1)
		if p.challenge.status!="running":break
	check(p.guests.sightings>0 and p.challenge.seconds>0,"real visitor and challenge simulation")
	check(p.challenge.status=="won" and p.challenge.medal==3,"care scenario earns gold through actual simulation")
	var stamp:float=p.challenge.seconds
	await fresh("care")
	check(p.challenge.status=="won" and p.challenge.medal==3 and p.challenge.seconds==stamp,"medal persisted without repeat")
	DirAccess.remove_absolute(CHALLENGE.path("finance"))
	await fresh("finance")
	p.choose(0);p.build();p.feed();p.hire_staff()
	for i in 6000:
		if p.stock<3 and p.cash>=12:p.feed()
		p.simulate(.1)
		if p.challenge.status!="running":break
	check(p.challenge.status=="won" and p.challenge.metrics().profit_days>=2,"finance through real paid admissions and accounting")
	DirAccess.remove_absolute(CHALLENGE.path("visitor"))
	await fresh("visitor")
	p.choose(0);p.build();p.feed()
	p.market.open();p.market.select_species("fox")
	check(p.market.quick_build() and p.market.buy(),"visitor scenario genuine second habitat and animal")
	var fox_cell:Vector2i=p.market.target
	p.market.close()
	var built:=0
	for kind in ["food","drink","toilet","bench"]:
		var found:=false
		for c in p.guests.reachable:
			for d in p.guests.DIRS:
				if p.guests.build(c+d,kind):
					found=true;built+=1;break
			if found:break
	check(built==4,"real visitor services constructed")
	p.hire_staff()
	p.enter_habitat()
	p.select_habitat(p.construction.cell_world(fox_cell))
	for i in 7200:
		if p.stock<3 and p.cash>=12:p.feed()
		if i%100==0:
			var meat:=0
			for v in p.habitat_meat.values():meat+=int(v)
			if meat<3:p.feed_habitat("meat")
		p.simulate(.1)
		if p.challenge.status!="running":break
	print("VISITOR RESULT ",p.challenge.status," ",p.challenge.metrics()," ",p.challenge.seconds," ",p.challenge.safe_park())
	check(p.challenge.status=="won","visitor scenario achieved through actual visitor simulation")
	await fresh("")
	check(p.cash==123 and p.save_path==PARK.SAVE,"original balance untouched")
	PARK.session_sandbox=true
	await fresh("")
	check(p.sandbox and p.save_path==PARK.SANDBOX_SAVE,"sandbox distinct")
	PARK.session_sandbox=false
	current_scene=p
	check(p.change_challenge("care"),"real save and scene transition accepted")
	await process_frame
	await process_frame
	p=current_scene
	p.set_process(false)
	check(p.challenge.id=="care" and p.challenge.status=="won","real scene reload resumes completed challenge")
	p.switch_mode()
	await process_frame
	await process_frame
	p=current_scene
	p.set_process(false)
	check(p.sandbox and p.save_path==PARK.SANDBOX_SAVE,"research mode switch from challenge to sandbox")
	check(p.change_challenge("finance"),"sandbox can switch to challenge")
	await process_frame
	await process_frame
	p=current_scene
	p.set_process(false)
	check(p.challenge.id=="finance" and p.challenge.status=="won","sandbox to challenge scene reload")
	check(p.change_challenge(""),"return to normal mode")
	await process_frame
	await process_frame
	p=current_scene
	p.set_process(false)
	print("NORMAL RETURN ",p.save_path," ",p.cash," ledger ",p.ledger)
	check(p.save_path==PARK.SAVE and p.cash==123+p.ledger[0],"real scene reload preserves original park plus actual admissions")
	p.queue_free()
	await process_frame
	quit(failures)
