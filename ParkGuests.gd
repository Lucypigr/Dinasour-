extends Node3D
## Public-road graph. Animal habitats and staff gates are never guest routes.
const START := Vector2i(-6,1)
const VIEW := Vector2i(1,1)
const DIRS := [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]
const COST := {"food":45,"drink":35,"toilet":30,"bench":15,"bin":12,"restaurant":90,"souvenir":55,"pavilion":38,"education":48}
const PLATFORM_COST := 38
const PLATFORM_LIMIT := 24
const SERVICE_CAPACITY := {"food":1,"drink":1,"toilet":1,"bench":2,"restaurant":4,"souvenir":2,"pavilion":4,"education":3}
const PRICE := {"food":6,"drink":4,"toilet":0,"bench":0}
const LABEL := {"food":"餐飲","drink":"飲料","toilet":"廁所","bench":"座椅","bin":"垃圾桶","restaurant":"大型餐廳","souvenir":"紀念品店","pavilion":"休憩亭","education":"動物解說站"}
const SIGNS={"food":"FOOD","drink":"CAFE","toilet":"WC","bench":"REST","restaurant":"DINING","souvenir":"GIFTS","pavilion":"PAVILION","education":"INFO"}
const NEEDS := ["food","drink","toilet","bench"]
const DECAY := [0.65,0.85,0.62,0.48]
var park: Node
var reachable := {}
var cache := {}
var facilities := {}
var platforms := {}
var service_queues := {}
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
	return (park.staff.starter_road(c) or park.construction.public_path(c)) and park.habitats.region_at(c)<0

func neighbors(c: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i]=[]
	for d: Vector2i in DIRS:
		var n:=c+d
		if road(n) and not park.construction.fences.has(park.habitats.edge(c,n)):
			out.append(n)
	return out

func rebuild_network():
	cache.clear()
	reachable.clear()
	var queue: Array[Vector2i]=[START]
	reachable[START]=true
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
			if cache.size()>=128:
				cache.clear()
			cache[key]=path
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
	return park.construction.within_cell(c) and not park.construction.protected_path(c) and park.construction.flat_cell(c) and not park.staff.road(c) and (park.habitat_art==null or not park.habitat_art.items.has(c)) and park.habitats.region_at(c)<0 and not access(c).is_empty()

func valid_platform(c: Vector2i) -> bool:
	if not reachable.has(c):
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
		if platforms.has(c) or platforms.size()>=PLATFORM_LIMIT or not valid_platform(c) or park.cash<PLATFORM_COST:
			return false
		platforms[c]=true
		park.cash-=PLATFORM_COST
		park.ledger[2]+=PLATFORM_COST
		draw_facilities()
		refresh_views()
		return true
	if (kind=="bin" and facilities.values().count("bin")>=24) or not COST.has(kind) or facilities.has(c) or not valid_site(c) or park.cash<COST[kind]:
		return false
	facilities[c]=kind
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
	for c in facilities:
		if not valid_site(c):
			return false
	for c in platforms:
		if not valid_platform(c):
			return false
	for g in park.visitors:
		if not reachable.has(park.construction.cell(g.node.position)):
			return false
	return true

func reconcile():
	rebuild_network()
	draw_facilities()
	for g in park.visitors:
		g.state="choose"
		g.path=[]
		g.wait=0.0
		g.queue_ticket=0
		g.queue_wait=0.0
	service_queues.clear()

func refresh_views():
	views.clear()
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
					if reachable.has(n) and park.construction.fences.has(park.habitats.edge(c,n)) and park.construction.transparency(park.habitats.edge(c,n))>.1 and not cells.has(n):
						cells.append(n)
			regions[key]={"animals":[],"cells":cells}
		regions[key].animals.append(i)
	for key in regions:
		var group: Dictionary=regions[key]
		for c in group.cells:
			if reachable.has(c):
				views.append({"key":key,"cell":c,"animals":group.animals,"platform":platforms.has(c)})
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
	attraction=clampf(15.0+total*0.6+facilities.size()*3.0+platforms.size()*2.0+rating*0.15+maxi(0,diversity.size()-1)*4.0,0,100)

