extends SceneTree
var failures:=0
const GUESTS=preload("res://ParkGuests.gd")
func check(ok: bool,label: String):
	print("PASS " if ok else "FAIL ",label)
	if not ok: failures+=1
func _initialize():
	call_deferred("run")
func make(file: String) -> Node:
	var p: Node=load("res://Park.tscn").instantiate()
	p.save_path=file
	root.add_child(p)
	p.set_process(false)
	p.set_speed(0)
	return p
func run():
	root.size=Vector2i(820,400)
	var file: String="user://phase19-progress.cfg"
	if OS.get_environment("XDG_DATA_HOME").is_empty() or FileAccess.file_exists(file):
		quit(1)
		return
	var p:=make(file)
	var progress: Node=p.progress
	check(progress.goals().size()==16,"sixteen goals across four stages")
	check(progress.completed.is_empty() and progress.claimed.is_empty(),"fresh park no automatic awards")
	p.cash=1000
	check(not progress.claim("feed") and not progress.claim("invalid"),"invalid and unfinished claims rejected")
	p.choose(0)
	p.build()
	check(progress.completed.has("feeder") and p.cash==940,"building completes goal without automatically paying")
	check(progress.claim("feeder") and p.cash==975,"one-time feeder subsidy")
	check(not progress.claim("feeder") and p.cash==975,"repeat claim cannot duplicate funds")
	p.feed()
	check(progress.completed.has("feed") and p.cash==963,"actual feeding spend unlocks supply goal")
	check(progress.claim("feed") and p.cash==983,"feed reward")
	check(p.economy.grants==55 and p.economy.daily().grants==55,"subsidies included in cash ledger")
	check(p.ledger[2]==60 and p.ledger[3]==12,"construction and feed accounting intact")
	for i in p.animals.size():
		p.hunger[i]=100.0
		p.welfare.individuals[i]={"water":100.0,"energy":100.0,"health":100.0,"stress":0.0}
	check(progress.good_welfare(),"healthy starter habitat")
	progress.step(10.0)
	check(progress.welfare_time==10.0 and not progress.completed.has("welfare"),"welfare milestone requires sustained time")
	p.welfare.individuals[0].health=0.0
	progress.step(1.0)
	check(progress.welfare_time==0,"bad health resets streak")
	p.welfare.individuals[0].health=100.0
	progress.step(20.0)
	check(progress.completed.has("welfare"),"twenty healthy simulated seconds")
	p.welfare.individuals[0].health=0.0
	progress.step(1.0)
	check(progress.completed.has("welfare"),"completed milestone retained")
	p.welfare.individuals[0].health=100.0
	p.arrival=10000.0
	var view_world: Vector3=p.construction.cell_world(GUESTS.VIEW)
	p.animals[0].position=view_world+Vector3(0,0,-2)
	p.animals[1].position=view_world+Vector3(1,0,-2)
	p.guests.refresh_views()
	for i in 3:
		var g: Dictionary=p.guests.spawn(false)
		g.node.position=view_world
		g.destination=GUESTS.VIEW
		g.state="view"
		g.view_key="starter"
		g.satisfaction=90.0
		p.guests.step(.6)
		check(g.observed.is_empty(),"observation not yet long enough")
		p.guests.step(.7)
		check(g.observed.size()==1 and g.paid,"real sustained sight records and pays")
		p.guests.step(1.0)
		check(g.observed.size()==1,"same observation not counted twice")
		g.state="exit"
		g.path=[]
		p.guests.step(.05)
	check(p.guests.sightings==3 and progress.evaluate().sight==3 and progress.completed.has("sight"),"actual sightings unlock goal")
	check(p.guests.departed==3 and p.guests.satisfied_departures==3,"actual satisfied departures")
	var unhappy: Dictionary=p.guests.spawn(false)
	unhappy.state="exit"
	unhappy.needs=[20.0,30.0,80.0,80.0]
	unhappy.satisfaction=40.0
	unhappy.abandons=1
	for dt in 30:p.guests.step(.05)
	var report: Dictionary=p.guests.feedback()
	check(report.sample==4 and report.seen==3 and report.happy==3,"real mixed feedback")
	check(report.low.food==1 and report.low.drink==1 and report.wait==1,"unmet needs and abandoned queue identified")
	check(progress.feedback_text().contains("未成功觀賞 1"),"feedback shows unsuccessful sightseeing")
	for i in 25:
		var g: Dictionary=p.guests.spawn(false)
		g.state="exit"
		g.satisfaction=80.0
		for dt in 30:p.guests.step(.05)
	check(p.guests.reports.size()==24,"bounded rolling feedback history")
	check(progress.evaluate().depart==29 and progress.completed.has("depart") and progress.completed.has("happy"),"departure and satisfaction goals")
	check(p.guests.preference({"id":3})=="恐龍迷" and p.guests.preference({"id":4})=="動物迷","distinct guest preferences")
	p.economy.start()
	p.cash+=90
	p.economy.grants+=90
	p.economy.step(120.0)
	check(p.economy.history[0].net==90 and p.economy.history[0].grants==90,"grant-only cash-flow day")
	progress.evaluate()
	check(not progress.completed.has("profit"),"grant-only day never unlocks profit reward")
	var paid: Dictionary=p.guests.spawn(true)
	check(not paid.is_empty(),"real paying visitor")
	p.economy.step(120.0)
	progress.evaluate()
	check(progress.completed.has("profit"),"operating income positive day unlocks profit")
	paid.state="exit"
	p.guests.step(.05)
	p.cash=10000
	p.market.open()
	p.market.select_species("raptor")
	check(p.market.quick_build() and p.market.buy(),"real raptor acquisition and connected habitat")
	p.market.close()
	var metrics: Dictionary=progress.evaluate()
	check(metrics.habitat>=1 and progress.completed.has("habitat"),"connected gated enclosure")
	check(metrics.species2>=2 and progress.completed.has("species2"),"distinct viewable species")
	check(metrics.dino>=1 and progress.completed.has("dino"),"viewable dinosaur goal")
	check(p.staff.hire(),"hire staff")
	check(progress.evaluate().staff>=1 and progress.completed.has("staff"),"staff goal")
	var built: Array=[]
	for kind in ["food","drink"]:
		for c in p.guests.reachable:
			var ok:=false
			for d: Vector2i in GUESTS.DIRS:
				var spot: Vector2i=c+d
				if p.guests.build(spot,kind):
					built.append(spot)
					ok=true
					break
			if ok: break
	check(built.size()==2 and progress.evaluate().service>=2 and progress.completed.has("service"),"two distinct built services")
	if built.size()==2:
		var g: Dictionary=p.guests.spawn(false)
		g.target=built[0]
		g.destination=p.guests.access(g.target)[0]
		g.node.position=p.construction.cell_world(g.destination)
		g.needs[0]=10.0
		g.budget=50
		check(p.guests.consume(g) and g.services==1 and p.guests.service_visits==1,"successful paid service counted")
		check(not p.guests.consume(g) and p.guests.service_visits==1,"unneeded repeat service not counted")
	p.set_speed(3)
	progress.open()
	await process_frame
	check(progress.panel.visible and p.clock.speed==0 and p.guide.modal=="progress","goals modal pauses park")
	check(progress.panel.get_rect().end.x<=820 and progress.panel.get_rect().end.y<=400,"goal panel fits mobile landscape")
	check(progress.claim_buttons[0].disabled,"claimed goal disabled in UI")
	progress.select_page(4)
	await process_frame
	check(progress.feedback_box.visible and not progress.rows.visible and progress.feedback_label.text.contains("平均滿意度"),"visitor report tab")
	check(progress.panel.get_rect().end.y<=400,"report fits mobile landscape")
	progress.close()
	check(not progress.panel.visible and p.clock.speed==3 and p.guide.modal.is_empty(),"close restores previous speed")
	p.set_speed(0)
	p.persist()
	var cash: int=p.cash
	var grants: int=p.economy.grants
	var claimed: int=progress.claimed.size()
	var completed: int=progress.completed.size()
	var sightings: int=p.guests.sightings
	await process_frame
	p.free()
	p=make(file)
	progress=p.progress
	check(p.cash==cash and p.economy.grants==grants,"cash and grants persist")
	check(progress.claimed.size()==claimed and progress.completed.size()==completed,"goals persist")
	check(not progress.claim("feeder") and p.cash==cash,"reload prevents repeat grant")
	check(p.guests.sightings==sightings and p.guests.reports.size()==24 and p.guests.service_visits==1,"guest metrics persist")
	p.sandbox=true
	check(progress.claim("sight") and p.cash==cash and p.economy.grants==grants,"sandbox tracks claim without grant")
	await process_frame
	p.free()
	var old: ConfigFile=ConfigFile.new()
	old.set_value("park","ledger",[0,27,0,0])
	old.set_value("park","cash",500)
	old.save("user://phase19-legacy.cfg")
	p=make("user://phase19-legacy.cfg")
	check(p.guests.sightings==3 and p.guests.reports.is_empty(),"legacy donation evidence without invented reports")
	check(p.progress.completed.has("sight") and p.economy.grants==0 and p.cash==500,"legacy goal eligible without automatic cash")
	await process_frame
	p.free()
	await process_frame
	quit(1 if failures else 0)
