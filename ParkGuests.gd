extends Node3D
## Public-road graph. Animal habitats and staff gates are never guest routes.
var START := Vector2i(-6,1)
const VIEW := Vector2i(1,1)
const DIRS := [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]
const COST := {"food":45,"drink":35,"toilet":30,"bench":15,"bin":12,"restaurant":90,"souvenir":55,"pavilion":38,"education":48}
const PLATFORM_COST := 38
const PLATFORM_LIMIT := 24
const SERVICE_CAPACITY := {"food":1,"drink":1,"toilet":1,"bench":2,"restaurant":4,"souvenir":2,"pavilion":4,"education":3}
const PRICE := {"food":6,"drink":4,"toilet":0,"bench":0}
const LABEL := {"food":"餐飲","drink":"飲料","toilet":"廁所","bench":"座椅","bin":"垃圾桶","restaurant":"大型餐廳","souvenir":"紀念品店","pavilion":"休憩亭","education":"動物解說站"}
const SIGNS={"food":"小食","drink":"飲料","toilet":"廁所","bench":"座椅","restaurant":"餐廳","souvenir":"紀念品","pavilion":"休憩亭","education":"解說"}
const NEEDS := ["food","drink","toilet","bench"]
const DECAY := [0.65,0.85,0.62,0.48]
var park: Node
var reachable := {}
var cache := {}
var facilities := {}
var platforms := {}
var service_queues := {}
var committed_services:Dictionary={}
var view_attempts:=0
var view_failures:=0
var completed_departures_with_view:=0
var departure_low_needs:Dictionary={}
var departure_abandons:=0
var next_ticket := 1
var platform_labels := {}
var service_labels := {}
var visual_timer := 0.0
var views := []
var occupancy := {}
var next_id := 1
var shop_income := 0
var departed := 0
var sightings:=0
var satisfied_departures:=0
var service_visits:=0
const REPORT_LIMIT:=24
const EXP=preload("res://ParkGuestExperience.gd")
const SPECIES=preload("res://ParkSpecies.gd").DATA
var quality_cache:Dictionary={}
var itinerary_interest:Dictionary={}
var view_index:Dictionary={}
var quality_by_cell:Dictionary={}
var education:Dictionary={}
var directions:Dictionary={}
var guide_labels:Dictionary={}
var experience_time:=0.0
var scores:Array=[0.0,0.0,0.0,0.0,0.0,0.0]
var score_initialized:=false
var service_stats:Dictionary={}
var species_visits:Dictionary={}
var point_visits:Dictionary={}
var guide_routes:Dictionary={}

var reports: Array[Dictionary]=[]
var rating := 70.0
var attraction := 50.0
var timer := 0.0
var geometry := Node3D.new()

func _init(p: Node):
	park=p

func _ready():
	add_child(geometry)
	rebuild_network()

func road(c: Vector2i) -> bool:
	if park.construction.is_upper(c):return park.construction.decks.has(c) and park.construction.decks[c][2]!="staff"
	return (park.staff.starter_road(c) or park.construction.public_path(c)) and park.habitats.region_at(c)<0

func neighbors(c: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i]=[]
	for n in park.construction.special_edges.get(c,[]):
		if road(n) and park.construction.valid_special(c,n):out.append(n)
	if park.construction.is_upper(c):return out
	for d: Vector2i in DIRS:
		var n:=c+d
		if road(n) and not park.construction.fences.has(park.habitats.edge(c,n)):
			out.append(n)
	return out

func rebuild_network():
	cache.clear()
	reachable.clear()
	var hub:=Vector2i(-6,1)
	var queue: Array[Vector2i]=[hub]
	reachable[hub]=true
	var head:=0
	while head<queue.size():
		var c:=queue[head]
		head+=1
		for n in neighbors(c):
			if not reachable.has(n):
				reachable[n]=true
				queue.append(n)
	refresh_views()

func route(a: Vector2i,b: Vector2i) -> Array:
	var key:=Vector4i(a.x,a.y,b.x,b.y)
	if cache.has(key):
		return cache[key].duplicate()
	if not reachable.has(a) or not reachable.has(b):
		return []
	var queue: Array[Vector2i]=[a]
	var prev: Dictionary={a:a}
	var head:=0
	while head<queue.size():
		var c:=queue[head]
		head+=1
		if c==b:
			var path: Array=[b]
			while c!=a:
				c=prev[c]
				path.push_front(c)
			if cache.size()>=512:
				cache.erase(cache.keys()[0])
			cache[key]=path
			var reverse:=path.duplicate();reverse.reverse()
			cache[Vector4i(b.x,b.y,a.x,a.y)]=reverse
			if cache.size()>512:cache.erase(cache.keys()[0])
			return path.duplicate()
		for n in neighbors(c):
			if not prev.has(n):
				prev[n]=c
				queue.append(n)
	return []

func access(c: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i]=[]
	for d: Vector2i in DIRS:
		var n:=c+d
		if reachable.has(n) and not park.construction.fences.has(park.habitats.edge(c,n)):
			out.append(n)
	return out

func valid_site(c: Vector2i) -> bool:
	return not park.staff.logistics.sites.has(c) and park.construction.within_cell(c) and not park.construction.protected_path(c) and park.construction.flat_cell(c) and not park.staff.road(c) and not park.construction.reserved(c) and (park.habitat_art==null or not park.habitat_art.items.has(c)) and park.habitats.region_at(c)<0 and not access(c).is_empty()

func valid_platform(c: Vector2i) -> bool:
	if not reachable.has(c) or (park.aviary!=null and park.aviary.props.has(c)):
		return false
	if c==VIEW:
		return true
	for d: Vector2i in DIRS:
		var edge: Vector3i=park.habitats.edge(c,c+d)
		if park.habitats.usable(park.habitats.region_at(c+d)) and park.construction.fences.has(edge) and not park.construction.gates.has(edge):
			return true
	return false

var themes:Dictionary={}
var build_theme:="forest"

func build(c: Vector2i,kind: String) -> bool:
	if kind=="platform":
		if platforms.has(c) or platforms.size()>=park.capacity.scaled_limit(PLATFORM_LIMIT) or not valid_platform(c) or park.cash<PLATFORM_COST or not park.economy.allows("build",PLATFORM_COST):
			return false
		platforms[c]=true
		park.cash-=PLATFORM_COST
		park.ledger[2]+=PLATFORM_COST
		draw_facilities()
		refresh_views()
		return true
	if (kind=="bin" and facilities.values().count("bin")>=24) or not COST.has(kind) or facilities.has(c) or not valid_site(c) or park.cash<COST[kind]:
		return false
	if kind in ["food","drink","restaurant","souvenir"] and not park.economy.allows("build",COST[kind]):return false
	facilities[c]=kind
	if kind=="education": education[c]="capybara"
	themes[c]=build_theme
	park.cash-=COST[kind]
	park.ledger[2]+=COST[kind]
	draw_facilities()
	refresh_views()
	return true

func remove(c: Vector2i) -> bool:
	if platforms.erase(c):
		draw_facilities()
		refresh_views()
		return true
	if not facilities.has(c):
		return false
	facilities.erase(c)
	education.erase(c)
	service_stats.erase(c)
	park.economy.facility_stats.erase(c)
	themes.erase(c)
	park.staff.bin_load.erase(c)
	draw_facilities()
	for g in park.visitors:
		if g.state=="service" and g.target==c:
			g.state="choose"
			g.path=[]
			g.queue_ticket=0
	service_queues.erase(c)
	refresh_views()
	return true

func can_rebuild() -> bool:
	rebuild_network()
	if is_instance_valid(park.transport) and not park.transport.can_rebuild():return false
	for c in facilities:
		if not valid_site(c):
			return false
	for c in platforms:
		if not valid_platform(c):
			return false
	for g in park.visitors:
		if g.get("state")=="transport_ride":continue
		if not reachable.has(park.construction.walk_cell(g.node.position)) and not g.get("entering_gate",false) and not g.get("exiting_gate",false):
			return false
	return true

func reconcile():
	rebuild_network()
	draw_facilities()
	for g in park.visitors:
		if g.get("exiting_gate",false) or g.has("transit"):continue
		g.state="choose"
		g.path=[]
		g.wait=0.0
		g.queue_ticket=0
		g.queue_wait=0.0
	service_queues.clear()