func sign_at(p: Vector3,caption: String) -> Label3D:
	var label:=Label3D.new()
	label.text=caption
	label.font_size=42
	label.pixel_size=.006
	label.outline_size=8
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.position=p
	geometry.add_child(label)
	return label

func draw_facilities():
	service_labels.clear()
	platform_labels.clear()
	for n in geometry.get_children():
		geometry.remove_child(n)
		n.queue_free()
	for c in facilities:
		var p: Vector3=park.construction.cell_world(c)
		var kind: String=facilities[c]
		if kind in ["restaurant","souvenir","pavilion","education"]:
			var n:=Node3D.new()
			geometry.add_child(n)
			n.position=p
			var model=preload("res://ParkSceneryModels.gd")
			if kind=="pavilion":
				model.draw(park,n,"canopy",themes.get(c,"forest"))
				model.draw(park,n,"seat",themes.get(c,"forest"))
			elif kind=="education":
				model.draw(park,n,"arch",themes.get(c,"forest"))
				model.draw(park,n,"sign",themes.get(c,"forest"))
			else:
				var palette:Array=preload("res://ParkBuildCatalog.gd").PALETTES[themes.get(c,"forest")]
				park.shape(n,Vector3(0,.65,0),Vector3(1.7,1.3,1.6),palette[2])
				for x in [-.46,.46]:
					var r:MeshInstance3D=park.shape(n,Vector3(x,1.5,0),Vector3(1.08,.15,1.9),palette[1])
					r.rotation.z=-signf(x)*.28
				park.shape(n,Vector3(0,.48,.82),Vector3(.52,.95,.06),palette[0])
				for x in [-.61,.61]:
					park.shape(n,Vector3(x,.77,.83),Vector3(.36,.52,.065),"88b9b7")
				park.shape(n,Vector3(0,1.06,.99),Vector3(1.7,.12,.45),palette[1])
				for x in [-.6,0,.6]: park.shape(n,Vector3(x,.25,.98),Vector3(.31,.44,.28),palette[0],kind=="souvenir")
			service_labels[c]=sign_at(p+Vector3.UP*2.0,SIGNS[kind])
			continue
		if kind=="bin":
			park.shape(geometry,p+Vector3.UP*.38,Vector3(.50,.70,.50),"58746b")
			park.shape(geometry,p+Vector3.UP*.76,Vector3(.61,.10,.61),"374a42")
			park.shape(geometry,p+Vector3(0,.61,.26),Vector3(.30,.12,.04),"263b33")
			service_labels[c]=sign_at(p+Vector3.UP*1.0,"BIN")
			continue
		service_labels[c]=sign_at(p+Vector3.UP*(1.2 if kind=="bench" else 1.95),SIGNS[kind])
		if kind=="bench":
			park.shape(geometry,p+Vector3(0,0.35,0),Vector3(1.4,0.15,0.5),"bd8955")
			park.shape(geometry,p+Vector3(0,0.65,0.22),Vector3(1.4,0.5,0.12),"bd8955")
			for x in [-0.5,0.5]:
				park.shape(geometry,p+Vector3(x,0.15,0),Vector3(0.12,0.3,0.45),"4e6558")
		else:
			var color: String={"food":"be8052","drink":"538c9c","toilet":"96aba0"}[kind]
			var palette:Array=preload("res://ParkBuildCatalog.gd").PALETTES[themes.get(c,"forest")]
			if themes.get(c,"forest")!="forest": color=palette[2]
			park.shape(geometry,p+Vector3(0,0.65,0),Vector3(1.5,1.3,1.4),color)
			park.shape(geometry,p+Vector3(0,.12,0),Vector3(1.65,.22,1.55),"91816c")
			park.shape(geometry,p+Vector3(0,1.38,0),Vector3(1.82,0.18,1.72),palette[1])
			park.shape(geometry,p+Vector3(0,1.51,0),Vector3(1.65,0.12,1.54),"b5a78c")
			var entrances:=access(c)
			if entrances.is_empty(): continue
			var toward: Vector2i=entrances[0]-c
			var face:=Vector3(toward.x,0,toward.y)
			var size:=Vector3(0.75,0.65,0.06) if toward.y!=0 else Vector3(0.06,0.65,0.75)
			park.shape(geometry,p+face*0.76+Vector3.UP*0.7,size,"253c38")
			var side:=Vector3(-face.z,0,face.x)
			if kind!="toilet":
				park.shape(geometry,p+face*.86+Vector3.UP*.39,Vector3(1.08,.12,.38) if toward.y!=0 else Vector3(.38,.12,1.08),"d4b28a")
				for j in 5:
					park.shape(geometry,p+face*.96+side*((j-2)*.26)+Vector3.UP*1.23,Vector3(.25,.10,.55) if toward.y!=0 else Vector3(.55,.10,.25),color if j%2==0 else "e8d6b5")
			else:
				park.shape(geometry,p+face*.79+Vector3.UP*.95,Vector3(.20,.20,.06) if toward.y!=0 else Vector3(.06,.20,.20),"d9e5e0")

			# Windows and corner trim give each miniature kiosk a readable facade.
			for side_offset in [-.62,.62]:
				park.shape(geometry,p+face*.72+side*side_offset+Vector3.UP*.74,Vector3(.10,1.02,.10),"e4d3ac")
			if kind=="food" or kind=="drink":
				for j in 3:
					park.shape(geometry,p+face*.8+side*((j-1)*.22)+Vector3.UP*.52,Vector3(.11,.18,.11),"e9b35a" if kind=="food" else "c2e2df")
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
		platform_labels[c]=sign_at(p+Vector3.UP*2.15,"VIEW")

