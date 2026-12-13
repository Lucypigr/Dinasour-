extends SceneTree
const EXP=preload("res://ParkGuestExperience.gd")
var failures:=0
func check(ok:bool,label:String):
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:failures+=1
func _initialize():call_deferred("run")
func make(file:String)->Node:
	var p:Node=load("res://Park.tscn").instantiate()
	p.save_path=file
	root.add_child(p)
	p.set_process(false)
	p.set_speed(0)
	p.arrival=100000
	return p
func run():
	root.size=Vector2i(820,400)
	var file:="user://phase25-test.cfg"
	DirAccess.remove_absolute(file)
	var p:=make(file)
	p.cash=50000
	var s:Node=p.guests
	var people:Array=[]
	for i in 6:people.append(s.spawn(false))
	check(EXP.TYPES.size()==6 and people.map(func(g):return g.type).has(0),"six actual profiles")
	var budgets:Dictionary={}
	var stays:Dictionary={}
	for g in people:
		budgets[g.budget]=true
		stays[EXP.profile(g).stay]=true
		check(s.preference(g)==EXP.TYPES[g.type] and EXP.profile(g).decay.size()==4,"real type "+str(g.type))
	check(budgets.size()>=5 and stays.size()==6,"different budgets and stays")
	check(EXP.PROFILES[5].education>EXP.PROFILES[4].education,"education preference")
	check(EXP.PROFILES[3].service>EXP.PROFILES[0].service,"family services preference")
	check(EXP.PROFILES[4].view>EXP.PROFILES[2].view,"photographer observation preference")
	check(people[3].node.has_node("GuestCamera"),"photographer has camera mesh")
	check(people[2].node.scale.x<1.0,"family child model")
	s.refresh_views()
	var v:Dictionary=s.views[0]
	check(s.interest(people[2],v)>s.interest(people[5],v),"family prefers capybara over dinosaur enthusiast")
	var m:RefCounted=p.construction
	var a:=Vector2i(10,10)
	var b:=a+Vector2i.RIGHT
	var edge:Vector3i=p.habitats.edge(a,b)
	var origin:Vector3=m.cell_world(a)
	var animal:Vector3=m.cell_world(b)
	m.fences[edge]=true
	m.fence_styles[edge]="glass"
	var glass:float=s.sightline(origin,animal,.95,.7)
	m.fence_styles[edge]="wall"
	var wall:float=s.sightline(origin,animal,.95,.7)
	check(glass>.8 and wall==0,"glass transmits, opaque wall blocks")
	m.fence_styles[edge]="wood"
	check(s.sightline(origin,animal,.95,.7)<glass,"wood differs from glass")
	check(s.sightline(origin,animal,2.5,2.5)>s.sightline(origin,animal,.9,.7),"fence height affects sight")
	m.fences.erase(edge);m.fence_styles.erase(edge)
	p.habitat_art.items[b]="indoor"
	check(s.sightline(origin,animal,.95,.7)==0,"indoor scenery occludes animal")
	p.habitat_art.items.erase(b)
	check(s.sightline(origin,animal,.95,.7)==1,"unobstructed sight")
	# Real existing viewing point with known positions.
	for i in p.animals.size():p.animals[i].position=m.cell_world(s.VIEW)+Vector3(float(i)*.3,0,-2)
	s.refresh_views()
	var sample:Dictionary=s.view_sample(s.views[0])
	check(sample.quality>=0 and sample.species=="capybara","real observation sample")
	check(s.quality_cache.size()>0 and s.quality_by_cell.has(s.VIEW),"bounded shared view cache")
	var before:float=sample.quality
	s.occupancy[s.VIEW]=9
	s.refresh_views()
	check(s.view_sample(s.views[0]).quality<before,"crowding lowers view quality")
	s.occupancy.clear()
	# Actual service, four guests queue for capacity three.
	var station:=Vector2i(-5,2)
	check(s.build(station,"education"),"education station build")
	check(s.set_education(station,"trex") and s.lesson_text(station).contains("暴龍") and s.lesson_text(station).contains("遊戲推測"),"encyclopedia lesson uses selected dinosaur and disclaimer")
	check(not s.set_education(station,"fake"),"invalid lesson rejected")
	var dest:Vector2i=s.access(station)[0]
	for g in people:
		g.node.position=m.cell_world(dest)
		g.needs=[100.0,100.0,100.0,100.0]
		g.state="idle";g.wait=0.0;g.path=[]
	var attendees:Array=people.slice(0,4)
	for g in attendees:
		g.state="service";g.target=station;g.destination=dest
	check(not s.consume(attendees[0]),"walking past never counts as education")
	s.experience_time=0
	s.rebuild_queues()
	check(s.queue_count(station)==4 and s.queue_total()==1,"real education capacity")
	for i in 49:s.step(.1)
	check(attendees[0].experience.education==0 and attendees[3].experience.education==0,"no early completion")
	for i in 2:s.step(.1)
	check(attendees.slice(0,3).all(func(g):return g.experience.education==1) and attendees[3].experience.education==0,"three attendees finish, fourth waits")
	check(not s.consume(attendees[0]),"education cannot be claimed twice")
	check(s.service_stats[station].visits==3,"completed events tracked")
	check(attendees[3].queue_wait>0,"actual queued time")
	# Place an existing themed guide prop near public path.
	var sign:=Vector2i(-4,2)
	var bare:float=s.scenery_at(Vector2i(-4,1))
	check(p.habitat_art.place("sign",sign),"real guide scenery placed")
	s.refresh_views()
	check(s.scenery_at(Vector2i(-4,1))>bare,"nearby actual scenery improves experience")
	check(s.set_direction(sign,"habitat:starter"),"guide assigned to reachable habitat")
	check(s.guide_destination(sign,"habitat:starter")==s.VIEW,"guide resolves actual public route")
	check(s.guide_bonus(Vector2i(-4,1),"habitat",s.VIEW,"starter")>0,"guide influences local itinerary")
	check(s.set_direction(sign,"exit") and s.guide_destination(sign,"exit")==s.START,"exit guide")
	check(not s.set_direction(sign,"habitat:unknown"),"invalid target rejected")
	check(s.set_direction(sign,"toilet") and s.guide_destination(sign,"toilet")==null,"unavailable service not fabricated")
	check(s.set_direction(sign,"habitat:starter"),"restore habitat direction")
	# Actual observation, donation, review and rating evidence.
	var guest:Dictionary=people[5]
	guest.node.position=m.cell_world(s.VIEW)
	guest.state="view";guest.view_key="starter";guest.destination=s.VIEW;guest.path=[];guest.wait=0.0;guest.seen=0.0;guest.satisfaction=90
	s.refresh_views()
	var ledger:int=p.ledger[1]
	for i in 15:s.step(.1)
	check(guest.experience.views==1 and guest.experience.species.has("capybara"),"actual sighting logs species")
	check(p.ledger[1]>ledger and p.ledger[1]<=ledger+9,"bounded real donation")
	var paid:int=p.ledger[1]
	for i in 10:s.step(.1)
	check(p.ledger[1]==paid,"view donation not repeated")
	guest.needs[2]=10.0
	guest.abandons=1
	guest.state="exit";guest.path=[]
	s.step(.1)
	var review:Dictionary=s.reports[0]
	check(review.comment.contains("水豚") and review.comment.contains("排隊太久") and review.comment.contains("需要廁所"),"review grounded in actual events")
	check(s.statistics().reasons.toilet>=1 and s.statistics().sample>=1,"reason and sample statistics")
	check(s.statistics().spend>0 and s.statistics().age>0,"actual age and spend")
	check(s.species_visits.capybara>=1 and s.point_visits.has(s.VIEW),"popular species and place events")
	s.update_scores()
	check(s.scores.size()==6 and s.scores.all(func(x):return x>=0 and x<=100),"six bounded scores")
	check(s.stars()>=0 and s.stars()<=5.0,"bounded five star rating")
	var old_scores:Array=s.scores.duplicate()
	s.scores=[0.0,0.0,0.0,0.0,0.0,0.0]
	var low_limit:int=p.economy.ticket_limit(1,30)
	var buyer:Dictionary={"id":1,"type":1,"budget":100}
	p.economy.prices.food=p.economy.shop_limit("food",1,30)+1
	check(not p.economy.can_buy("food",buyer,30),"low reputation purchase ceiling")
	s.scores=[100.0,100.0,100.0,100.0,100.0,100.0]
	check(p.economy.ticket_limit(1,90)>low_limit and p.economy.ticket_limit(1,100)<24,"rating influences bounded willingness")
	check(p.economy.can_buy("food",buyer,30),"high stars slightly increase willingness")
	s.scores=old_scores
	p.economy.prices.food=6

	var prev_time:float=s.experience_time
	s.step(0)
	check(s.experience_time==prev_time,"pause freezes session clock")
	p.set_speed(3)
	p.management.open()
	p.management.choose_tab(2)
	await process_frame
	await process_frame
	check(p.management.panel.get_rect().end.x<=820 and p.management.panel.get_rect().end.y<=400,"management fits 820x400")
	check(p.management.listing.get_children().any(func(n):return n is Label and n.text.contains("五星評價")),"management quality scores visible")
	p.management.close()
	check(p.clock.speed==3,"modal restores speed")
	p.set_speed(0)
	# Complete bounded itineraries without new admission.
	for i in 1800:
		s.step(.1)
		if p.visitors.is_empty():break
	check(p.visitors.is_empty(),"itineraries terminate rather than wander forever")
	check(s.reports.size()<=s.REPORT_LIMIT,"bounded review history")
	var report_count:int=s.reports.size()
	p.persist()
	await process_frame
	p.free()
	p=make(file)
	s=p.guests
	check(s.education.get(station)=="trex" and s.directions.get(sign)=="habitat:starter","education and guide save")
	check(s.reports.size()==report_count and s.species_visits.has("capybara"),"real metrics save")
	check(s.lesson_text(station).contains("遊戲推測"),"education metadata survives reload")
	check(s.scores.size()==6 and s.score_initialized,"rating restored")
	p.sandbox=true
	check(p.guests.facilities.has(station),"sandbox retains guest facility functions")
	await process_frame
	p.free()
	await process_frame
	quit(1 if failures else 0)