func refresh_views():
	itinerary_interest.clear()
	views.clear()
	view_index.clear()
	quality_cache.clear()
	scenery_cache.clear()
	quality_by_cell.clear()
	guide_routes.clear()
	var regions: Dictionary={}
	for i in park.animals.size():
		if not park.relocated[i]:
			if not regions.has("starter"):
				regions["starter"]={"animals":[],"cells":[VIEW]}
			regions["starter"].animals.append(i)
			continue
		var id: int=park.habitats.region_at(park.construction.cell(park.animals[i].position))
		if not park.habitats.usable(id):
			continue
		var anchor: Vector2i=park.habitats.regions[id].cells[0]
		var key: String=str(anchor)
		if not regions.has(key):
			var cells: Array=[]
			for c in park.habitats.regions[id].cells:
				for d: Vector2i in DIRS:
					var n: Vector2i=c+d
					if reachable.has(n) and park.construction.fences.has(park.habitats.edge(c,n)) and not cells.has(n):
						cells.append(n)
			# Elevated lookout destinations have their own node and real sightline.
			for upper in park.construction.decks:
				if not reachable.has(upper) or park.construction.decks[upper][0]<4.5:continue
				var physical:Vector2i=park.construction.physical_cell(upper)
				if park.habitats.region_at(physical)==id or DIRS.any(func(d):return park.habitats.region_at(physical+d)==id):
					cells.append(upper)
			regions[key]={"animals":[],"cells":cells}
		regions[key].animals.append(i)
	for key in regions:
		var group: Dictionary=regions[key]
		for c in group.cells:
			if reachable.has(c):
				var opaque:bool=key!="starter" and not park.construction.is_upper(c)
				if opaque:
					for d:Vector2i in DIRS:
						var e:Vector3i=park.habitats.edge(c,c+d)
						if park.construction.fences.has(e) and (park.construction.transparency(e)>.1 or park.aviary!=null and park.aviary.walls.has(e) or park.rainforest.glass(e)) and park.habitats.region_at(c+d)==park.habitats.region_at(park.construction.cell(park.animals[group.animals[0]].position)):opaque=false
				views.append({"key":key,"cell":c,"animals":group.animals,"platform":park.construction.is_upper(c) or platforms.has(c) or (park.aviary!=null and park.aviary.props.get(c)=="high_walk"),"opaque":opaque})
				view_index[[key,c]]=views[-1]
	var total:=0.0
	for key in regions:
		if regions[key].cells.is_empty():
			continue
		var quality:=0.0
		for i in regions[key].animals:
			quality+=park.welfare.overall(park.welfare_scores(i))
		total+=quality/regions[key].animals.size()
	var diversity: Dictionary={}
	for group in regions.values():
		if group.cells.is_empty(): continue
		for i in group.animals:
			var spec: String=park.population.records[i].species
			diversity[spec]=true
	# Attraction reflects operating quality plus observed satisfaction, not building-count bonuses.
	if score_initialized:
		attraction=clampf(EXP.overall(scores)*.78+rating*.17+park.research.reputation*.05,0,100)
	else:
		attraction=clampf(15.0+minf(55.0,total*.6)+rating*.15+minf(12.0,maxi(0,diversity.size()-1)*4.0),0,100)

func sign_at(p: Vector3,caption: String) -> Label3D:
	var label:=Label3D.new()
	label.text=caption
	if is_instance_valid(park.landscape):label.font=park.landscape.sign_font
	label.font_size=42
	label.pixel_size=.005
	label.outline_size=8
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.position=p
	geometry.add_child(label)
	return label

func draw_facilities():
	if is_instance_valid(park.landscape):park.landscape.woodland.schedule()
	service_labels.clear()
	platform_labels.clear()
	for n in geometry.get_children():
		geometry.remove_child(n)
		n.queue_free()
	for c in facilities:
		var p: Vector3=park.construction.cell_world(c)
		var kind: String=facilities[c]
		if kind=="bin":
			preload("res://ParkFormalArt.gd").add(geometry,"furniture/trashcan",p,Vector3(.55,.80,.55))
			service_labels[c]=sign_at(p+Vector3.UP*1.0,"垃圾桶")
			continue
		if kind=="bench":
			preload("res://ParkFormalArt.gd").add(geometry,"furniture/bench",p,Vector3(1.4,.85,.65))
			service_labels[c]=sign_at(p+Vector3.UP*1.2,SIGNS[kind])
			continue
		var roads:=access(c)
		var face:Vector2i=Vector2i.DOWN if roads.is_empty() else roads[0]-c
		var font:Font=park.landscape.sign_font if is_instance_valid(park.landscape) else null
		preload("res://ParkArchitecture.gd").draw(park,geometry,kind,p,Vector3(2,1,2),atan2(face.x,face.y),font)
		service_labels[c]=sign_at(p+Vector3.UP*2.22,SIGNS[kind])
	for c in platforms:
		var p: Vector3=park.construction.cell_world(c)
		# Flush boardwalk overlay: public road remains traversable.
		park.shape(geometry,p+Vector3.UP*.042,Vector3(1.9,.04,1.9),"8a6745")
		for j in 8:
			park.shape(geometry,p+Vector3((j-3.5)*.23,.071,0),Vector3(.20,.018,1.85),"d4b283")
		var toward:=Vector3.FORWARD
		if c!=VIEW:
			for d: Vector2i in DIRS:
				if park.habitats.usable(park.habitats.region_at(c+d)) and park.construction.fences.has(park.habitats.edge(c,c+d)) and not park.construction.gates.has(park.habitats.edge(c,c+d)):
					toward=Vector3(d.x,0,d.y)
					break
		var side:=Vector3(-toward.z,0,toward.x)
		for x in [-.78,.78]:
			park.shape(geometry,p+toward*.73+side*x+Vector3.UP*.95,Vector3(.12,1.8,.12),"806b47")
		park.shape(geometry,p+toward*.45+Vector3.UP*1.85,Vector3(1.78,.12,.72) if toward.z!=0 else Vector3(.72,.12,1.78),"527767")
		platform_labels[c]=sign_at(p+Vector3.UP*2.15,"觀景台")

func spawn(charge: bool=true) -> Dictionary:
	var visitor_type:int=park.economy.visitor_type(next_id)
	if park.visitors.size()>=park.capacity.guest_limit() or (charge and (park.crisis.closed() or not park.economy.admit(visitor_type))):
		return {}
	var id:=next_id
	next_id+=1
	var node: Node3D=park.visitor(visitor_type)
	node.position=park.construction.cell_world(START)
	var g: Dictionary={"type":visitor_type,"id":id,"node":node,"needs":[78.0+id%4*4,68.0+id%5*5,75.0,85.0],"budget":16+id%5*3,"satisfaction":70.0,"age":0.0,"paid":false,"visited":[],"observed":[],"services":0,"abandons":0,"leave":false,"state":"choose","path":[],"wait":0.0,"seen":0.0,"target":START,"destination":START,"view_key":"","queue_ticket":0,"queue_wait":0.0,"walk_phase":0.0,"skip_service":START,"skip_until":0.0}
	g.budget+=EXP.profile(g).budget
	g.extras=[]
	g.experience=fresh_experience()
	apply_style(g)
	park.visitors.append(g)
	if charge and START.x==park.construction.MIN:
		g.node.position.x-=2.4
		g["entering_gate"]=true
	if charge:
		var ticket: int=park.economy.price("ticket")
		park.cash+=ticket
		park.ledger[0]+=ticket
		g.budget=maxi(0,g.budget+4-ticket)
		g.experience.spend=ticket
		g.experience.ticket_paid=ticket
		g.satisfaction=clampf(g.satisfaction-float(maxi(0,ticket-4))*1.5,0,100)
	return g

func goal(g: Dictionary,c: Vector2i,state: String) -> bool:
	var p: Array=route(START if g.get("entering_gate",false) else park.construction.walk_cell(g.node.position),c)
	if p.is_empty():
		return false
	g.path=p
	g.erase("bend_node");g.erase("bend_queue");g.erase("bend_previous")
	g.erase("view_slot")
	g.destination=c
	g.state=state
	g.wait=0.0
	g.seen=0.0
	g.queue_ticket=0
	g.queue_wait=0.0
	g.lesson=""
	return true

func travel_options(from:Vector2i)->Dictionary:
	# Traverse the public graph once per decision; never use staff/animal gates.
	var costs:Dictionary={from:0.0}
	if not reachable.has(from):return {}
	var queue:Array[Vector2i]=[from]
	var head:=0
	while head<queue.size():
		var c:=queue[head];head+=1
		for n in neighbors(c):
			if costs.has(n):continue
			costs[n]=float(costs[c])+(park.construction.walk_world(c).distance_to(park.construction.walk_world(n)) if park.construction.linked(c,n) else park.construction.CELL)/maxf(.4,speed(n))
			queue.append(n)
	return costs

func predicted_wait(c:Vector2i)->float:
	var capacity:int=SERVICE_CAPACITY.get(facilities.get(c),1)
	return 2.0*float(maxi(0,int(committed_services.get(c,0))-capacity+1))/maxi(1,capacity)