func spawn(charge: bool=true) -> Dictionary:
	if charge and (park.crisis.closed() or not park.economy.admit()):
		return {}
	var id:=next_id
	next_id+=1
	var node: Node3D=park.visitor()
	node.position=park.construction.cell_world(START)
	var g: Dictionary={"id":id,"node":node,"needs":[78.0+id%4*4,68.0+id%5*5,75.0,85.0],"budget":16+id%5*3,"satisfaction":70.0,"age":0.0,"paid":false,"visited":[],"observed":[],"services":0,"abandons":0,"leave":false,"state":"choose","path":[],"wait":0.0,"seen":0.0,"target":START,"destination":START,"view_key":"","queue_ticket":0,"queue_wait":0.0,"walk_phase":0.0,"skip_service":START,"skip_until":0.0}
	park.visitors.append(g)
	if charge:
		var ticket: int=park.economy.price("ticket")
		park.cash+=ticket
		park.ledger[0]+=ticket
		g.budget=maxi(0,g.budget+4-ticket)
		g.satisfaction=clampf(g.satisfaction-float(maxi(0,ticket-4))*1.5,0,100)
	return g

func goal(g: Dictionary,c: Vector2i,state: String) -> bool:
	var p: Array=route(park.construction.cell(g.node.position),c)
	if p.is_empty():
		return false
	g.path=p
	g.destination=c
	g.state=state
	g.wait=0.0
	g.seen=0.0
	g.queue_ticket=0
	g.queue_wait=0.0
	return true

