extends Node3D
## Public-road graph. Animal habitats and staff gates are never guest routes.
const START := Vector2i(-6,1)
const VIEW := Vector2i(1,1)
const DIRS := [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]
const COST := {"food":45,"drink":35,"toilet":30,"bench":15}
const PRICE := {"food":6,"drink":4,"toilet":0,"bench":0}
const LABEL := {"food":"餐飲","drink":"飲料","toilet":"廁所","bench":"座椅"}
const NEEDS := ["food","drink","toilet","bench"]
const DECAY := [0.65,0.85,0.62,0.48]
var park: Node
var reachable := {}
var cache := {}
var facilities := {}
var views := []
var occupancy := {}
var next_id := 1
var shop_income := 0
var departed := 0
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
	return park.staff.road(c) and park.habitats.region_at(c)<0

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
	return park.construction.within_cell(c) and not park.construction.protected_path(c) and not road(c) and park.habitats.region_at(c)<0 and not access(c).is_empty()

func build(c: Vector2i,kind: String) -> bool:
	if not COST.has(kind) or facilities.has(c) or not valid_site(c) or park.cash<COST[kind]:
		return false
	facilities[c]=kind
	park.cash-=COST[kind]
	park.ledger[2]+=COST[kind]
	draw_facilities()
	refresh_views()
	return true

func remove(c: Vector2i) -> bool:
	if not facilities.has(c):
		return false
	facilities.erase(c)
	draw_facilities()
	for g in park.visitors:
		if g.state=="service" and g.target==c:
			g.state="choose"
	refresh_views()
	return true

func can_rebuild() -> bool:
	rebuild_network()
	for c in facilities:
		if not valid_site(c):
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
					if reachable.has(n) and park.construction.fences.has(park.habitats.edge(c,n)) and not cells.has(n):
						cells.append(n)
			regions[key]={"animals":[],"cells":cells}
		regions[key].animals.append(i)
	for key in regions:
		var group: Dictionary=regions[key]
		for c in group.cells:
			if reachable.has(c):
				views.append({"key":key,"cell":c,"animals":group.animals})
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
	attraction=clampf(15.0+total*0.6+facilities.size()*3.0+rating*0.15+maxi(0,diversity.size()-1)*4.0,0,100)

func draw_facilities():
	for n in geometry.get_children():
		geometry.remove_child(n)
		n.queue_free()
	for c in facilities:
		var p: Vector3=park.construction.cell_world(c)
		var kind: String=facilities[c]
		if kind=="bench":
			park.shape(geometry,p+Vector3(0,0.35,0),Vector3(1.4,0.15,0.5),"bd8955")
			park.shape(geometry,p+Vector3(0,0.65,0.22),Vector3(1.4,0.5,0.12),"bd8955")
			for x in [-0.5,0.5]:
				park.shape(geometry,p+Vector3(x,0.15,0),Vector3(0.12,0.3,0.45),"4e6558")
		else:
			var color: String={"food":"be8052","drink":"538c9c","toilet":"96aba0"}[kind]
			park.shape(geometry,p+Vector3(0,0.65,0),Vector3(1.5,1.3,1.4),color)
			park.shape(geometry,p+Vector3(0,.12,0),Vector3(1.65,.22,1.55),"91816c")
			park.shape(geometry,p+Vector3(0,1.38,0),Vector3(1.82,0.18,1.72),"496859")
			park.shape(geometry,p+Vector3(0,1.51,0),Vector3(1.65,0.12,1.54),"b5a78c")
			var toward: Vector2i=access(c)[0]-c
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

func spawn(charge: bool=true) -> Dictionary:
	if charge and (park.crisis.closed() or not park.economy.admit()):
		return {}
	var id:=next_id
	next_id+=1
	var node: Node3D=park.visitor()
	node.position=park.construction.cell_world(START)
	var g: Dictionary={"id":id,"node":node,"needs":[78.0+id%4*4,68.0+id%5*5,75.0,85.0],"budget":16+id%5*3,"satisfaction":70.0,"age":0.0,"paid":false,"visited":[],"leave":false,"state":"choose","path":[],"wait":0.0,"seen":0.0,"target":START,"destination":START,"view_key":""}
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
		var kind: String=facilities[c]
		var idx: int=NEEDS.find(kind)
		if g.needs[idx]>=60.0 or not park.economy.can_buy(kind,g,g.needs[idx]):
			continue
		for n in access(c):
			var score: float=60.0-g.needs[idx]-Vector2(from-n).length()*0.5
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
		var score:=Vector2(from-view.cell).length()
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