func choose_exit(g:Dictionary):
	g.leave=true
	# A departing guest may use a needed service directly along the return
	# route. A bounded detour and one visit per need prevent endless loops.
	# Emergencies must always go straight to the entrance.
	var from:Vector2i=park.construction.walk_cell(g.node.position)
	if not park.crisis.closed() and not g.get("exiting_gate",false):
		var travel:=travel_options(from)
		var back:=travel_options(START)
		var direct:float=travel.get(START,INF)
		var tried:Array=g.get("return_services",[])
		var profile:Dictionary=EXP.profile(g)
		var best:=0.0
		var target:Variant=null
		var spot:=START
		var selected_kind:=""
		for c in facilities:
			var kind:=service_kind(facilities[c])
			if kind not in ["drink","bench"] or tried.has(kind) or (c==g.skip_service and g.age<g.skip_until):continue
			var idx:=NEEDS.find(kind)
			var rate:float=DECAY[idx]*profile.decay[idx]
			var wait:=predicted_wait(c)
			if wait>6.0:continue
			for n in access(c):
				if not travel.has(n) or not back.has(n):continue
				var arrive:float=travel[n]+wait+2.0
				var remaining:float=back[n]
				var detour:float=arrive+remaining-direct
				var need:float=maxf(0.0,g.needs[idx]-arrive*rate)
				var at_exit:float=maxf(0.0,g.needs[idx]-(direct+3.0)*rate)
				if detour>9.0 or need>=60.0 or at_exit>=45.0 or not park.economy.can_buy(kind,g,need):continue
				# Prefer a stop late enough that its real benefit lasts to exit,
				# but not one where the visitor has to pass out of the park.
				var restored:float=clampf(need+55.0-remaining*rate,0,100)
				var score:float=restored-at_exit-detour*1.4-wait
				if score>best:
					best=score;target=c;spot=n;selected_kind=kind
		if target!=null and goal(g,spot,"service"):
			g.target=target
			tried.append(selected_kind)
			g.return_services=tried
			committed_services[target]=int(committed_services.get(target,0))+1
			return
	goal(g,START,"exit")

func choose(g: Dictionary):
	var from: Vector2i=park.construction.walk_cell(g.node.position)
	if g.leave or (g.budget<=0 and g.age>20 and guide_bonus(from,"exit",START,"")>0) or g.age>=EXP.profile(g).stay+minf(12.0,maxf(0.0,g.satisfaction-75)*.45) or (g.needs.min()<12 and g.age>20):
		choose_exit(g)
		return
	if park.aquarium!=null and park.aquarium.choose_guest(g):return
	var profile:Dictionary=EXP.profile(g)
	var travel:Dictionary=travel_options(from)
	var best_score:=0.0
	var spot:=START
	var target:=START
	for c in facilities:
		if c==g.skip_service and g.age<g.skip_until: continue
		var kind: String=service_kind(facilities[c])
		var idx: int=NEEDS.find(kind)
		if idx<0:
			if kind not in ["souvenir","education"] or g.get("extras",[]).has(kind) or g.age<12 or (kind=="souvenir" and not park.economy.can_buy(kind,g,30)) or (kind=="education" and (not lesson_available(c) or profile.education<.7)): continue
			for n in access(c):
				if not travel.has(n):continue
				var score:float=12.0*float(profile[kind])-float(travel[n])*.5-predicted_wait(c)*1.3+park.economy.price_bonus(kind)+guide_bonus(from,kind,c,"")
				if score>best_score:
					best_score=score
					spot=n
					target=c
			continue
		for n in access(c):
			if not travel.has(n):continue
			var duration:float=float(travel[n])
			var delay:=predicted_wait(c)
			var projected:float=maxf(0,g.needs[idx]-(duration+delay+2.0)*DECAY[idx]*profile.decay[idx])
			var weather_rest:bool=park.climate.active() and facilities[c]=="pavilion" and g.needs[idx]<85.0 and park.climate.guest_discomfort(from)>.23
			if (not weather_rest and (g.needs[idx]>=76.0 or projected>=60.0)) or not park.economy.can_buy(kind,g,projected):continue
			if g.age+duration+delay>profile.stay+12.0:continue
			var score:float=(60.0-projected)*profile.service-duration*.65-delay*1.8+park.economy.price_bonus(kind)+guide_bonus(from,kind,c,"")
			if park.climate.active() and facilities[c] in ["pavilion","restaurant"]:score+=park.climate.guest_discomfort(from)*12.0
			if weather_rest:score=maxf(score,10.0-duration*.65-delay*1.8)
			if score>best_score:
				best_score=score
				spot=n
				target=c
	if best_score>0 and goal(g,spot,"service"):
		g.target=target
		committed_services[target]=int(committed_services.get(target,0))+1
		return
	var best:=INF
	var pick:Dictionary={}
	if is_instance_valid(park.transport) and park.transport.choose(g,travel):return
	var shortlist:Array=[]
	var interests:Dictionary={}
	for view in views:
		if g.visited.has(view.key) or not travel.has(view.cell) or g.get("failed_views",{}).has([view.key,view.cell]):continue
		if not interests.has(view.key):
			var key: String=str(EXP.type_of(g))+":"+view.key+":"+str(view.platform)
			if not itinerary_interest.has(key):itinerary_interest[key]=interest(g,view)
			interests[view.key]=itinerary_interest[key]
		var duration:float=travel[view.cell]
		if g.age+duration+6.0>profile.stay+12.0:continue
		var projected_min:=100.0
		for idx in NEEDS.size():projected_min=minf(projected_min,g.needs[idx]-(duration+6.0)*DECAY[idx]*profile.decay[idx])
		var score:float=duration*.75+maxf(0,40.0-projected_min)*.5+float(occupancy.get(view.cell,0))*2.0-(3.0 if view.platform else 0.0)-interests[view.key]*8.0+(8 if view.get("opaque",false) else 0)
		shortlist.append({"view":view,"score":score})
	shortlist.sort_custom(func(a,b):return a.score<b.score)
	for entry in shortlist.slice(0,12):
		var view:Dictionary=entry.view
		var quality:float=view_sample(view).quality
		var score:float=entry.score-profile.view*maxf(0,quality)*.16+(18.0 if quality<0 else 0.0)-guide_bonus(from,"habitat",view.cell,view.key)
		if park.climate.active():score+=park.climate.guest_discomfort(view.cell)*15
		if score<best:best=score;pick=view
	if not pick.is_empty() and goal(g,pick.cell,"view"):
		g.view_key=pick.key
		view_attempts+=1
		return
	# Accessible elevated promenades are real optional destinations.
	if not g.get("roamed",false) and g.age<minf(38.0,EXP.profile(g).stay*.45) and not park.construction.decks.is_empty():
		var promenades:Array=park.construction.decks.keys().filter(func(c):return travel.has(c) and travel[c]<18.0 and park.construction.decks[c][0]>=4.5)
		if not promenades.is_empty() and goal(g,promenades[g.id%promenades.size()],"roam"):
			g.roamed=true
			return
	# Roam the promenade briefly after sightseeing so needs have time to develop.
	if g.age<minf(38.0,EXP.profile(g).stay*.45) and g.budget>0 and from!=VIEW and not g.get("roamed",false) and goal(g,VIEW,"roam"):
		g.roamed=true
		return
	if g.age<minf(38.0,EXP.profile(g).stay*.45) and g.budget>0:
		g.state="idle"
		g.wait=0.0
	else:
		choose_exit(g)

func preference(g: Dictionary) -> String:
	# Legacy callers without an explicit type retain their old label.
	return EXP.TYPES[EXP.type_of(g)] if g.has("type") else ["恐龍迷","動物迷","休閒客"][posmod(g.id,3)]

func interest(g: Dictionary,view: Dictionary) -> float:
	var pref:=EXP.type_of(g)
	var diversity:Dictionary={}
	var best:=0.0
	for i in view.animals:
		if i<0 or i>=park.population.records.size() or park.crisis.escaped(i): continue
		var key:String=park.population.records[i].species
		diversity[key]=true
		var dinosaur:bool=key in park.research.DINOS
		var value:=.3
		match pref:
			0: value=1.0+SPECIES[key].price/300.0 if dinosaur else .15
			1: value=.6+park.welfare.overall(park.welfare_scores(i))*.009
			2: value=.55 if view.platform else .25
			3: value=1.5 if key in ["capybara","fox","deer"] else .4
			4: value=1.25 if view.platform else .7
			5: value=.8+float(park.research.released)*.03
		best=maxf(best,value*float(SPECIES[key].get("appeal",1.0)))
	return minf(2.0,best+minf(.45,diversity.size()*.12))

func fresh_experience()->Dictionary:
	return {"spend":0,"quality":0.0,"views":0,"blocked":0,"species":[],"active":[],"places":[],"used":[],"wait":0.0,"services":0,"education":0,"scenery":0.0,"clean":0.0,"time":0.0,"price_refused":0,"ticket_paid":0}

func experience(g:Dictionary)->Dictionary:
	if not g.has("experience"): g.experience=fresh_experience()
	return g.experience