func choose(g: Dictionary):
	var from: Vector2i=park.construction.cell(g.node.position)
	if g.leave or g.age>=85.0:
		g.leave=true
		goal(g,START,"exit")
		return
	var best_score:=0.0
	var spot:=START
	var target:=START
	for c in facilities:
		if c==g.skip_service and g.age<g.skip_until: continue
		var kind: String=service_kind(facilities[c])
		var idx: int=NEEDS.find(kind)
		if idx<0:
			if kind not in ["souvenir","education"] or g.get("extras",[]).has(kind) or g.age<20 or (kind=="souvenir" and not park.economy.can_buy(kind,g,30)): continue
			for n in access(c):
				var score:float=12.0-Vector2(from-n).length()*.5
				if score>best_score:
					best_score=score
					spot=n
					target=c
			continue
		if g.needs[idx]>=60.0 or not park.economy.can_buy(kind,g,g.needs[idx]):
			continue
		for n in access(c):
			var score: float=60.0-g.needs[idx]-Vector2(from-n).length()*0.5-service_queues.get(c,[]).size()*4.0
			if score>best_score:
				best_score=score
				spot=n
				target=c
	if best_score>0 and goal(g,spot,"service"):
		g.target=target
		return
	var best:=INF
	var pick: Dictionary={}
	for view in views:
		if g.visited.has(view.key):
			continue
		var score:=Vector2(from-view.cell).length()+float(occupancy.get(view.cell,0))*0.75-(3.0 if view.platform else 0.0)-interest(g,view)*4.0
		if score<best:
			best=score
			pick=view
	if not pick.is_empty() and goal(g,pick.cell,"view"):
		g.view_key=pick.key
		return
	# Roam the promenade briefly after sightseeing so needs have time to develop.
	if g.age<38.0 and from!=VIEW and goal(g,VIEW,"roam"):
		return
	if g.age<38.0:
		g.state="idle"
		g.wait=0.0
	else:
		g.leave=true
		goal(g,START,"exit")

func preference(g: Dictionary) -> String:
	return ["恐龍迷","動物迷","休閒客"][posmod(g.id,3)]

func interest(g: Dictionary,view: Dictionary) -> float:
	var pref:=posmod(g.id,3)
	if pref==2: return .5 if view.platform else 0.0
	for i in view.animals:
		if i<0 or i>=park.population.records.size(): continue
		var dinosaur: bool=park.population.records[i].species in park.research.DINOS
		if (pref==0 and dinosaur) or (pref==1 and not dinosaur): return 1.0
	return 0.0

func visible_quality(g: Dictionary) -> float:
	var best:=-1.0
	for view in views:
		if view.key!=g.view_key or view.cell!=g.destination:
			continue
		for i in view.animals:
			if park.animals[i].position.distance_to(g.node.position)<=(6.0 if view.platform else 4.5):
				var quality: float=(park.welfare.overall(park.welfare_scores(i))+park.staff.cleanliness(i))*0.5
				var active: bool=park.players[i].current_animation in ["social","eat","drink","run","forage"]
				best=maxf(best,clampf(quality+interest(g,view)*4.0+(2.0 if active else 0.0),0,100))
	return best

func record_observation(g: Dictionary):
	if g.seen<1.2 or g.view_key.is_empty() or g.observed.has(g.view_key): return
	g.observed.append(g.view_key)
	sightings+=1

func record_departure(g: Dictionary):
	var happy: bool=g.satisfaction>=75
	if happy: satisfied_departures+=1
	var low: Array=[]
	for i in NEEDS.size():
		if g.needs[i]<45: low.append(NEEDS[i])
	reports.push_front({"rating":floori(clampf(g.satisfaction,0,100)),"seen":g.paid or not g.observed.is_empty(),"low":low,"abandons":g.abandons,"services":g.services,"type":posmod(g.id,3)})
	if reports.size()>REPORT_LIMIT: reports.pop_back()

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
	if not facilities.has(g.target) or not access(g.target).has(g.destination) or not g.path.is_empty() or park.construction.cell(g.node.position)!=g.destination:
		return false
	var kind: String=service_kind(facilities[g.target])
	var idx: int=NEEDS.find(kind)
	if idx<0:
		if kind not in ["souvenir","education"] or g.get("extras",[]).has(kind): return false
		if kind=="souvenir" and not park.economy.sale("souvenir",g,30.0): return false
		if not g.has("extras"): g.extras=[]
		g.extras.append(kind)
		g.satisfaction=minf(100,g.satisfaction+8)
		g.services+=1
		service_visits+=1
		return true
	if not park.economy.can_buy(kind,g,g.needs[idx]) or g.needs[idx]>=60.0:
		return false
	if not park.economy.sale(kind,g,g.needs[idx]):
		return false
	g.needs[idx]=minf(100.0,g.needs[idx]+55.0)
	g.satisfaction=minf(100.0,g.satisfaction+maxf(1.0,8.0-float(maxi(0,park.economy.price(kind)-PRICE[kind]))))
	g.services+=1
	service_visits+=1
	return true