func visible_quality(g: Dictionary) -> float:
	for view in views:
		if view.key!=g.view_key or view.cell!=g.destination:
			continue
		for i in view.animals:
			if park.animals[i].position.distance_to(g.node.position)<=4.5:
				return (park.welfare.overall(park.welfare_scores(i))+park.staff.cleanliness(i))*0.5
	return -1.0

func visible(g: Dictionary) -> bool:
	return visible_quality(g)>=0

func consume(g: Dictionary) -> bool:
	if not facilities.has(g.target) or not access(g.target).has(g.destination) or not g.path.is_empty() or park.construction.cell(g.node.position)!=g.destination:
		return false
	var kind: String=facilities[g.target]
	var idx: int=NEEDS.find(kind)
	if not park.economy.can_buy(kind,g,g.needs[idx]) or g.needs[idx]>=60.0:
		return false
	if not park.economy.sale(kind,g,g.needs[idx]):
		return false
	g.needs[idx]=minf(100.0,g.needs[idx]+55.0)
	g.satisfaction=minf(100.0,g.satisfaction+maxf(1.0,8.0-float(maxi(0,park.economy.price(kind)-PRICE[kind]))))
	return true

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
	for j in range(park.visitors.size()-1,-1,-1):
		var g: Dictionary=park.visitors[j]
		g.age+=dt
		for i in 4:
			g.needs[i]=maxf(0.0,g.needs[i]-DECAY[i]*dt)
		var current: Vector2i=park.construction.cell(g.node.position)
		var need_min: float=g.needs.min()
		g.satisfaction=clampf(g.satisfaction-dt*(maxf(0,45-need_min)*0.025+maxi(0,occupancy.get(current,0)-3)*0.15),0,100)
		if g.state=="choose":
			choose(g)
		if not g.path.is_empty():
			var c: Vector2i=g.path[0]
			var lane:=float(g.id%3-1)*0.22
			var p: Vector3=park.construction.cell_world(c)+Vector3(lane,0,lane)
			g.node.position=g.node.position.move_toward(p,speed(c)*dt)
			if g.node.position.distance_to(p)<0.025:
				g.path.pop_front()
			continue
		g.wait+=dt
		match g.state:
			"exit":
				rating=lerpf(rating,g.satisfaction,0.15)
				departed+=1
				g.node.queue_free()
				park.visitors.remove_at(j)
			"view":
				var quality:=visible_quality(g)
				if quality>=0:
					g.seen+=dt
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
				if g.wait>=2.0:
					consume(g)
					g.state="choose"
			"roam","idle":
				if g.wait>=3.0:
					g.state="choose"

func snapshot() -> Dictionary:
	var people: Array=[]
	for g in park.visitors:
		var data: Dictionary={}
		for k in ["id","needs","budget","satisfaction","age","paid","visited","leave"]:
			data[k]=g[k]
		data["position"]=g.node.position
		people.append(data)
	return {"facilities":facilities,"people":people,"next_id":next_id,"income":shop_income,"rating":rating,"departed":departed}

func restore(data: Variant,legacy: Array):
	rebuild_network()
	if data is Dictionary:
		for c in data.get("facilities",{}):
			if c is Vector2i and COST.has(data.facilities[c]) and valid_site(c):
				facilities[c]=data.facilities[c]
		shop_income=maxi(0,data.get("income",0))
		rating=clampf(data.get("rating",70.0),0,100)
		departed=maxi(0,data.get("departed",0))
		for entry in data.get("people",[]):
			if not entry is Dictionary or park.visitors.size()>=24:
				continue
			var g:=spawn(false)
			for k in ["id","needs","budget","satisfaction","age","paid","visited","leave"]:
				if entry.has(k) and typeof(entry[k])==typeof(g[k]):
					if k=="needs" and (entry[k].size()!=4 or not entry[k].all(func(n): return n is float or n is int)):
						continue
					g[k]=entry[k]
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