func sightline(origin:Vector3,animal:Vector3,eye:float,target_height:float)->float:
	# Grid traversal with short samples; each crossed fence or occupied prop is evaluated once.
	var distance:=origin.distance_to(animal)
	var count:=maxi(1,ceili(distance/.35))
	var prev:Vector2i=park.construction.cell(origin)
	var checked:Dictionary={}
	var visibility:=1.0
	for j in range(1,count+1):
		var t:=float(j)/count
		var point:=origin.lerp(animal,t)
		var c:Vector2i=park.construction.cell(point)
		var height:=lerpf(eye,animal.y+target_height,t)
		if c!=prev:
			var mid:=Vector2i(c.x,prev.y)
			for pair in [[prev,mid],[mid,c]]:
				if pair[0]==pair[1]: continue
				var e:Vector3i=park.habitats.edge(pair[0],pair[1])
				if not park.construction.fences.has(e) or checked.has(e): continue
				checked[e]=true
				var style:Array=park.BUILD_CATALOG.FENCES[park.construction.fence_styles.get(e,"legacy")]
				# A wall never awards a full view; a tall animal may be partially visible.
				var trans:float=.91 if park.rainforest.glass(e) else .87 if park.aviary!=null and park.aviary.walls.has(e) else style[4]
				visibility*=trans if height<=float(style[2]) else lerpf(trans,1.0,.65)
			prev=c
		if not checked.has(c):
			checked[c]=true
			var prop:String=park.habitat_art.items.get(c,"")
			var obstruction:float=EXP.OBSTACLES.get(prop,0.0)
			if obstruction>0 and height<1.8:
				visibility*=1.0-obstruction
			if park.construction.height_at(point)>height: visibility*=.2
		if visibility<.08: return 0.0
	return visibility

func view_sample(view:Dictionary,ride_origin:Variant=null,ride_reach:float=6.5)->Dictionary:
	var key:Array=[view.key,view.cell]
	if ride_origin==null and quality_cache.has(key): return quality_cache[key]
	var result:Dictionary={"quality":-1.0,"species":"","active":false,"index":-1,"blocked":view.get("opaque",false),"landscape":0.0}
	var origin:Vector3=park.construction.walk_world(view.cell) if ride_origin==null else ride_origin
	var window:Variant=park.wetland.glass_target(view.cell) if ride_origin==null and park.wetland.props.get(view.cell)=="glass_view" else null
	var high_road:bool=park.construction.is_upper(view.cell)
	var elevated:bool=high_road or park.aviary!=null and park.aviary.props.get(view.cell)=="high_walk"
	if ride_origin==null and elevated and not high_road:origin.y=1.45
	var reach:=ride_reach if ride_origin!=null else 11.0 if elevated else 6.0 if view.platform else 4.5
	for i in view.animals:
		if i<0 or i>=park.animals.size() or park.crisis.escaped(i): continue
		var animal:Vector3=park.animals[i].position
		var underwater:bool=park.construction.wet_cells.has(park.construction.cell(animal)) and animal.y<-.25
		var through_glass:bool=underwater and window!=null and park.wetland.water_link(window,park.construction.cell(animal))
		var sample_origin:Vector3=park.construction.cell_world(window) if through_glass else origin
		var distance:=sample_origin.distance_to(animal)
		if distance>reach: continue
		var species:String=park.population.records[i].species
		if park.rainforest.S.EXHIBIT.has(species):
			if distance>3.2:continue
			var model:Node3D=park.animals[i].get_meta("motion_model")
			animal.y+=model.position.y-float(model.get_meta("base_y",0.0))
		var visibility:=sightline(origin,animal,origin.y+1.15 if ride_origin!=null else origin.y+1.35 if high_road else 2.8 if elevated else 1.35 if view.platform else .95,clampf(float(SPECIES[species].length)*.45,.48,2.6))
		visibility*=park.rainforest.visibility(i)
		if underwater:
			if through_glass:visibility=.90*park.wetland.pool_quality(park.habitats.region_at(park.construction.cell(animal)))/100.0
			else:visibility*=.28
		if visibility<.15:
			result.blocked=true
			continue
		var welfare:float=park.welfare.overall(park.welfare_scores(i))
		var eco:Dictionary=park.ecology.report(i)
		var landscape:=float(eco.score)*.6+scenery_at(view.cell)*.4
		var active:bool=park.animals[i].get_meta("motion_semantic",park.players[i].current_animation) in ["social","eat","drink","run","forage","swim","dive","wade","bottom_walk","water_forage","takeoff","flap","glide","land","court","nest","climb","hop","slither","bask"]
		var crowd:=maxi(0,int(occupancy.get(view.cell,0))-2)
		var quality:=clampf((welfare*.52+park.staff.cleanliness(i)*.18+landscape*.3+(8 if active else 0))*(.88+.12*maxf(0,1-distance/reach))*visibility-crowd*6+(5 if view.platform else 0),0,100)
		if view.get("opaque",false) and not through_glass:quality=minf(quality,25.0)
		if quality>result.quality:
			result={"quality":quality,"species":species,"active":active,"index":i,"blocked":result.blocked,"landscape":landscape}
	if ride_origin==null and quality_cache.size()<256: quality_cache[key]=result
	quality_by_cell[view.cell]=maxf(quality_by_cell.get(view.cell,0),result.quality)
	return result

func observation(g:Dictionary)->Dictionary:
	var key:Array=[g.view_key,g.destination]
	if view_index.has(key):return view_sample(view_index[key])
	return {"quality":-1.0,"species":"","active":false,"index":-1,"blocked":true,"landscape":0.0}

func visible_quality(g: Dictionary) -> float:
	return observation(g).quality

func record_observation(g: Dictionary):
	if g.seen<1.2 or g.view_key.is_empty() or g.observed.has(g.view_key): return
	var sample:=observation(g)
	if sample.quality<0: return
	record_sample(g,g.view_key,g.destination,sample)

func record_sample(g:Dictionary,key:String,point:Vector2i,sample:Dictionary):
	if g.observed.has(key) or sample.quality<0:return
	g.observed.append(key)
	park.guide.tutorial.guest_event(sample.index,sample.quality)
	sightings+=1
	var e:=experience(g)
	e.views+=1
	e.quality+=sample.quality
	if not sample.species.is_empty():
		if not e.species.has(sample.species): e.species.append(sample.species)
		if sample.active and not e.active.has(sample.species): e.active.append(sample.species)
		species_visits[sample.species]=mini(1000000,int(species_visits.get(sample.species,0))+1)
	if not e.places.has(point): e.places.append(point)
	if point_visits.size()<256 or point_visits.has(point): point_visits[point]=mini(1000000,int(point_visits.get(point,0))+1)

func record_departure(g: Dictionary):
	var happy: bool=g.satisfaction>=75
	if happy: satisfied_departures+=1
	if not g.observed.is_empty():completed_departures_with_view+=1
	departure_abandons+=int(g.abandons)
	var low: Array=[]
	for i in NEEDS.size():
		if g.needs[i]<45:
			low.append(NEEDS[i]);departure_low_needs[NEEDS[i]]=int(departure_low_needs.get(NEEDS[i],0))+1
	var e:=experience(g)
	var row:Dictionary={"rating":floori(clampf(g.satisfaction,0,100)),"seen":g.paid or not g.observed.is_empty(),"low":low,"abandons":g.abandons,"services":g.services,"type":EXP.type_of(g),"age":g.age,"experience":e.duplicate(true)}
	row.comment=comment(row)
	row.category=review_category(row)
	reports.push_front(row)
	if reports.size()>REPORT_LIMIT: reports.pop_back()

func review_category(row:Dictionary)->String:
	return "好評" if row.rating>=75 else ("普通" if row.rating>=50 else "負評")

func comment(row:Dictionary)->String:
	var e:Dictionary=row.get("experience",{})
	var parts:Array[String]=[]
	var species:Array=e.get("species",[])
	if not species.is_empty() and SPECIES.has(species[0]):
		parts.append("看到"+SPECIES[species[0]].name+("活動，很開心" if e.get("active",[]).has(species[0]) else "，很值得參觀"))
	elif e.get("blocked",0)>0: parts.append("視線受到圍欄或遮蔽物阻擋")
	elif not row.seen: parts.append("沒有成功觀賞動物")
	if e.get("education",0)>0: parts.append("完成動物解說活動")
	if e.get("used",[]).has("souvenir"): parts.append("在紀念品店購物")
	if e.get("used",[]).has("food"):parts.append("享用了餐飲")
	if e.get("used",[]).has("bench"):parts.append("在休憩區休息")
	if row.abandons>0: parts.append("排隊太久")
	if e.get("price_refused",0)>0:parts.append("部分商品價格超出預期")
	if e.get("ticket_paid",0)>8:parts.append("門票偏高")
	for k in row.low: parts.append({"food":"想吃東西","drink":"口渴","toilet":"需要廁所","bench":"需要休息"}[k])
	if e.get("time",0)>0 and e.get("scenery",0)/e.time>65: parts.append("園區景觀很漂亮")
	if parts.is_empty(): parts.append("完成園區遊覽" if row.seen else "離開園區")
	return "，".join(parts)+"。"

func feedback() -> Dictionary:
	var result: Dictionary={"sample":reports.size(),"happy":0,"seen":0,"wait":0,"low":{"food":0,"drink":0,"toilet":0,"bench":0},"average":0}
	for row in reports:
		result.average+=row.rating
		result.happy+=int(row.rating>=75)
		result.seen+=int(row.seen)
		result.wait+=int(row.abandons>0)
		for key in row.low: result.low[key]+=1
	if not reports.is_empty(): result.average=roundi(float(result.average)/reports.size())
	return result