func queue_count(c: Vector2i) -> int:
	return service_queues.get(c,[]).filter(func(g): return g.state=="service" and g.target==c).size()

func rebuild_queues():
	service_queues.clear()
	for g in park.visitors:
		if g.state!="service" or not g.path.is_empty() or not facilities.has(g.target) or park.construction.cell(g.node.position)!=g.destination:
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
			label.text="BIN %d/6"%int(park.staff.bin_load.get(c,0))
			continue
		var count:=queue_count(c)
		label.text=SIGNS[kind]+"  %d/%d" % [count,SERVICE_CAPACITY[kind]]
		label.modulate=Color("ffd19a") if count>SERVICE_CAPACITY[kind] else Color("ffffff")
	for c in platform_labels:
		var count:=0
		for g in park.visitors:
			if g.state=="view" and g.destination==c and g.path.is_empty(): count+=1
		platform_labels[c].text="VIEW  %d" % count

func pose(g: Dictionary,dt: float,moving: bool,direction:=Vector3.ZERO):
	if moving:
		g.walk_phase+=dt*10.0
		if direction.length_squared()>0.0001:
			g.node.rotation.y=atan2(-direction.x,-direction.z)
	var swing:=sin(g.walk_phase)*.55 if moving else 0.0
	for limb in ["LegL","LegR","ArmL","ArmR"]:
		var part: Node3D=g.node.get_node_or_null(limb)
		if part!=null:
			part.rotation.x=swing*(1.0 if limb in ["LegL","ArmR"] else -1.0)

func speed(c: Vector2i) -> float:
	return 1.7/maxf(1.0,float(occupancy.get(c,0))*0.4)

