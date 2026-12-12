extends SceneTree
var failures:=0
func check(ok: bool,label: String):
	print("PASS " if ok else "FAIL ",label)
	if not ok: failures+=1
func _initialize():
	call_deferred("run")
func run():
	var file:="user://phase08-test.cfg"
	DirAccess.remove_absolute(file)
	var park: Node=load("res://Park.tscn").instantiate()
	park.save_path=file
	root.add_child(park)
	park.set_process(false)
	park.set_speed(0)
	var econ: RefCounted=park.economy
	var sim: Node=park.guests
	check(econ.price("ticket")==4 and econ.price("food")==6 and econ.price("drink")==4,"legacy prices default")
	check(econ.daily().income==0 and econ.day==1,"initial daily report empty")
	park.show_book()
	root.size=Vector2i(820,400)
	await process_frame
	await process_frame
	var top: Control=park.ui.get_child(0)
	var bottom: Control=park.ui.get_child(1)
	check(top.get_global_rect().end.x<=820 and bottom.get_global_rect().end.x<=820 and top.get_global_rect().end.y<bottom.get_global_rect().position.y,"account HUD fits 820x400")
	check(park.banner.text.contains("淨利") and park.buttons.get_child_count()==7,"financial report and pricing buttons")
	park.adjust_price(100)
	check(econ.price("ticket")==24,"price upper bound")
	var cash_before: int=park.cash
	check(sim.spawn().is_empty() and park.cash==cash_before and sim.park.visitors.is_empty(),"unacceptably high entry price refuses without charging")
	check(econ.attempts==1 and econ.refused==1,"refusal recorded")
	park.adjust_price(-100)
	check(econ.price("ticket")==0,"price lower bound")
	var g: Dictionary=sim.spawn()
	check(not g.is_empty() and park.cash==cash_before and park.ledger[0]==0,"free admission")
	econ.change("ticket",8)
	sim.attraction=100
	var prior: int=park.cash
	var g2: Dictionary=sim.spawn()
	check(not g2.is_empty() and park.cash==prior+8 and park.ledger[0]==8,"current ticket price charged once")
	check(g2.budget==16+g2.id%5*3-4 and g2.satisfaction<70,"expensive admission reduces discretionary budget and value satisfaction")
	park.show_book()
	check(not park.account and park.buttons.get_child_count()>7,"return to normal controls")
	# Add a shop using the real build flow; sales require reaching a road service cell.
	var cell:=Vector2i(-5,2)
	check(sim.build(cell,"food"),"build food service")
	check(econ.daily().construction==45,"construction category captured")
	g.needs=[10.0,100.0,100.0,100.0]
	g.budget=20
	g.target=cell
	g.destination=Vector2i(-5,1)
	g.path=[g.destination]
	check(not sim.consume(g),"no remote purchase")
	g.path=[]
	g.node.position=park.construction.cell_world(g.destination)
	econ.change("food",12)
	check(not sim.consume(g) and g.budget==20,"expensive food rejected")
	econ.change("food",-12)
	var previous: int=park.cash
	check(sim.consume(g) and sim.shop_income==6 and econ.goods_cost==2 and park.cash==previous+4 and g.budget==14,"retail sale and cost atomic")
	check(not sim.consume(g) and econ.goods_cost==2,"no repeated already-satisfied purchase")
	g.needs[0]=10.0
	g.budget=0
	check(not sim.consume(g),"budget constraint")
	econ.change("food",-6)
	park.cash=1
	check(not sim.consume(g) and park.cash==1 and econ.goods_cost==2,"free goods require park cash")
	park.cash=2
	check(sim.consume(g) and park.cash==0 and econ.goods_cost==4,"free food still pays wholesale")
	econ.change("food",6)
	# Real employee transactions contribute to categories, not duplicate deductions.
	park.cash=100
	check(park.staff.hire(),"hire employee")
	check(econ.daily().wages==30 and park.cash==70,"hire costs appear in report")
	check(park.staff.build("prep"),"build prep room")
	check(econ.upkeep_rate()==6,"operating rate covers shop and staff room")
	var report: Dictionary=econ.daily()
	check(report.income==14 and report.expense==124 and report.net==-110,"cash-basis categories reconcile")
	park.set_speed(0)
	park.clock.advance(1.0,park.simulate)
	check(econ.day_time==0.0 and econ.accrued==0.0,"pause prevents upkeep accrual")
	econ.step(60.0)
	check(is_equal_approx(econ.accrued,3.0) and econ.day==1,"prorated maintenance accrues")
	park.cash=2
	econ.step(60.0)
	check(econ.day==2 and econ.history.size()==1 and econ.upkeep_paid==2 and econ.upkeep_debt==4 and park.cash==0,"day closes and unaffordable expense becomes debt")
	var yesterday: Dictionary=econ.history[0]
	check(yesterday.upkeep==2 and yesterday.expense==126 and yesterday.net==-112 and yesterday.debt==4,"closed report includes partial payment and debt")
	check(econ.daily().income==0 and econ.daily().expense==0,"next day baseline resets")
	park.cash=5
	econ.step(1.0)
	check(park.cash==1 and econ.upkeep_debt==0 and econ.daily().upkeep==4,"arrears settle once when cash available")
	econ.step(1.0)
	check(park.cash==1 and econ.daily().upkeep==4,"no duplicate arrears")
	park.show_book()
	park.cycle_report()
	check(park.banner.text.contains("第 1 日") and park.banner.text.contains("結算"),"historical report selection")
	park.show_book()
	econ.change("drink",2)
	park.persist()
	var saved_cash: int=park.cash
	var saved_time: float=econ.day_time
	var saved_accrued: float=econ.accrued
	park.queue_free()
	await process_frame
	park=load("res://Park.tscn").instantiate()
	park.save_path=file
	root.add_child(park)
	park.set_process(false)
	econ=park.economy
	check(econ.price("ticket")==8 and econ.price("drink")==6,"prices persisted")
	check(econ.day==2 and is_equal_approx(econ.day_time,saved_time) and is_equal_approx(econ.accrued,saved_accrued),"day clock and accrued costs restored")
	check(econ.history[0].net==-112 and econ.daily().upkeep==4 and park.cash==saved_cash,"report and cash restore without charging again")
	check(econ.attempts==3 and econ.refused==1 and econ.goods_cost==4,"admission and goods counters restored")
	econ.step(120.0*10)
	check(econ.history.size()==7 and econ.day==12,"bounded history on multiple day turnover")
	park.queue_free()
	await process_frame
	# Migration starts a new report without pretending the old lifetime money was today's.
	var old:=ConfigFile.new()
	old.set_value("park","cash",777)
	old.set_value("park","ledger",[80,90,45,12])
	old.set_value("park","elapsed",999.0)
	old.save(file)
	park=load("res://Park.tscn").instantiate()
	park.save_path=file
	root.add_child(park)
	park.set_process(false)
	econ=park.economy
	check(park.cash==777 and park.ledger==[80,90,45,12] and econ.daily().income==0 and econ.daily().expense==0,"legacy balances unchanged and past income not counted today")
	check(econ.day==1 and econ.price("ticket")==4,"migration starts first financial day")
	# Advance the actual entire park using 3x game time and reconcile all cash movement.
	var opening: int=park.cash
	check(park.guests.build(Vector2i(-5,2),"food"),"working park opens service")
	park.set_speed(3)
	for i in 400:
		park.clock.advance(0.1,park.simulate)
	check(econ.day==2 and econ.history.size()==1 and econ.history[0].tickets>0,"real 3x simulation advances day and earns admissions")
	check(park.cash==opening+econ.history[0].net,"real full-day cash agrees with report")
	check(econ.history[0].upkeep==4 and econ.daily().expense==0,"one operating bill on real day rollover")
	park.queue_free()
	await process_frame
	DirAccess.remove_absolute(file)
	print("Phase 08: %d failures" % failures)
	quit(0 if failures==0 else 1)