func visible(g: Dictionary) -> bool:
	return visible_quality(g)>=0

func service_kind(kind:String)->String:
	return {"restaurant":"food","pavilion":"bench","souvenir":"souvenir","education":"education"}.get(kind,kind)

func consume(g: Dictionary) -> bool:
	if not facilities.has(g.target) or not access(g.target).has(g.destination) or not g.path.is_empty() or park.construction.walk_cell(g.node.position)!=g.destination:
		return false
	var kind: String=service_kind(facilities[g.target])
	var idx: int=NEEDS.find(kind)
	if idx<0:
		if kind not in ["souvenir","education"] or g.get("extras",[]).has(kind): return false
		if kind=="education" and (g.state!="service" or g.queue_ticket<=0 or g.get("lesson","").is_empty() or g.lesson!=education.get(g.target,"") or g.wait<5.0 or not SPECIES.has(g.lesson)): return false
		if kind=="souvenir" and not park.economy.sale("souvenir",g,30.0): return false
		if not g.has("extras"): g.extras=[]
		g.extras.append(kind)
		g.satisfaction=minf(100,g.satisfaction+8*float(EXP.profile(g)[kind]))
		log_service(g,kind)
		if kind=="education": experience(g).education+=1
		g.services+=1
		service_visits+=1
		return true
	var weather_rest:bool=park.climate.active() and facilities[g.target]=="pavilion" and g.needs[idx]<85.0 and park.climate.guest_discomfort(g.destination)>.05
	if not park.economy.can_buy(kind,g,g.needs[idx]) or (g.needs[idx]>=60.0 and not weather_rest):
		return false
	if not park.economy.sale(kind,g,g.needs[idx]):
		return false
	g.needs[idx]=minf(100.0,g.needs[idx]+55.0)
	g.satisfaction=minf(100.0,g.satisfaction+maxf(1.0,8.0-float(maxi(0,park.economy.price(kind)-PRICE[kind])))*EXP.profile(g).service)
	log_service(g,kind)
	g.services+=1
	service_visits+=1
	return true

func queue_count(c: Vector2i) -> int:
	return service_queues.get(c,[]).filter(func(g): return g.state=="service" and g.target==c).size()

func rebuild_queues():
	service_queues.clear()
	committed_services.clear()
	for g in park.visitors:
		if g.state=="service" and facilities.has(g.target):committed_services[g.target]=int(committed_services.get(g.target,0))+1
		if g.state!="service" or not g.path.is_empty() or not facilities.has(g.target) or park.construction.walk_cell(g.node.position)!=g.destination:
			continue
		if g.queue_ticket==0:
			g.queue_ticket=next_ticket
			next_ticket+=1
		if not service_queues.has(g.target):
			service_queues[g.target]=[]
		service_queues[g.target].append(g)
	for c in service_queues:
		service_queues[c].sort_custom(func(a,b): return a.queue_ticket<b.queue_ticket)

func queue_total() -> int:
	var total:=0
	for c in service_queues:
		if facilities.has(c) and SERVICE_CAPACITY.has(facilities[c]):
			total+=maxi(0,queue_count(c)-SERVICE_CAPACITY[facilities[c]])
	return total

func update_signs():
	for c in service_labels:
		var label: Label3D=service_labels[c]
		var kind: String=facilities[c]
		if kind=="bin":
			label.text="垃圾桶 %d/6"%int(park.staff.bin_load.get(c,0))
			continue
		var count:=queue_count(c)
		label.text=SIGNS[kind]+"  %d/%d" % [count,SERVICE_CAPACITY[kind]]
		if kind=="education":label.text+=" 開放" if lesson_available(c) else " 下場"
		label.modulate=Color("ffd19a") if count>SERVICE_CAPACITY[kind] else Color("ffffff")
	for c in platform_labels:
		var count:=0
		for g in park.visitors:
			if g.state=="view" and g.destination==c and g.path.is_empty(): count+=1
		platform_labels[c].text="觀景台  %d" % count

func pose(g: Dictionary,dt: float,moving: bool,direction:=Vector3.ZERO,velocity:=1.7,floor_height:=.0825):
	if moving:
		g.walk_phase=fposmod(g.walk_phase+dt*velocity*TAU/(1.22*g.node.scale.x),TAU)
		if direction.length_squared()>0.0001:
			g.node.rotation.y=atan2(-direction.x,-direction.z)
	preload("res://ParkPeople.gd").step(g.node,g.walk_phase,moving,floor_height)

func approach_slot(g:Dictionary,point:Vector3,dt:float)->bool:
	var delta:Vector3=point-g.node.position
	var distance:=delta.length()
	if distance<.01:return true
	var stride:=minf(distance,dt*1.4)
	pose(g,stride/1.4,true,delta,1.4)
	g.node.position=g.node.position.move_toward(point,stride)
	return distance<=stride+.01

func walk_route(g:Dictionary,dt:float):
	var remaining:=dt
	var lane:=float(g.id%3-1)*.22
	while not g.path.is_empty():
		var c:Vector2i=g.path[0]
		var point:Vector3=park.construction.walk_world(c)+Vector3(lane,0,lane)
		if park.construction.curves.has(c) and g.path.size()>1 and g.has("bend_previous"):
			if g.get("bend_node")!=c:
				g.bend_node=c;g.bend_queue=park.construction.bend_points(g.bend_previous,c,g.path[1],lane)
			if not g.get("bend_queue",[]).is_empty():point=g.bend_queue[0]
		if park.aviary!=null and park.aviary.props.get(c)=="high_walk":point.y=1.45
		var distance:float=g.node.position.distance_to(point)
		if distance<=.001:
			if not g.get("bend_queue",[]).is_empty():
				g.bend_queue.pop_front()
				if not g.bend_queue.is_empty():continue
			g.bend_previous=c;g.erase("bend_node");g.erase("bend_queue")
			g.path.pop_front()
			continue
		if remaining<=0:return
		var velocity:=speed(c)
		var used:=minf(remaining,distance/velocity)
		pose(g,used,true,point-g.node.position,velocity)
		g.node.position=g.node.position.move_toward(point,velocity*used)
		remaining-=used
		if g.node.position.distance_to(point)>.001:return
		g.node.position=point
		if not g.get("bend_queue",[]).is_empty():
			g.bend_queue.pop_front()
			if not g.bend_queue.is_empty():continue
		g.bend_previous=c;g.erase("bend_node");g.erase("bend_queue")
		g.path.pop_front()

func speed(c: Vector2i) -> float:
	# Civic entrance boulevard is a faster, non-congested arrival corridor.
	return (4.2 if park.construction.entrance_cells.has(c) else 1.7)/maxf(1.0,float(occupancy.get(c,0))*0.4)

func admission_interval()->float:
	var base:float=clampf(5.8-attraction*0.025,3.3,5.8)*park.economy.arrival_factor()*(park.climate.arrival_multiplier() if park.climate!=null else 1.0)
	# Larger developed zoos can serve more paying visitors. Empty land, closed
	# gates, poor ratings and unaffordable prices cannot create revenue.
	if park.capacity.tier()==0:return base
	var occupied:Dictionary={}
	for view in views:
		if not view.animals.is_empty():occupied[view.key]=true
	var multiplier:=1.0+minf(2.2,maxi(0,occupied.size()-1)*.38)*clampf(attraction/60.0,.2,1.0)
	return maxf(1.2,base/multiplier)

func admission_capacity()->int:
	var road_cap:=12+maxi(0,reachable.size()-park.construction.entrance_cells.size()-12)/4
	if park.capacity.tier()==0:return mini(park.capacity.guest_limit(),road_cap)
	var occupied:Dictionary={}
	for v in views:
		if not v.animals.is_empty():occupied[v.key]=true
	var slots:=0
	for c in facilities:
		if not access(c).is_empty():slots+=int(SERVICE_CAPACITY.get(facilities[c],0))
	return mini(park.capacity.guest_limit(),road_cap+mini(slots,occupied.size()*2))