func step(dt: float):
	timer+=dt
	if timer>=1.0:
		timer=0.0
		refresh_views()
	park.arrival-=dt
	if not park.crisis.closed() and park.arrival<=0 and park.visitors.size()<mini(24,12+maxi(0,reachable.size()-12)/4):
		park.arrival=clampf(5.8-attraction*0.025,3.3,5.8)
		spawn()
	occupancy.clear()
	for g in park.visitors:
		var c: Vector2i=park.construction.cell(g.node.position)
		occupancy[c]=occupancy.get(c,0)+1
	rebuild_queues()
	for j in range(park.visitors.size()-1,-1,-1):
		var g: Dictionary=park.visitors[j]
		g.age+=dt
		for i in 4:
			g.needs[i]=maxf(0.0,g.needs[i]-DECAY[i]*dt)
		var current: Vector2i=park.construction.cell(g.node.position)
		var need_min: float=g.needs.min()
		g.satisfaction=clampf(g.satisfaction-dt*(maxf(0,45-need_min)*0.025+maxi(0,occupancy.get(current,0)-3)*0.15+(100.0-park.staff.public_cleanliness(current))*.012),0,100)
		if g.state=="choose":
			choose(g)
		if not g.path.is_empty():
			var c: Vector2i=g.path[0]
			var lane:=float(g.id%3-1)*0.22
			var p: Vector3=park.construction.cell_world(c)+Vector3(lane,0,lane)
			pose(g,dt,true,p-g.node.position)
			g.node.position=g.node.position.move_toward(p,speed(c)*dt)
			if g.node.position.distance_to(p)<0.025:
				g.path.pop_front()
			continue
		pose(g,dt,false)
		if g.state!="service": g.wait+=dt
		match g.state:
			"exit":
				rating=lerpf(rating,g.satisfaction,0.15)
				departed+=1
				record_departure(g)
				g.node.queue_free()
				park.visitors.remove_at(j)
			"view":
				if platforms.has(g.destination):
					var center: Vector3=park.construction.cell_world(g.destination)
					var offset:=Vector3(float(g.id%3-1)*.48,0,float(floori(float(g.id)/3.0)%3-1)*.42)
					g.node.position=g.node.position.move_toward(center+offset,dt*1.4)
				var quality:=visible_quality(g)
				if quality>=0:
					g.seen+=dt
					record_observation(g)
					g.satisfaction=clampf(g.satisfaction+dt*(quality-45.0)*0.025,0,100)
					if g.seen>=1.2 and not g.paid and g.satisfaction>=45.0:
						g.paid=true
						park.cash+=9
						park.ledger[1]+=9
				if g.wait>=6.0:
					if g.seen<1.2:
						g.satisfaction=maxf(0.0,g.satisfaction-5.0)
					g.visited.append(g.view_key)
					g.state="choose"
			"service":
				if not facilities.has(g.target):
					g.state="choose"
					continue
				var line: Array=service_queues.get(g.target,[])
				var rank:=line.find(g)
				if rank<0: continue
				var capacity: int=SERVICE_CAPACITY[facilities[g.target]]
				var center: Vector3=park.construction.cell_world(g.destination)
				var forward: Vector3=park.construction.cell_world(g.target)-center
				forward=forward.normalized()
				var side:=Vector3(-forward.z,0,forward.x)
				var slot:=mini(rank,8)
				var offset:=forward*(.60-.58*floorf(float(slot)/3.0))+side*(float(slot%3-1)*.48)
				g.node.position=g.node.position.move_toward(center+offset,dt*1.4)
				g.node.rotation.y=atan2(-forward.x,-forward.z)
				if rank<capacity:
					g.wait+=dt
					if g.wait>=2.0:
						consume(g)
						g.state="choose"
						g.queue_ticket=0
				else:
					g.queue_wait+=dt
					if g.queue_wait>=14.0:
						g.abandons+=1
						g.satisfaction=maxf(0,g.satisfaction-4.0)
						g.state="choose"
						g.queue_ticket=0
						g.skip_service=g.target
						g.skip_until=g.age+12.0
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
		data["position"]=g.node.position
		data["extras"]=g.get("extras",[]).duplicate()
		people.append(data)
	return {"facilities":facilities,"themes":themes,"platforms":platforms,"people":people,"next_id":next_id,"income":shop_income,"rating":rating,"departed":departed,"sightings":sightings,"satisfied":satisfied_departures,"service_visits":service_visits,"reports":reports.duplicate(true)}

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
				if platforms.size()>=PLATFORM_LIMIT: break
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
				reports.append({"rating":clampi(row.rating,0,100),"seen":row.seen,"low":low,"abandons":nonnegative(row.get("abandons",0)),"services":nonnegative(row.get("services",0)),"type":clampi(nonnegative(row.get("type",0)),0,2)})

		for entry in data.get("people",[]):
			if not entry is Dictionary or park.visitors.size()>=24:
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
			g.extras=entry.get("extras",[]).filter(func(v):return v in ["souvenir","education"]) if entry.get("extras",[]) is Array else []
			var pos: Variant=entry.get("position")
			if pos is Vector3 and reachable.has(park.construction.cell(pos)):
				g.node.position=pos
			next_id=maxi(next_id,g.id+1)
		next_id=maxi(next_id,data.get("next_id",1))
	else:
		for entry in legacy:
			if not entry is Array or entry.size()<5 or park.visitors.size()>=12:
				continue
			var g:=spawn(false)
			if entry[0] is Vector3 and reachable.has(park.construction.cell(entry[0])):
				g.node.position=entry[0]
			g.paid=entry[3]==true
			g.leave=entry[4]==true
	draw_facilities()
	refresh_views()

static func nonnegative(v: Variant) -> int:
	return clampi(v,0,2147483647) if v is int else 0
