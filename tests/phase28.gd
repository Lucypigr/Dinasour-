extends SceneTree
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
func frames():
	for i in 4:await process_frame
func contained(r:Rect2,extent:Vector2i)->bool:
	return r.position.x>=-1 and r.position.y>=-1 and r.end.x<=extent.x+1 and r.end.y<=extent.y+1
func run():
	var file:="user://phase28-test.cfg"
	await fresh(file)
	var e=p.economy
	var initial:int=p.cash
	var g:Dictionary=p.guests.spawn()
	check(not g.is_empty() and p.cash==initial+4,"real ticket recorded once")
	var cell:=Vector2i(-5,2)
	check(p.guests.build(cell,"food"),"build food facility")
	g.target=cell
	g.destination=Vector2i(-5,1)
	g.node.position=p.construction.cell_world(g.destination)
	g.needs=[10.,100.,100.,100.]
	g.path=[]
	g.budget=30
	check(p.guests.consume(g),"real guest consumes")
	check(not p.guests.consume(g),"no double charge")
	check(e.daily().food_sales==6 and e.daily().shops==6 and e.daily().goods==2,"food breakdown not duplicated")
	check(e.facility_report(cell).served==1 and e.facility_report(cell).revenue==6 and e.facility_report(cell).goods==2,"actual facility revenue and expense")
	check(e.daily().net==p.cash-initial,"cash difference reconciles")
	check(e.daily().operating_profit==8 and e.daily().investment==45,"operating profit excludes construction")
	var original:int=p.cash
	check(e.borrow(0),"small loan available")
	check(p.cash==original+150 and e.outstanding()==162,"loan cash and fixed interest")
	check(e.daily().operating_profit==8 and e.daily().financing==150,"loan not revenue")
	check(not e.borrow(0) and not e.borrow(1),"one active loan")
	check(e.daily().net==p.cash-initial,"loan cash flow reconciles")
	e.step(120)
	check(e.outstanding()==108 and e.history[0].principal==50 and e.history[0].interest==4,"first installment exact")
	check(e.history[0].net==p.cash-initial,"closed day cash reconciles")
	p.cash=0
	e.step(120)
	check(e.arrears()==54 and e.outstanding()==108,"unfunded installment recorded once")
	p.persist()
	await fresh(file,false)
	e=p.economy
	check(e.outstanding()==108 and e.arrears()==54 and p.cash==0,"arrears survive save reload")
	p.cash=20
	check(e.pay_overdue() and e.outstanding()==88 and e.arrears()==34 and p.cash==0,"partial arrears payment")
	check(not e.pay_overdue(),"no double debit without cash")
	p.cash=100
	check(e.repay_early() and p.cash==12 and e.outstanding()==0,"early settlement uses actual outstanding")
	check(not e.borrow(0),"loan cooldown")
	check(e.daily().principal+e.daily().interest==108,"late and early actual payments reconcile")
	await fresh(file)
	e=p.economy
	check(not e.eligible(1) and not e.eligible(2),"larger loan needs operating income")
	p.cash=500
	check(e.configure_budget("care",0,true) and e.allows("care",12),"essential care never hard blocked")
	check(e.configure_budget("staff",0,true) and e.allows("staff",30),"essential staff never hard blocked")
	check(e.configure_budget("research",0,true) and not p.research.charge(10),"optional research hard limit")
	check(e.configure_budget("build",0,true) and not p.guests.build(cell,"food"),"optional commercial construction blocked")
	check(e.configure_budget("marketing",0,true) and not e.start_campaign(0),"marketing budget blocks debit")
	e.configure_budget("marketing",100,true)
	p.guests.attraction=80
	check(e.start_campaign(0) and e.daily().marketing==24,"paid marketing campaign")
	check(e.arrival_factor()<1 and e.arrival_factor()>=.75,"bounded actual arrival effect")
	check(e.visitor_type(1)==2,"target profile changes")
	check(not e.start_campaign(1),"campaign stacking prohibited")
	e.step(120)
	check(e.campaign.is_empty() and e.cooldowns.get(0,0)>0 and not e.start_campaign(0),"campaign expiry and cooldown")
	e.step(120)
	check(e.start_campaign(0),"campaign can restart after cooldown and budget reset")
	check(e.accept_contract(1) and e.accept_contract(3) and not e.accept_contract(0),"two active sponsor contracts")
	check(not e.accept_contract(1),"contract cannot be accepted twice")
	e.step(120*5)
	check(e.contracts[1].state=="expired" and e.contracts[3].state=="expired" and e.extras.sponsor==0,"unmet contracts expire without funds")
	await fresh(file)
	e=p.economy
	p.cash=500
	# Real facilities plus guest score computation; select the education/visitor contract that uses these values.
	check(e.accept_contract(3),"species contract accepted")
	check(not e.contract_condition(3),"starter species insufficient")
	p.guests.scores[3]=80.0
	p.guests.scores[4]=80.0
	p.guests.departed=5
	check(e.accept_contract(5),"visitor contract accepted")
	var before:int=p.cash
	e.settle_contracts()
	check(e.contracts[5].state=="paid" and p.cash==before+85,"qualifying recorded visitor metrics earn sponsor once")
	e.settle_contracts()
	check(p.cash==before+85 and not e.accept_contract(5) and e.daily().sponsor==85,"no repeat sponsor")
	check(e.daily().operating_income==0 and e.daily().one_time==85,"sponsor not operating profit")
	p.persist()
	await fresh(file,false)
	e=p.economy
	check(e.contracts[5].state=="paid" and e.extras.sponsor==85 and not e.accept_contract(5),"sponsor ledger persists")
	var snapshot:Dictionary=e.snapshot()
	snapshot.erase("finance")
	e.restore(snapshot)
	check(e.loan.is_empty() and e.contracts.is_empty() and e.facility_stats.is_empty(),"legacy finance fields empty")
	check(e.price("souvenir")==8,"legacy souvenir default")
	p.cash=0
	check(e.health()==3,"no funds financial crisis")
	p.cash=500
	check(e.health()==0,"recovery after replenishment")
	p.sandbox=true
	e.configure_budget("build",0,true)
	check(e.health()==0 and e.allows("build",100) and not e.borrow(0),"sandbox protections")
	p.sandbox=false
	await fresh(file)
	e=p.economy
	p.cash=1000
	var ref_cash:int=p.cash
	check(p.crisis.build_clinic(),"clinic built normally")
	check(e.daily().clinic_build==80 and e.daily().investment==80,"clinic capital expense not operating")
	check(p.crisis.infect(0) and p.crisis.treat(0),"actual illness treatment")
	check(e.daily().treatment==18 and e.daily().operating_expense==18,"treatment separately classified")
	check(e.daily().net==p.cash-ref_cash,"clinic and treatment reconcile")
	for i in 20:
		if not p.guests.spawn().is_empty():pass
	check(e.eligible(1) and not e.eligible(2),"medium loan eligibility from actual admissions")
	check(e.borrow(1) and e.outstanding()==385,"medium terms")
	e.step(120*5)
	check(e.outstanding()==0 and e.extras.principal==350 and e.extras.interest==35,"medium repaid exact total")
	await fresh(file)
	e=p.economy
	p.cash=1000
	e.change("ticket",8)
	p.guests.attraction=100
	for i in 20:p.guests.spawn()
	check(e.eligible(2),"large loan eligible after real higher revenue")
	check(e.borrow(2) and e.outstanding()==791,"large loan terms")
	e.step(120*7)
	check(e.outstanding()==0 and e.extras.principal==700 and e.extras.interest==91,"large repayment exact")
	await fresh(file)
	e=p.economy
	p.cash=1000
	var guest:Dictionary=p.guests.spawn()
	var shop:=Vector2i(-5,2)
	check(p.guests.build(shop,"drink"),"drink service built")
	guest.budget=50
	guest.target=shop;guest.destination=Vector2i(-5,1);guest.path=[];guest.node.position=p.construction.cell_world(guest.destination)
	guest.needs=[100.,10.,100.,100.]
	check(p.guests.consume(guest) and e.daily().drink_sales==4,"drink income only after actual service")
	check(p.guests.remove(shop) and e.facility_stats.is_empty(),"removed facility does not transfer historic revenue")
	check(p.guests.build(shop,"souvenir"),"souvenir service built")
	check(e.change("souvenir",1) and p.guests.consume(guest) and e.daily().souvenir_sales==9,"adjusted souvenir actual transaction")
	check(not p.guests.consume(guest),"souvenir cannot repeat")
	check(guest.experience.spend==17,"actual ticket, drink, souvenir prices in guest record")
	e.configure_budget("care",0,true)
	p.site=0
	var old_stock:int=p.stock
	p.feed()
	check(p.stock==old_stock+3 and e.daily().feed==12,"actual feeding despite budget")
	for extent in [Vector2i(390,844),Vector2i(844,390),Vector2i(820,400),Vector2i(1280,720)]:
		root.size=extent
		await frames()
		p.finance.open()
		for level in 3:
			p.ux.set_scale(level)
			for i in 6:
				p.finance.choose_tab(i)
				await frames()
				check(contained(p.finance.panel.get_global_rect(),extent) and contained(p.finance.scroll.get_global_rect(),extent),"finance tab %d scale %d size %s"%[i,level,extent])
		p.finance.close()
		check(p.guide.modal.is_empty(),"finance modal closes "+str(extent))
	p.ux.set_scale(0)
	await fresh(file)
	e=p.economy
	p.set_speed(0)
	p.clock.advance(10.,p.simulate)
	check(e.day_time==0,"pause prevents financial time")
	# Actual simulation with baseline pricing, then a very high entry price.
	p.set_speed(1)
	var c0:int=p.cash
	for i in 1200:p.clock.advance(.1,p.simulate)
	check(e.day>=2 and e.history.size()>=1,"starter simulated full settlement period")
	check(p.cash-c0==e.daily().net+e.history[0].net,"starter actual ledger matches cash")
	var guests_before:int=e.attempts
	var refused_before:int=e.refused
	e.change("ticket",100)
	p.set_speed(3)
	for i in 400:p.clock.advance(.1,p.simulate)
	check(e.attempts>guests_before and e.refused-refused_before==e.attempts-guests_before,"high price actually refuses guests at triple speed")
	check(e.history.size()>=2 and e.history.size()<=7,"bounded history and speed")
	await fresh(file)
	e=p.economy
	var expansion_cash:int=p.cash
	check(p.guests.build(Vector2i(-5,2),"food") and p.staff.hire(),"normal expansion through real construction and hiring")
	p.set_speed(3)
	for i in 800:p.clock.advance(.1,p.simulate)
	var cash_net:int=e.daily().net
	for report in e.history:cash_net+=report.net
	check(p.cash-expansion_cash==cash_net,"expanded park multi-period cash reconciliation")
	check(e.history.size()>=2,"expanded park survives multiple periods")
	print("BALANCE expansion cash ", p.cash, " operating ", e.history.map(func(r):return r.operating_profit))
	e.change("ticket",100)
	# Build beyond means and service debt only from actual cash.
	check(e.borrow(0),"struggling park can use small bridge loan")
	var costly:=Vector2i(-4,2)
	check(p.guests.build(costly,"restaurant"),"costly commercial expansion")
	p.set_speed(3)
	for i in 1600:p.clock.advance(.1,p.simulate)
	check(e.refused>0 and e.history.size()>=6 and e.history.size()<=7,"poor pricing long-run refusal and bounded reporting")
	print("BALANCE stressed cash ",p.cash," arrears ",e.arrears()," health ",e.health())
	p.queue_free()
	await process_frame
	DirAccess.remove_absolute(file)
	print("Phase 28 failures: ",failures)
	quit(1 if failures else 0)