func step(dt: float):
	if dt<=0: return
	experience_time+=dt
	timer+=dt
	if timer>=1.0:
		timer=0.0
		refresh_views()
		update_scores()
		refresh_guide_labels()
	park.arrival-=dt
	if not park.crisis.closed() and park.arrival<=0 and park.visitors.size()<admission_capacity():
		park.arrival=admission_interval()
		spawn()
	occupancy.clear()
	for g in park.visitors:
		var c: Vector2i=park.construction.walk_cell(g.node.position)
		occupancy[c]=occupancy.get(c,0)+1
	rebuild_queues()
	for j in range(park.visitors.size()-1,-1,-1):
		var g: Dictionary=park.visitors[j]
		if g.get("entering_gate",false):
			var target:Vector3=park.construction.cell_world(START)
			if park.construction.walk_cell(g.node.position).x<park.construction.MIN:
				pose(g,dt,true,target-g.node.position,2.6)
				g.node.position=g.node.position.move_toward(target,2.6*dt)
				continue
			g.erase("entering_gate")
		if g.get("exiting_gate",false):
			var target:Vector3=park.construction.cell_world(START)-Vector3(2.4,0,0)
			pose(g,dt,true,target-g.node.position,2.6)
			g.node.position=g.node.position.move_toward(target,2.6*dt)
			if g.node.position.distance_to(target)>.03:continue
		if park.aquarium!=null and park.aquarium.step_guest(g,dt):continue
		var travelling_entry:bool=park.construction.entrance_cells.has(park.construction.walk_cell(g.node.position)) and g.state not in ["service","view","idle"]
		if not travelling_entry:g.age+=dt
		var current: Vector2i=park.construction.walk_cell(g.node.position)
		var exposure:float=park.climate.guest_discomfort(current) if park.climate!=null else 0.0
		for i in 4:
			var weather_rate:=1.0+exposure*(.5 if i==1 else .3 if i==3 else .0)
			g.needs[i]=maxf(0.0,g.needs[i]-DECAY[i]*dt*EXP.profile(g).decay[i]*(0.0 if travelling_entry else 1.0)*weather_rate)
		var need_min: float=g.needs.min()
		var e:=experience(g)
		var experience_dt:=0.0 if travelling_entry else dt
		e.time+=experience_dt
		e.clean+=park.staff.public_cleanliness(current)*experience_dt
		var scenery:float=scenery_at(current)
		e.scenery+=scenery*experience_dt
		if exposure>0:g.satisfaction=maxf(0.0,g.satisfaction-experience_dt*exposure*.08)
		# Scenic enjoyment is earned only while visiting the local area.
		g.satisfaction=clampf(g.satisfaction+experience_dt*maxf(0,scenery-40)*.002*EXP.profile(g).scenery-experience_dt*EXP.profile(g).comfort*(maxf(0,45-need_min)*0.025+maxi(0,occupancy.get(current,0)-3)*0.15+(100.0-park.staff.public_cleanliness(current))*.012),0,100)
		if is_instance_valid(park.transport) and park.transport.step_guest(g,dt):continue
		if not g.has("aquarium_tour") and not g.leave and g.state!="exit" and g.age>EXP.profile(g).stay+30.0:
			choose_exit(g)
		if g.state=="choose":
			if travelling_entry and not g.leave and g.path.is_empty():
				goal(g,Vector2i(-6,1),"arrival_walk")
			else:choose(g)
		if not g.path.is_empty():
			walk_route(g,dt)
			continue
		pose(g,dt,false)
		if g.state!="service": g.wait+=dt
		match g.state:
			"exit":
				if START.x==park.construction.MIN and park.construction.walk_cell(g.node.position)==START and not g.get("exiting_gate",false):
					g["exiting_gate"]=true
					continue
				rating=lerpf(rating,g.satisfaction,0.15)
				departed+=1
				record_departure(g)
				g.node.queue_free()
				park.visitors.remove_at(j)
			"view":
				if not g.has("view_slot"):
					var used:Dictionary={}
					for other in park.visitors:
						if other.state=="view" and other.destination==g.destination and other.has("view_slot"):used[other.view_slot]=true
					g.view_slot=g.id%9
					for seat in 9:
						var slot:int=(g.id+seat)%9
						if not used.has(slot):
							g.view_slot=slot
							break
				var center:Vector3=park.construction.walk_world(g.destination)
				if park.aviary!=null and park.aviary.props.get(g.destination)=="high_walk":center.y=1.45
				var offset:=Vector3(float(g.view_slot%3-1)*.48,0,float(floori(float(g.view_slot)/3.0)-1)*.42)
				# Visibility is sampled at the actual viewing tile. Visitors can
				# already see its animals while taking the last step to their spot.
				var settled:=approach_slot(g,center+offset,dt)
				if park.construction.walk_cell(g.node.position)!=g.destination:
					g.wait=maxf(0,g.wait-dt)
					continue
				var quality:=visible_quality(g)
				if quality>=0 and park.climate.active():quality=maxf(0.0,quality-exposure*12.0)
				if quality>=0:
					g.seen+=dt
					record_observation(g)
					g.satisfaction=clampf(g.satisfaction+dt*(quality-45.0)*0.025*EXP.profile(g).view,0,100)
					if g.seen>=1.2 and not g.paid and g.satisfaction>=45.0:
						g.paid=true
						var donation:=mini(g.budget,9 if quality>=25 else 4)
						g.budget-=donation
						park.cash+=donation
						park.ledger[1]+=donation
						e.spend+=donation
				if settled:face_view(g)
				if g.wait>=6.0+minf(4.0,maxf(0.0,quality-65)*.1):
					if g.seen<1.2:
						if observation(g).blocked:e.blocked+=1
						g.satisfaction=maxf(0.0,g.satisfaction-5.0)
						view_failures+=1
						var failed:Dictionary=g.get("failed_views",{})
						failed[[g.view_key,g.destination]]=true
						g.failed_views=failed
						var attempts:=0
						for k in failed:
							if k[0]==g.view_key:attempts+=1
						if attempts>=2:g.visited.append(g.view_key)
					else:g.visited.append(g.view_key)
					g.state="choose"
			"service":
				if not facilities.has(g.target):
					g.state="choose"
					continue
				var line: Array=service_queues.get(g.target,[])
				var rank:=line.find(g)
				if rank<0: continue
				var capacity: int=SERVICE_CAPACITY[facilities[g.target]]
				var center: Vector3=park.construction.walk_world(g.destination)
				var forward: Vector3=park.construction.cell_world(g.target)-center
				forward=forward.normalized()
				var side:=Vector3(-forward.z,0,forward.x)
				var slot:=mini(rank,8)
				var offset:=forward*(.60-.58*floorf(float(slot)/3.0))+side*(float(slot%3-1)*.48)
				# The ticket starts when the guest reaches the counter tile.
				# The final stride within that tile overlaps order preparation.
				var settled:=approach_slot(g,center+offset,dt)
				if settled:g.node.rotation.y=atan2(-forward.x,-forward.z)
				var education_job:bool=facilities[g.target]=="education"
				if rank<capacity and (not education_job or not g.get("lesson","").is_empty() or lesson_available(g.target)):
					if education_job and g.get("lesson","").is_empty(): g.lesson=education.get(g.target,"capybara")
					g.wait+=dt
					service_pose(g,facilities[g.target],settled)
					if g.wait>=(5.0 if education_job else 2.0):
						if not consume(g):
							var kind:=service_kind(facilities[g.target])
							var idx:=NEEDS.find(kind)
							if park.economy.GOODS.has(kind) and not park.economy.affordable(kind,g,g.needs[idx] if idx>=0 else 30.0):e.price_refused=int(e.get("price_refused",0))+1
							log_wait(g.target,g.queue_wait,false)
						g.state="choose"
						g.queue_ticket=0
				else:
					g.queue_wait+=dt
					e.wait+=dt
					if g.queue_wait>=14.0:
						g.abandons+=1
						log_wait(g.target,g.queue_wait,false)
						g.satisfaction=maxf(0,g.satisfaction-4.0)
						g.state="choose"
						g.queue_ticket=0
						g.skip_service=g.target
						g.skip_until=g.age+12.0
			"arrival_walk":g.state="choose"
			"roam","idle":
				if g.wait>=3.0:
					g.state="choose"

	visual_timer+=dt
	if visual_timer>=.5:
		visual_timer=0.0
		update_signs()

func snapshot() -> Dictionary:
	var people: Array=[]
	for g in park.visitors:
		var data: Dictionary={}
		for k in ["id","needs","budget","satisfaction","age","paid","visited","observed","services","abandons","leave"]:
			data[k]=g[k]
		data["position"]=park.construction.cell_world(g.aquarium_tour.path[0]) if g.has("aquarium_tour") else g.node.position
		data["aquarium_done"]=g.get("aquarium_done",false)
		if g.has("transit"):
			data["transit"]=g.transit.duplicate(true);data["transit_state"]=g.state
		data["transport_done"]=g.get("transport_done",false)
		data["entering_gate"]=g.get("entering_gate",false)
		data["exiting_gate"]=g.get("exiting_gate",false)
		data["extras"]=g.get("extras",[]).duplicate()
		data["type"]=EXP.type_of(g)
		data["experience"]=experience(g).duplicate(true)
		data["roamed"]=g.get("roamed",false)
		data["return_services"]=g.get("return_services",[]).duplicate()
		people.append(data)
	return {"facilities":facilities,"themes":themes,"platforms":platforms,"people":people,"next_id":next_id,"income":shop_income,"rating":rating,"departed":departed,"sightings":sightings,"satisfied":satisfied_departures,"service_visits":service_visits,"reports":reports.duplicate(true),"education":education.duplicate(),"directions":directions.duplicate(true),"experience_time":experience_time,"scores":scores.duplicate(),"score_initialized":score_initialized,"species_visits":species_visits.duplicate(),"point_visits":point_visits.duplicate(),"service_stats":service_stats.duplicate(true)}

