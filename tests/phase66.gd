extends SceneTree
var failures:=0
func _initialize():call_deferred("run")
func check(ok:bool,label:String):
	print("PASS " if ok else "FAIL ",label)
	if not ok:failures+=1

func start()->Node:
	var p:Node=load("res://Park.tscn").instantiate()
	p.save_path="user://phase66.cfg"
	root.add_child(p)
	p.set_process(false)
	return p

func run():
	seed(66)
	var p:=start()
	p.guide.tutorial.start(true)
	p.guide.dismiss()
	p.cash=1200
	p.choose(0);p.build();p.feed()
	p.crisis.build_clinic()
	check(p.crisis.infect(0) and p.crisis.treat(0),"dispatch from operating clinic")
	var uid:int=p.crisis.id_at(0)
	var origin:Vector3=p.animals[0].position
	var doctor:Node3D=p.crisis.medics[uid]
	var entry:=doctor.position
	var balance:int=p.cash
	check(not p.crisis.treat(0) and p.cash==balance,"duplicate call cannot double charge")
	var stationary:=true
	for i in 90:
		p.simulate(.1)
		stationary=stationary and p.animals[0].position.distance_to(origin)<.02 and p.eating[0]==0 and p.players[0].current_animation not in ["walk","run","eat"]
		if i==9:check(doctor.position.distance_to(entry)>1. and doctor.position.distance_to(origin)>.85,"doctor approaches from outside without snapping")
	check(stationary,"patient pauses movement and feeding during treatment")
	check(doctor.position.distance_to(origin)>.84 and doctor.position.distance_to(origin)<1.65 and doctor.get_meta("working",false),"at patient's side in articulated care pose")
	var contact:float=p.crisis.visits[uid].contact
	var point:=doctor.position
	p.persist();p.queue_free();await process_frame
	p=start()
	check(p.crisis.medics[uid].position.distance_to(point)<.02 and absf(p.crisis.visits[uid].contact-contact)<.02,"reload restores visit without second dispatch")
	for i in 160:p.simulate(.1)
	check(not p.crisis.ill(0) and p.crisis.treatments==1 and p.crisis.returning.is_empty(),"recovery releases patient and clinic worker leaves")
	check(p.staff.hire("vet") and p.crisis.infect(1),"staffed case")
	var w:Dictionary=p.staff.workers.back()
	check(p.crisis.treat(1,false,w) and p.crisis.medics[p.crisis.id_at(1)]==w.node and not p.staff.dismiss(0),"employed vet used once and reserved")
	for i in 200:p.simulate(.1)
	check(not w.node.has_meta("patient") and p.crisis.treatments==2,"release employed vet")
	var c:=Vector2i(10,1)
	p.welfare.facilities[c]="water"
	var view:Node=p.construction_view
	view.show_facilities(p.welfare.facilities)
	check(view.water_group.multimesh.instance_count==1 and view.water_level(c)==8,"full water visible")
	p.staff.use_water(c,p.welfare.water_capacity(c))
	check(view.water_level(c)<8 and view.water_level(c)>0,"partial water responds to consumption")
	p.staff.use_water(c,1000.)
	check(view.water_group.multimesh.instance_count==0 and view.trough_group.multimesh.instance_count==1,"empty trough remains without false water")
	var g:Dictionary=p.guests.spawn(false)
	var phase:float=g.walk_phase
	var target:Vector3=g.node.position+Vector3.RIGHT
	check(not p.guests.approach_slot(g,target,.1) and g.walk_phase!=phase,"queue movement advances stride")
	for kind in p.transport.TYPES:
		var occupied: Array=[]
		var room:=true
		for seat in p.transport.TYPES[kind].cap:
			var pos:=preload("res://ParkTransportArt.gd").seat(kind,seat)
			if kind=="cable" and pos.z+.68>=.97:room=false
			for other in occupied:
				if absf(other.x-pos.x)<.4 and absf(other.z-pos.z)<.78:room=false
			if pos not in occupied:occupied.append(pos)
		check(room,kind+" shoe clearance from next seat and cabin wall")
		check(occupied.size()==p.transport.TYPES[kind].cap,kind+" unique mount per passenger")
	print("Phase 66 failures ",failures)
	quit(1 if failures else 0)