func restore(data: Variant,legacy: Array):
	rebuild_network()
	# Old donation payments prove one successful sighting each, but not survey answers.
	sightings=maxi(0,int(park.ledger[1]/9))

	if data is Dictionary:
		for c in data.get("facilities",{}):
			if c is Vector2i and COST.has(data.facilities[c]) and valid_site(c):
				facilities[c]=data.facilities[c]
				themes[c]=preload("res://ParkBuildCatalog.gd").theme(data.get("themes",{}).get(c,"forest") if data.get("themes",{}) is Dictionary else "forest")
		var saved_platforms: Variant=data.get("platforms",{})
		if saved_platforms is Dictionary:
			for c in saved_platforms:
				if platforms.size()>=park.capacity.scaled_limit(PLATFORM_LIMIT): break
				if c is Vector2i and valid_platform(c):
					platforms[c]=true
		shop_income=maxi(0,data.get("income",0))
		rating=clampf(data.get("rating",70.0),0,100)
		departed=maxi(0,data.get("departed",0))
		sightings=maxi(sightings,nonnegative(data.get("sightings",0)))
		satisfied_departures=mini(departed,nonnegative(data.get("satisfied",0)))
		service_visits=nonnegative(data.get("service_visits",0))
		var old_reports: Variant=data.get("reports",[])
		if old_reports is Array:
			for row in old_reports:
				if reports.size()>=REPORT_LIMIT: break
				if not row is Dictionary or not row.get("rating") is int or not row.get("seen") is bool: continue
				var low: Array=[]
				if row.get("low") is Array:
					for kind in row.low:
						if kind in NEEDS and not low.has(kind): low.append(kind)
				reports.append({"rating":clampi(row.rating,0,100),"seen":row.seen,"low":low,"abandons":nonnegative(row.get("abandons",0)),"services":nonnegative(row.get("services",0)),"type":clampi(nonnegative(row.get("type",0)),0,5),"age":number(row.get("age"),0,150),"experience":restore_experience(row.get("experience",{}))})
				reports[-1].comment=comment(reports[-1])

		for entry in data.get("people",[]):
			if not entry is Dictionary or park.visitors.size()>=park.capacity.guest_limit():
				continue
			var g:=spawn(false)
			for k in ["id","needs","budget","satisfaction","age","paid","visited","observed","services","abandons","leave"]:
				if entry.has(k) and typeof(entry[k])==typeof(g[k]):
					if k=="needs" and (entry[k].size()!=4 or not entry[k].all(func(n): return n is float or n is int)):
						continue
					if k=="observed":
						g.observed=entry[k].filter(func(v):return v is String).slice(0,128)
					elif k in ["services","abandons"]: g[k]=nonnegative(entry[k])
					else: g[k]=entry[k]
			g.type=clampi(nonnegative(entry.get("type",posmod(g.id,3))),0,5)
			g.experience=restore_experience(entry.get("experience",{}))
			g.roamed=entry.get("roamed",false)==true
			var prior_return:Variant=entry.get("return_services",[])
			if prior_return is Array:g.return_services=prior_return.filter(func(k):return k in ["drink","bench"]).slice(0,2)
			g.aquarium_done=entry.get("aquarium_done",false)==true
			g.transport_done=entry.get("transport_done",false)==true
			if entry.get("transit") is Dictionary and entry.get("transit_state") in ["transport_walk","transport_queue","transport_ride"] and ["route","from","to"].all(func(k):return entry.transit.get(k) is int):
				g.transit=entry.transit.duplicate(true);g.state=entry.transit_state
			apply_style(g)
			g.extras=entry.get("extras",[]).filter(func(v):return v in ["souvenir","education"]) if entry.get("extras",[]) is Array else []
			var pos: Variant=entry.get("position")
			if pos is Vector3 and reachable.has(park.construction.walk_cell(pos)):
				g.node.position=pos
			elif pos is Vector3 and START.x==park.construction.MIN and pos.distance_to(park.construction.cell_world(START))<=2.6:
				g.node.position=pos
				g["entering_gate"]=entry.get("entering_gate",false)==true
				g["exiting_gate"]=entry.get("exiting_gate",false)==true
				if g.exiting_gate:g.state="exit"
				if not g.entering_gate and not g.exiting_gate:g.node.position=park.construction.cell_world(START)
			next_id=maxi(next_id,g.id+1)
		next_id=maxi(next_id,data.get("next_id",1))
		restore_extra(data)
	else:
		for entry in legacy:
			if not entry is Array or entry.size()<5 or park.visitors.size()>=12:
				continue
			var g:=spawn(false)
			if entry[0] is Vector3 and reachable.has(park.construction.walk_cell(entry[0])):
				g.node.position=entry[0]
			g.paid=entry[3]==true
			g.leave=entry[4]==true
	draw_facilities()
	refresh_views()

static func nonnegative(v: Variant) -> int:
	return clampi(v,0,2147483647) if v is int else 0

var scenery_cache:Dictionary={}

func scenery_at(c:Vector2i)->float:
	if scenery_cache.has(c): return scenery_cache[c]
	var variety:Dictionary={}
	var physical:Vector2i=park.construction.physical_cell(c)
	if park.habitat_art==null: return 40.0
	for x in range(-2,3):
		for y in range(-2,3):
			var kind:String=park.habitat_art.items.get(physical+Vector2i(x,y),"")
			if not kind.is_empty(): variety[kind]=true
			for r in park.construction.modules.get(physical+Vector2i(x,y),[]):variety[r.kind]=true
	var score:=minf(100,40.0+variety.size()*8.0)
	if scenery_cache.size()<512: scenery_cache[c]=score
	return score

func number(v:Variant,low:float,high:float)->float:
	return clampf(float(v),low,high) if (v is float or v is int) and is_finite(float(v)) else low

func restore_experience(value:Variant)->Dictionary:
	var e:=fresh_experience()
	if not value is Dictionary: return e
	for k in ["spend","views","blocked","services","education","price_refused","ticket_paid"]: e[k]=clampi(nonnegative(value.get(k,0)),0,100000)
	for k in ["quality","wait","scenery","clean","time"]: e[k]=number(value.get(k),0,20000)
	for k in ["species","active"]:
		if value.get(k) is Array: e[k]=value[k].filter(func(v):return SPECIES.has(v)).slice(0,SPECIES.size())
	if value.get("used") is Array: e.used=value.used.filter(func(v):return v in ["food","drink","toilet","bench","education","souvenir"]).slice(0,6)
	if value.get("places") is Array: e.places=value.places.filter(func(v):return v is Vector2i).slice(0,24)
	return e

func log_wait(c:Vector2i,seconds:float,success:bool):
	var row:Dictionary=service_stats.get(c,{"visits":0,"attempts":0,"wait":0.0})
	row.attempts=mini(1000000,row.attempts+1)
	row.visits=mini(row.attempts,row.visits+int(success))
	row.wait=minf(14000000.0,row.wait+seconds)
	service_stats[c]=row

func log_service(g:Dictionary,kind:String):
	var e:=experience(g)
	e.services+=1
	if not e.used.has(kind): e.used.append(kind)
	e.spend+=int(g.get("last_purchase",0))
	g.erase("last_purchase")
	park.economy.service_completed(g.target,g.satisfaction,kind)
	log_wait(g.target,g.queue_wait,true)

func lesson_available(c:Vector2i)->bool:
	# Starts in the first eight seconds of each 18-second cycle.
	return facilities.get(c)=="education" and SPECIES.has(education.get(c,"")) and fmod(experience_time,18.0)<8.0

func set_education(c:Vector2i,key:String)->bool:
	if facilities.get(c)!="education" or not SPECIES.has(key):return false
	education[c]=key
	return true

func lesson_text(c:Vector2i)->String:
	return EXP.lesson(education.get(c,""))

func guide_options()->Dictionary:
	var out:Dictionary={"exit":"園區出口","food":"餐飲區","toilet":"廁所","bench":"休憩區","habitat:starter":"原棲地"}
	for v in views:
		if v.key!="starter" and not v.animals.is_empty():
			out["habitat:"+v.key]="棲地 "+SPECIES[park.population.records[v.animals[0]].species].name+" "+v.key
	return out

func set_direction(c:Vector2i,target:String)->bool:
	if park.habitat_art.items.get(c)!="sign" or access(c).is_empty() or not guide_options().has(target):return false
	directions[c]=target
	guide_routes.clear()
	refresh_guide_labels()
	return true

func guide_destination(c:Vector2i,target:String)->Variant:
	var key:Array=[c,target]
	if guide_routes.has(key):return guide_routes[key]
	var candidates:Array=[]
	if target=="exit":candidates.append(START)
	elif target.begins_with("habitat:"):
		for view in views:
			if view.key==target.trim_prefix("habitat:"): candidates.append(view.cell)
	else:
		for f in facilities:
			if service_kind(facilities[f])==target: candidates.append_array(access(f))
	var best:Variant=null
	var best_distance:=INF
	for entry in access(c):
		for n in candidates:
			if not reachable.has(n): continue
			# Public graph is connected by construction; Euclidean prefilter suffices here.
			var dist:=Vector2(entry-n).length()
			if dist<best_distance: best_distance=dist; best=n
	if guide_routes.size()<256:guide_routes[key]=best
	return best

func guide_bonus(from:Vector2i,kind:String,cell:Vector2i,view_key:String)->float:
	var goal_key:="habitat:"+view_key if kind=="habitat" else kind
	for x in range(-2,3):
		for y in range(-2,3):
			var c:=from+Vector2i(x,y)
			if directions.get(c,"")!=goal_key or park.habitat_art.items.get(c)!="sign" or access(c).is_empty(): continue
			var dest:Variant=guide_destination(c,goal_key)
			if dest!=null and (dest==cell or (kind!="habitat" and access(cell).has(dest))): return 5.0
	return 0.0

func refresh_guide_labels():
	if park.habitat_art==null:return
	for c in guide_labels.keys():
		if not directions.has(c) or park.habitat_art.items.get(c)!="sign":
			guide_labels[c].queue_free()
			guide_labels.erase(c)
	for c in directions.keys():
		if park.habitat_art.items.get(c)!="sign":
			directions.erase(c)
			continue
		var dest:Variant=guide_destination(c,directions[c])
		if not guide_labels.has(c):
			var label:=Label3D.new()
			label.font_size=32
			label.pixel_size=.009
			label.outline_size=6
			label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
			label.position=park.construction.cell_world(c)+Vector3.UP*1.65
			add_child(label)
			guide_labels[c]=label
		var label:Label3D=guide_labels[c]
		var names:Dictionary={"exit":"EXIT","food":"FOOD","toilet":"WC","bench":"REST"}
		var text:String=names.get(directions[c],"ZOO")
		var arrow:="X"
		if dest!=null:
			var entries:=access(c)
			if not entries.is_empty():
				var path:=route(entries[0],dest)
				if path.size()>1:
					var delta:Vector2i=path[1]-path[0]
					arrow="E" if delta.x>0 else "W" if delta.x<0 else "S" if delta.y>0 else "N"
				elif path.size()==1:arrow="HERE"
		label.text=text+" "+arrow

func apply_style(g:Dictionary):
	var t:=EXP.type_of(g)
	g.node.scale=Vector3.ONE*(.72 if t==3 and posmod(floori(float(g.id)/6),2)==0 else 1.0)
	preload("res://ParkPeople.gd").dress(g.node,t)

func face_view(g:Dictionary):
	var sample:=observation(g)
	if sample.index<0:return
	var delta:Vector3=park.animals[sample.index].position-g.node.position
	if delta.length_squared()>.001:g.node.rotation.y=atan2(-delta.x,-delta.z)
	if EXP.type_of(g)==4:
		for limb in ["ArmL","ArmR"]:
			var arm:Node3D=g.node.get_node(limb)
			arm.rotation.x=1.23
			arm.rotation.z=.205 if limb=="ArmL" else -.205
			arm.get_child(0).rotation.x=1.62
		var camera:Node3D=g.node.get_node_or_null("GuestCamera")
		if camera!=null:camera.position=Vector3(0,1.55+.0825/g.node.scale.y+sin(g.wait*4)*.008,-.286)

func service_pose(g:Dictionary,kind:String,active:bool):
	if not active or g.node.get_meta("crowd_far",false):return
	if kind in ["bench","pavilion"]:
		# Let the passenger bend at the hips without moving its navigation root.
		for part in g.node.get_children():
			if part is Node3D and part.has_meta("costume"):part.position.y-=.334
		for limb in ["LegL","LegR"]:
			var leg:Node3D=g.node.get_node(limb)
			leg.rotation.x=1.42
			leg.get_child(0).rotation.x=-1.42
			leg.get_child(0).get_child(0).rotation.x=0.
	elif kind in ["food","drink","restaurant"]:
		g.node.get_node("ArmR").rotation.x=.96+sin(g.wait*7)*.16
		g.node.get_node("ArmR").get_child(0).rotation.x=1.97
	elif kind=="education":
		g.node.get_node("ArmL").rotation.x=.3

func update_scores():
	var welfare:=0.0
	var env:=0.0
	for i in park.animals.size():
		welfare+=park.welfare.overall(park.welfare_scores(i))
		env+=float(park.ecology.report(i).score)
	welfare/=maxi(1,park.animals.size())
	env/=maxi(1,park.animals.size())
	var view_sum:=0.0
	var n:=mini(24,views.size())
	for i in n:
		var v:Dictionary=views[(i+floori(experience_time)*24)%views.size()]
		view_sum+=maxf(0,view_sample(v).quality)
	var live_view:=view_sum/maxi(1,n)
	var quality_sum:=0.0
	var view_count:=0
	var clean_sum:=0.0
	var scenery_sum:=0.0
	var time_sum:=0.0
	var service_sum:=0.0
	var education_count:=0
	var sample_count:=0
	for r in reports:
		var e:Dictionary=r.get("experience",{})
		if e.get("time",0)<=0:continue
		quality_sum+=e.get("quality",0)
		view_count+=e.get("views",0)
		clean_sum+=e.get("clean",0)
		scenery_sum+=e.get("scenery",0)
		time_sum+=e.time
		service_sum+=clampf(55+mini(45,e.get("used",[]).size()*15)-r.low.size()*23-r.abandons*12,0,100)
		education_count+=e.get("education",0)
		sample_count+=1
	var comfort:=0.0
	for c in reachable: comfort+=park.staff.public_cleanliness(c)
	comfort/=maxi(1,reachable.size())
	var public_scene:=scenery_at(VIEW)
	var numbers:Array=[live_view,welfare,(env+public_scene)*.5,0.0,comfort,minf(45,park.research.released*5+park.research.conservation*2)]
	if sample_count>0:
		numbers[0]=live_view*.45+quality_sum/maxi(sample_count,view_count)*.55
		numbers[2]=env*.5+scenery_sum/maxf(1,time_sum)*.5
		numbers[3]=service_sum/sample_count
		numbers[4]=comfort*.4+clean_sum/maxf(1,time_sum)*.6
		numbers[5]=minf(100,numbers[5]+education_count*65.0/sample_count)
	for i in 6: scores[i]=clampf(lerpf(float(scores[i]),float(numbers[i]),.18) if score_initialized else numbers[i],0,100)
	score_initialized=true
	attraction=clampf(EXP.overall(scores)*.78+rating*.17+park.research.reputation*.05,0,100)

func stars()->float:
	return EXP.overall(scores)/20.0

func statistics()->Dictionary:
	var types:Array=[0,0,0,0,0,0]
	for g in park.visitors:types[EXP.type_of(g)]+=1
	var time:=0.0
	var spend:=0.0
	var count:=0
	var reasons:Dictionary={}
	for row in reports:
		var e:Dictionary=row.get("experience",{})
		if e.get("time",0)>0:
			time+=row.get("age",0)
			spend+=e.get("spend",0)
			count+=1
		for need in row.low:reasons[need]=reasons.get(need,0)+1
		if row.abandons>0:reasons["queue"]=reasons.get("queue",0)+1
		if not row.seen:reasons["view"]=reasons.get("view",0)+1
	return {"types":types,"age":time/maxi(1,count),"spend":spend/maxi(1,count),"sample":count,"reasons":reasons}

func restore_extra(data:Dictionary):
	var saved:Variant=data.get("education",{})
	for c in facilities:
		if facilities[c]=="education":education[c]=saved.get(c,"capybara") if saved is Dictionary and SPECIES.has(saved.get(c,"")) else "capybara"
	saved=data.get("directions",{})
	if saved is Dictionary:
		for c in saved:
			if c is Vector2i and park.habitat_art.items.get(c)=="sign" and saved[c] is String and saved[c].length()<64:directions[c]=saved[c]
	experience_time=number(data.get("experience_time"),0,1.0e9)
	saved=data.get("scores",[])
	if saved is Array and saved.size()==6:
		for i in 6:scores[i]=number(saved[i],0,100)
		score_initialized=data.get("score_initialized",false)==true
	for k in ["species_visits","point_visits","service_stats"]:
		saved=data.get(k,{})
		if not saved is Dictionary:continue
		for c in saved:
			if k=="species_visits" and SPECIES.has(c):species_visits[c]=nonnegative(saved[c])
			elif k=="point_visits" and c is Vector2i and park.construction.within_cell(c) and point_visits.size()<256:point_visits[c]=nonnegative(saved[c])
			elif k=="service_stats" and facilities.has(c) and saved[c] is Dictionary:
				var row:Dictionary=saved[c]
				service_stats[c]={"attempts":nonnegative(row.get("attempts",0)),"visits":mini(nonnegative(row.get("visits",0)),nonnegative(row.get("attempts",0))),"wait":number(row.get("wait"),0,14000000)}
	refresh_guide_labels()
