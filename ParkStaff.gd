extends Node3D
## Paid workers travel along a bounded grid graph; animals never get staff permissions.
const HIRE := 30
const WAGE := 12
const WAGE_PERIOD := 60.0
const PREP_COST := 45
const REST_COST := 30
const FOOD_COST := 12
const REPAIR_COST := 6
const MAX_WORKERS := 12
const ROLES := {
	"keeper":{"label":"飼養員","hire":30,"wage":12,"speed":2.0,"work":2.0,"energy":.30,"color":"d2a24e"},
	"vet":{"label":"獸醫","hire":48,"wage":18,"speed":2.1,"work":2.5,"energy":.34,"color":"e7eeee"},
	"cleaner":{"label":"清潔員","hire":22,"wage":8,"speed":2.0,"work":1.5,"energy":.25,"color":"548a72"},
	"mechanic":{"label":"維修員","hire":35,"wage":14,"speed":1.9,"work":2.0,"energy":.35,"color":"527fbc"}
}
const JOB_LABEL := {"feed":"補料","clean":"清潔","repair":"維護","gate":"大門維修","vet":"診療","litter":"垃圾清理","water":"補水","patrol":"巡查","nursery":"育幼","filter":"水質維護","capture":"捕捉救援"}
var water_stock: Dictionary = {}
var litter: Dictionary = {}
var bin_load: Dictionary = {}
var litter_clock := 0.0
var litter_group: MultiMeshInstance3D
var patrol_clock := 0.0
const SPAWN := Vector2i(-6,1)
const PREP := Vector2i(-5,0)
const REST := Vector2i(-4,0)
const STARTER_GATE := Vector2i(-3,0)
const DIRS := [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]
var park: Node
var workers: Array[Dictionary] = []
var prep_built := false
var rest_built := false
var maintenance_built:=false
var cleaning_built:=false
var wage_spent := 0
var repairs_spent := 0
var next_id := 1
var waste: Dictionary = {}
var condition: Dictionary = {}
var waste_clock := 0.0
var geometry_root := Node3D.new()
var waste_group: MultiMeshInstance3D
var route_cache := {}
var open_gates: Array[Vector3i] = []
var starter_open := false
# One short-lived shared board per simulation interval; public queries still
# collect fresh tasks, and dispatch/completion always revalidate real resources.
var task_board:Array[Dictionary]=[]
var board_due:=0.0
var in_staff_step:=false
var first_seen:Dictionary={}
var completed_jobs:Dictionary={}
var preemptions:=0
var travel_seconds:=0.0
var work_seconds:=0.0

func invalidate_board():
	board_due=0.0
	task_board.clear()

func habitat_supply(id:int,kind:String)->Dictionary:
	var count:=0
	var lowest:=100.0
	for i in park.animals.size():
		if park.relocated[i] and not park.crisis.escaped(i) and park.habitats.region_at(animal_cell(i))==id and kind in park.food_options(i):
			count+=1
			lowest=minf(lowest,park.hunger[i])
	var total:=0
	var supply:Dictionary=park.food_supply(kind)
	for c in supply:
		if park.habitats.region_at(c)==id:total+=int(supply[c])
	return {"count":count,"lowest":lowest,"total":total,"threshold":1 if count<=2 else mini(8,count*2-1)}

func feed_priority(amount:int,lowest:float)->int:
	return 118 if lowest<25 or amount==0 else 94 if lowest<45 else 80

func refresh_board():
	task_board=collect_jobs()
	var ages:Dictionary={}
	for job in task_board:
		var key:=job_key(job)
		ages[key]=first_seen.get(key,patrol_clock)
	first_seen=ages
	board_due=patrol_clock+.75

func workload()->Dictionary:
	var jobs:=collect_jobs()
	var out:Dictionary={}
	for role in ROLES:out[role]={"staff":0,"active":0,"pending":0,"overdue":0,"uncovered":0}
	for w in workers:
		out[w.role].staff+=1
		if not w.job.is_empty():out[w.role].active+=1
	var shortages:=0
	var supplies:Dictionary={}
	if park.site>=0 and park.stock<=1: supplies["starter"]=true
	for i in park.animals.size():
		if not park.relocated[i] or park.crisis.escaped(i):continue
		var id:int=park.habitats.region_at(animal_cell(i))
		if not park.habitats.usable(id):continue
		for kind:String in park.food_options(i):
			var key:=str(id)+":"+kind
			if not supplies.has(key):
				var demand:=habitat_supply(id,kind)
				supplies[key]=demand.total<=demand.threshold
	shortages=supplies.values().count(true)
	for c in park.welfare.facilities:
		if park.welfare.facilities[c]=="water" and water_stock.get(c,park.welfare.water_capacity(c))<45:shortages+=1
	for job in jobs:
		var role:=job_role(job)
		if task_reserved(job,-1):continue
		var row:Dictionary=out[role]
		row.pending+=1
		if patrol_clock-float(first_seen.get(job_key(job),patrol_clock))>=30:row.overdue+=1
		var covered:=false
		for w in workers:
			if w.debt==0 and same_zone(job.target,w.zone) and supports(w,job):
				var from:Vector2i=park.construction.cell(w.node.position)
				var dest:Vector2i=PREP if job.kind=="feed" and not feed_prepared(w,job) else job.target
				if not route(from,dest).is_empty() and not route(dest,job.target).is_empty():covered=true;break
		if not covered:row.uncovered+=1
	return {"roles":out,"shortages":shortages,"completed":completed_jobs.duplicate(),"travel_seconds":travel_seconds,"work_seconds":work_seconds,"preemptions":preemptions}


func _init(p: Node):
	park = p

func _ready():
	add_child(geometry_root)
	waste_group=park.construction_view.batch(Color("69503d"))
	litter_group=park.construction_view.batch(Color("d9c8a2"))

func cell_world(c: Vector2i) -> Vector3:
	return park.construction.grounded(park.construction.cell_world(c))

func starter_road(c: Vector2i) -> bool:
	return c.y == 1 and c.x >= -6 and c.x <= 5

func starter_inside(c: Vector2i) -> bool:
	return c.x >= -3 and c.x <= 2 and c.y >= -2 and c.y <= 0

func road(c: Vector2i) -> bool:
	return starter_road(c) or park.construction.paths.has(c) or park.construction.entrance_cells.has(c)

func walkable(c: Vector2i) -> bool:
	if park.construction.wet_cells.has(c) or (park.aquarium!=null and park.aquarium.water(c)):return false
	return road(c) or starter_inside(c) or (c==PREP and prep_built) or (c==REST and rest_built) or park.habitats.usable(park.habitats.region_at(c))

func allowed(a: Vector2i,b: Vector2i) -> bool:
	if not walkable(a) or not walkable(b) or absi(a.x-b.x)+absi(a.y-b.y)!=1:
		return false
	if a==PREP or b==PREP:
		return a==Vector2i(PREP.x,1) or b==Vector2i(PREP.x,1)
	if a==REST or b==REST:
		return a==Vector2i(REST.x,1) or b==Vector2i(REST.x,1)
	if starter_inside(a) or starter_inside(b):
		return (starter_inside(a) and starter_inside(b)) or ((a==STARTER_GATE and b==Vector2i(-3,1)) or (b==STARTER_GATE and a==Vector2i(-3,1)))
	var edge: Vector3i = park.habitats.edge(a,b)
	if road(a) and road(b):
		return not park.construction.fences.has(edge)
	var ra: int = park.habitats.region_at(a)
	var rb: int = park.habitats.region_at(b)
	if ra>=0 and ra==rb:
		return not park.construction.fences.has(edge)
	return (road(a) and rb>=0 or road(b) and ra>=0) and park.construction.gates.has(edge)

func route(from: Vector2i,to: Vector2i) -> Array[Vector2i]:
	var key := Vector4i(from.x,from.y,to.x,to.y)
	if route_cache.has(key):
		return route_cache[key].duplicate()
	var result := search_route(from,to)
	if route_cache.size()>=512:
		route_cache.erase(route_cache.keys()[0])
	route_cache[key]=result.duplicate()
	return result

func search_route(from: Vector2i,to: Vector2i) -> Array[Vector2i]:
	if not walkable(from) or not walkable(to):
		return []
	var queue: Array[Vector2i] = [from]
	var previous := {from:from}
	var head := 0
	while head<queue.size():
		var a := queue[head]
		head += 1
		if a==to:
			var result: Array[Vector2i]=[to]
			while result[-1]!=from:
				result.append(previous[result[-1]])
			result.reverse()
			return result
		for d: Vector2i in DIRS:
			var b := a+d
			if not previous.has(b) and allowed(a,b):
				previous[b]=a
				queue.append(b)
	return []

func can_rebuild() -> bool:
	# A construction edit must not strand a worker behind a removed route/gate.
	route_cache.clear()
	for w in workers:
		var c: Vector2i=park.construction.cell(w.node.position)
		if route(c,SPAWN).is_empty():
			return false
	return true

func reconcile():
	invalidate_board()
	route_cache.clear()
	for c in waste.keys():
		if not starter_inside(c) and not park.habitats.usable(park.habitats.region_at(c)):
			waste.erase(c)
	for c in condition.keys():
		if not park.welfare.facilities.has(c):
			condition.erase(c)
	for c in water_stock.keys():
		if park.welfare.facilities.get(c)!="water": water_stock.erase(c)
	for c in litter.keys():
		if not road(c): litter.erase(c)
	draw_litter()
	for w in workers:
		release(w)
		var c: Vector2i=park.construction.cell(w.node.position)
		if route(c,SPAWN).is_empty():
			# Recovery for malformed/old save only; live edits preflight above.
			w.node.position=cell_world(SPAWN)
	draw_waste()
	update_gate_access()

func build(kind: String) -> bool:
	if kind in ["maintenance","cleaning"]:
		var extra_cost:=60 if kind=="maintenance" else 45
		if park.cash<extra_cost or (maintenance_built if kind=="maintenance" else cleaning_built): return false
		park.cash-=extra_cost
		park.ledger[2]+=extra_cost
		if kind=="maintenance": maintenance_built=true
		else: cleaning_built=true
		draw_buildings()
		return true
	var cost := PREP_COST if kind=="prep" else REST_COST
	if kind not in ["prep","rest"] or park.cash<cost or (prep_built if kind=="prep" else rest_built):
		return false
	park.cash-=cost
	park.ledger[2]+=cost
	if kind=="prep":
		prep_built=true
	else:
		rest_built=true
	route_cache.clear()
	draw_buildings()
	return true

func worker_node(role: String) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	park.shape(n,Vector3(0,0.47,0),Vector3(0.36,0.7,0.36),ROLES[role].color,true)
	park.shape(n,Vector3(0,0.96,0),Vector3.ONE*0.34,"c69772",true)
	park.shape(n,Vector3(0,1.11,0),Vector3(0.42,0.12,0.4),"597252")
	var tool: MeshInstance3D=park.shape(n,Vector3(0.29,0.48,0),Vector3(0.16,0.52 if role=="cleaner" else 0.28,0.17),{"keeper":"866849","vet":"b6564b","cleaner":"cbbb8d","mechanic":"68747b"}[role])
	tool.name="Tool"
	if role=="vet":
		park.shape(n,Vector3(.19,.65,.19),Vector3(.14,.14,.04),"b6564b")
	return n

func new_worker(id: int,role: String="keeper") -> Dictionary:
	var node := worker_node(role)
	node.position=cell_world(SPAWN)
	return {"id":id,"node":node,"role":role,"priority":"urgent","patrol_due":15.0,"dispatch_due":0.0,"last_patrol":null,"energy":100.0,"pay":0.0,"debt":0,"zone":null,"job":{},"path":[],"state":"idle","wait":0.0}

func hire(role: String="keeper") -> bool:
	if not ROLES.has(role) or workers.size()>=park.capacity.staff_limit() or park.cash<int(ROLES[role].hire):
		return false
	park.cash-=int(ROLES[role].hire)
	wage_spent+=int(ROLES[role].hire)
	workers.append(new_worker(next_id,role))
	next_id+=1
	return true

func dismiss(index: int) -> bool:
	if index<0 or index>=workers.size():
		return false
	var w:=workers[index]
	# Outstanding wages cannot be erased by dismissal.
	if park.cash<w.debt:
		return false
	park.cash-=w.debt
	wage_spent+=w.debt
	w.node.queue_free()
	workers.remove_at(index)
	park.staff_selected=clampi(park.staff_selected,0,maxi(0,workers.size()-1))
	update_gate_access()
	return true

func draw_buildings():
	for c in geometry_root.get_children():c.free()
	for kind in ["prep","rest","maintenance","cleaning"]:
		if not {"prep":prep_built,"rest":rest_built,"maintenance":maintenance_built,"cleaning":cleaning_built}[kind]:continue
		var p:=cell_world(PREP if kind=="prep" else REST) if kind in ["prep","rest"] else Vector3(-13.2,0,-5.5 if kind=="maintenance" else -8.0)
		var font:Font=park.landscape.sign_font if is_instance_valid(park.landscape) else null
		preload("res://ParkArchitecture.gd").draw(park,geometry_root,kind,p,Vector3(1.95,1,1.95),0.0,font)

func draw_waste():
	var items: Array=[]
	for c in waste:
		var p:=cell_world(c)
		for j in mini(int(waste[c]),3):
			items.append(park.construction_view.transform_at(p+Vector3(-0.5+j*0.22,0.10,-0.45),Vector3(0.22,0.18,0.21)))
	park.construction_view.update_group(waste_group,items)

func same_zone(c: Vector2i,zone: Variant) -> bool:
	if zone==null:
		return true
	if zone is String:
		return starter_inside(c) if zone=="starter" else road(c) if zone=="public" else false
	if zone is Vector3i and zone.z==1:
		return park.capacity.zone(c)==Vector2i(zone.x,zone.y)
	if zone is Vector2i:
		var id: int=park.habitats.region_at(zone)
		return id>=0 and park.habitats.region_at(c)==id
	return false

func animal_cell(i: int) -> Vector2i:
	var c: Vector2i=park.construction.cell(park.animals[i].position)
	if not park.relocated[i]:
		return Vector2i(clampi(c.x,-3,2),clampi(c.y,-2,0))
	return c

func cleanliness(i: int) -> float:
	var c:=animal_cell(i)
	var zone: Variant=c if park.relocated[i] else "starter"
	return cleanliness_zone(zone)

func cleanliness_zone(zone: Variant) -> float:
	if park.tick_grouping:
		var key:Variant=park.habitats.region_at(zone) if zone is Vector2i else zone
		if (key is String and key=="starter") or (key is int and key>=0):return clampf(100.0-int(park.tick_waste.get(key,0))*8.0,0.0,100.0)
	var count:=0
	for v in waste:
		if same_zone(v,zone):
			count+=int(waste[v])
	return clampf(100.0-count*8.0,0.0,100.0)

func serviceable(c: Vector2i) -> bool:
	return float(condition.get(c,100.0))>=20.0

func wear(c: Vector2i,dt: float):
	if park.welfare.facilities.has(c):
		condition[c]=maxf(0.0,float(condition.get(c,100.0))-dt*0.9)

func reserved(kind: String,target: Vector2i,except: int) -> bool:
	for w in workers:
		if w.id!=except and w.job.get("kind","")==kind and w.job.get("target",null)==target:
			return true
	return false

func has_specialist(role: String, target: Vector2i) -> bool:
	for w in workers:
		if w.role==role and same_zone(target,w.zone) and w.debt==0 and w.energy>=10 and not route(park.construction.cell(w.node.position),target).is_empty():
			return true
	return false

func job_role(job:Dictionary)->String:
	return {"feed":"keeper","water":"keeper","clean":"cleaner","litter":"cleaner","repair":"mechanic","gate":"mechanic","capture":"mechanic","vet":"vet","nursery":"keeper","filter":"mechanic"}.get(job.kind,"keeper")

func supports(w: Dictionary, job: Dictionary) -> bool:
	var role: String=w.get("role","keeper") if job.kind=="patrol" else job_role(job)
	# A basic keeper retains emergency habitat cleaning/maintenance in small or migrated parks.
	if w.get("role","keeper")==role:return true
	if w.get("role","keeper")!="keeper" or job.kind not in ["clean","repair","filter"]:return false
	# A keeper can assist a long-overdue hazardous enclosure even when all
	# cleaners are committed. Urgent food and water still outrank assistance.
	if job.kind=="clean" and patrol_clock-float(first_seen.get(job_key(job),patrol_clock))>=30:return true
	return not has_specialist(role,job.target)

func vet_target(i: int) -> Vector2i:
	if not park.relocated[i]: return STARTER_GATE
	var c:=animal_cell(i)
	var id: int=park.habitats.region_at(c)
	if park.habitats.usable(id): return park.habitats.regions[id].entries[0]
	return c

func gate_target(e: Vector3i) -> Variant:
	for c in park.construction.adjacent_cells(e):
		if park.habitats.usable(park.habitats.region_at(c)): return c
	return null

func collect_jobs() -> Array[Dictionary]:
	var result: Array[Dictionary]=[]
	var zone:Variant=null
	if prep_built:
		if park.site>=0 and park.stock<=1:
			var c: Vector2i=park.construction.cell(park.SITES[park.site])
			var lowest:=100.0
			var count:=0
			for i in park.animals.size():
				if not park.relocated[i] and not park.crisis.escaped(i):
					lowest=minf(lowest,park.hunger[i]);count+=1
			if count>0 and park.cash>=FOOD_COST:
				result.append({"kind":"feed","target":c,"starter":true,"priority":feed_priority(park.stock,lowest)})
		var seen: Dictionary={}
		for i in park.animals.size():
			if not park.relocated[i] or park.crisis.escaped(i):continue
			var id: int=park.habitats.region_at(animal_cell(i))
			if not park.habitats.usable(id):continue
			for kind:String in park.food_options(i):
				var key:=str(id)+":"+kind
				if seen.has(key):continue
				seen[key]=true
				var target:Variant=park.feed_target(id,kind)
				if target==null:continue
				var supply:=habitat_supply(id,kind)
				if supply.total<=supply.threshold and park.cash>=park.feed_cost(kind):
					result.append({"kind":"feed","target":target,"starter":false,"priority":feed_priority(supply.total,supply.lowest),"diet":kind})
	if park.crisis.closed() and park.crisis.escape.repaired and park.crisis.escape.capture<=0:
		var edge:Vector3i=park.crisis.escape.gate
		var target:Variant=gate_target(edge)
		if target!=null:result.append({"kind":"capture","target":target,"edge":edge,"priority":240})
	for c in park.aquarium.props:
		if park.aquarium.service_target(c) and same_zone(c,zone) and park.cash>=REPAIR_COST:result.append({"kind":"filter","target":c,"priority":85})
	for c in park.wetland.props:
		if park.wetland.filter_target(c) and same_zone(c,zone) and park.cash>=REPAIR_COST:result.append({"kind":"filter","target":c,"priority":85})
	for c in waste:
		if waste[c]>0 and same_zone(c,zone):
			result.append({"kind":"clean","target":c,"priority":40+mini(int(waste[c]),6)*8})
	for c in condition:
		if condition[c]<60 and park.welfare.facilities.has(c) and park.cash>=REPAIR_COST and same_zone(c,zone):
			result.append({"kind":"repair","target":c,"priority":100-int(condition[c])})
	for c in park.welfare.facilities:
		if park.welfare.facilities[c]=="water" and water_stock.get(c,park.welfare.water_capacity(c))<45 and same_zone(c,zone) and serviceable(c):
			result.append({"kind":"water","target":c,"priority":120 if water_stock.get(c,park.welfare.water_capacity(c))<=5 else 84})
	for i in park.animals.size():
		if park.population.needs_keeper(i):
			var c:=vet_target(i)
			if same_zone(c,zone): result.append({"kind":"nursery","target":c,"uid":park.population.records[i].id,"priority":95})
	for uid in park.crisis.sick:
		var i: int=park.population.index_of(uid)
		var d: Dictionary=park.crisis.sick[uid]
		if i>=0 and park.crisis.clinic and d.treatment<=0 and not park.crisis.escaped(i):
			var c:=vet_target(i)
			if same_zone(c,zone):
				result.append({"kind":"vet","target":c,"uid":uid,"priority":128+int(d.severity*.7)})
	for e in park.crisis.gate_health:
		if not park.construction.gates.has(e) or park.crisis.condition(e)>=75: continue
		var c: Variant=gate_target(e)
		if c!=null and same_zone(c,zone) and (park.cash>=park.crisis.REPAIR_COST or park.crisis.closed()):
			result.append({"kind":"gate","target":c,"edge":e,"priority":220 if park.crisis.closed() and park.crisis.escape.gate==e else 170-int(park.crisis.condition(e))})
	for c in litter:
		if litter[c]>0 and road(c) and same_zone(c,zone):
			result.append({"kind":"litter","target":c,"priority":35+int(litter[c])*7})
	for c in bin_load:
		if bin_load[c]<3 or park.guests.facilities.get(c)!="bin": continue
		for a in park.guests.access(c):
			if same_zone(a,zone):
				result.append({"kind":"litter","target":a,"bin":c,"priority":55+int(bin_load[c])*5})
				break
	return result

func job_candidates(w:Dictionary)->Array[Dictionary]:
	var zone:Variant=w.zone
	var source:Array[Dictionary]=task_board if in_staff_step else collect_jobs()
	var result:Array[Dictionary]=[]
	for j in source:
		if same_zone(j.target,zone):result.append(j)
	if w.get("role","keeper") in ["keeper","vet"] and patrol_clock>=float(w.get("patrol_due",INF)):
		for offset in park.animals.size():
			var i:=posmod(offset+int(patrol_clock/30)+int(w.get("id",0)),park.animals.size())
			var c:=vet_target(i) if park.aquarium!=null and park.aquarium.water(animal_cell(i)) else animal_cell(i)
			if not park.crisis.escaped(i) and same_zone(c,zone):
				result.append({"kind":"patrol","target":c,"priority":5})
				break
	if w.get("role")=="mechanic" and patrol_clock>=float(w.get("patrol_due",INF)):
		var points: Array[Vector2i]=[]
		for c in park.welfare.facilities:
			if same_zone(c,zone): points.append(c)
		for e in park.construction.fences:
			var c: Variant=gate_target(e)
			if c!=null and same_zone(c,zone) and not points.has(c): points.append(c)
		if not points.is_empty():
			var c: Vector2i=points[posmod(int(patrol_clock/30)+int(w.get("id",0)),points.size())]
			result.append({"kind":"patrol","target":c,"priority":5})
	var from: Vector2i=park.construction.cell(w.node.position) if w.has("node") else SPAWN
	result=result.filter(func(j): return supports(w,j))
	result.sort_custom(func(a,b): return task_score(w,a,from)>task_score(w,b,from))
	return result

func feed_prepared(w:Dictionary,job:Dictionary)->bool:
	return w.get("prepared_portions",0)>0 and w.get("prepared_diet","")==job.get("diet","plant")

func task_score(w: Dictionary,j: Dictionary,from: Vector2i) -> float:
	var distance:=Vector2(from-Vector2i(j.target)).length()
	var urgent:=float(j.priority)
	# Age only boosts routine work, capped below emergencies. Distance accounts
	# for mandatory travel to the preparation room rather than a straight line.
	if j.kind=="feed" and not feed_prepared(w,j):distance=Vector2(from-PREP).length()+Vector2(PREP-Vector2i(j.target)).length()
	var age:=clampf((patrol_clock-float(first_seen.get(job_key(j),patrol_clock)))*.25,0,18)
	if j.kind in ["clean","litter"]:
		# Clean contiguous areas before traversing the park for a single pile.
		var local:bool=same_zone(j.target,"starter") and same_zone(from,"starter") or (road(j.target) and road(from)) or (park.habitats.region_at(from)>=0 and park.habitats.region_at(from)==park.habitats.region_at(j.target))
		return urgent+age-distance*2.8+(8 if local else 0)
	return urgent+age*(1.0 if urgent<100 else .0)-distance*(1.0 if w.get("priority","urgent")=="near" and urgent<100 else .18)

func job_key(job: Dictionary) -> String:
	return str(job.get("kind",""))+":"+str(job.get("uid",job.get("edge",job.get("bin",job.get("target")))))+":"+str(job.get("diet","plant"))

func task_reserved(job: Dictionary,except: int) -> bool:
	for w in workers:
		if w.id==except or w.job.is_empty():continue
		if job_key(w.job)==job_key(job):return true
		if job.kind==w.job.kind and job.kind in ["clean","litter"] and not job.has("bin") and w.job.get("sweep",[]).has(job.target):return true
	return false

func release(w: Dictionary):
	w.job={}
	if w.has("node") and is_instance_valid(w.node): w.node.get_node("Tool").rotation.z=0
	w.path=[]
	w.state="idle"
	w.wait=0.0

func start_path(w: Dictionary,dest: Vector2i,state: String) -> bool:
	var from: Vector2i=park.construction.cell(w.node.position)
	var path:=route(from,dest)
	if path.is_empty():
		return false
	w.path=path
	w.state=state
	return true

func decide(w: Dictionary):
	if w.debt>0:
		w.state="unpaid"
		return
	if w.energy<30 and rest_built and start_path(w,REST,"to_rest"):
		return
	if w.energy<10:
		w.state="rest" if not rest_built else "tired"
		return
	var blocked:=false
	for job in job_candidates(w):
		if task_reserved(job,w.id) or not job_valid(job):
			continue
		var from: Vector2i=park.construction.cell(w.node.position)
		var needs_prep:bool=job.kind=="feed" and not feed_prepared(w,job)
		var start:=PREP if needs_prep else Vector2i(job.target)
		if route(start,job.target).is_empty() or route(from,start).is_empty():
			blocked=true
			continue
		w.job=job
		start_path(w,start,"to_prep" if needs_prep else "to_job")
		return
	w.state="blocked" if blocked else "idle"
	w.wait=1.5+float(w.id%8)*.05 if park.capacity.tier()>0 else 1.5

func job_valid(job: Dictionary) -> bool:
	if job.is_empty():
		return false
	var c: Vector2i=job.target
	match job.kind:
		"feed":
			if not prep_built:
				return false
			if job.starter:
				if park.site<0 or park.stock>1:
					return false
				for i in park.animals.size():
					if not park.relocated[i]:
						return true
				return false
			var id: int=park.habitats.region_at(c)
			if not park.habitats.usable(id) or c!=park.feed_target(id,str(job.get("diet","plant"))):
				return false
			var supply:=habitat_supply(id,str(job.get("diet","plant")))
			return supply.count>0 and supply.total<=supply.threshold
		"capture":return park.crisis.closed() and park.crisis.escape.repaired and park.crisis.escape.capture<=0 and park.crisis.escape.gate==job.edge and gate_target(job.edge)==c
		"filter":return (park.wetland.filter_target(c) or park.aquarium.service_target(c)) and park.cash>=REPAIR_COST
		"clean": return waste.get(c,0)>0
		"repair": return park.welfare.facilities.has(c) and condition.get(c,100)<60
		"water": return park.welfare.facilities.get(c)=="water" and water_stock.get(c,park.welfare.water_capacity(c))<45 and serviceable(c)
		"vet":
			var i: int=park.population.index_of(job.uid)
			return i>=0 and park.crisis.clinic and not park.crisis.escaped(i) and park.crisis.sick.has(job.uid) and park.crisis.sick[job.uid].treatment<=0 and vet_target(i)==c
		"gate": return park.construction.gates.has(job.edge) and park.crisis.condition(job.edge)<75 and gate_target(job.edge)==c
		"litter": return bin_load.get(job.bin,0)>=3 and park.guests.facilities.get(job.bin)=="bin" if job.has("bin") else road(c) and litter.get(c,0)>0
		"nursery":
			var i: int=park.population.index_of(job.uid)
			return i>=0 and park.population.needs_keeper(i) and vet_target(i)==c
		"patrol": return walkable(c)
	return false

func plan_sweep(w:Dictionary)->int:
	var job:Dictionary=w.job
	if not cleaning_built or job.kind not in ["clean","litter"] or job.has("bin"):return 0
	var cells:Array[Vector2i]=[]
	var c:Vector2i=job.target
	var supply:Dictionary=waste if job.kind=="clean" else litter
	for d in DIRS:
		var n:Vector2i=c+d
		if supply.get(n,0)>0 and same_zone(n,w.zone) and allowed(c,n) and not task_reserved({"kind":job.kind,"target":n},w.id):
			cells.append(n)
		if cells.size()>=3:break
	job.sweep=cells
	return cells.size()

func finish_sweep(w:Dictionary,job:Dictionary):
	var source:Dictionary=waste if job.kind=="clean" else litter
	for c:Vector2i in job.get("sweep",[]):
		if source.get(c,0)>0 and same_zone(c,w.zone) and allowed(job.target,c):
			source.erase(c)
			completed_jobs[job.kind]=int(completed_jobs.get(job.kind,0))+1

func complete_job(w: Dictionary):
	var job: Dictionary=w.job
	if not job_valid(job) or (w.has("node") and park.construction.cell(w.node.position)!=job.target):
		release(w)
		return
	var c: Vector2i=job.target
	var completed:=true
	match job.kind:
		"feed":
			var kind: String=job.get("diet","plant")
			var cost: int=park.feed_cost(kind)
			if park.cash>=cost:
				park.cash-=cost
				park.ledger[3]+=cost
				if job.starter:
					park.stock+=3
					park.sync_bowl()
				else:
					park.add_habitat_food(c,kind)
				# A prepared pack is consumed only on an actual paid delivery.
				w.prepared_portions=maxi(0,int(w.get("prepared_portions",0))-1)
				for b in park.brains:
					b.reconsider=0.0
			else:completed=false
		"filter":
			park.cash-=REPAIR_COST;repairs_spent+=REPAIR_COST
			if park.aquarium.props.has(c):park.aquarium.maintain(c)
			else:park.wetland.clean(c)
		"clean":
			waste.erase(c)
			finish_sweep(w,job)
			draw_waste()
		"repair":
			if park.cash>=REPAIR_COST:
				park.cash-=REPAIR_COST
				repairs_spent+=REPAIR_COST
				condition[c]=100.0
				for b in park.brains:
					b.reconsider=0.0
			else:completed=false
		"water":
			water_stock[c]=park.welfare.water_capacity(c)
			for b in park.brains: b.reconsider=0.0
		"vet": completed=park.crisis.treat(park.population.index_of(job.uid))
		"gate": completed=park.crisis.repair(job.edge)
		"capture": completed=park.crisis.capture()
		"litter":
			if job.has("bin"): bin_load.erase(job.bin)
			else:
				litter.erase(c)
				finish_sweep(w,job)
			draw_litter()
		"nursery": park.population.tend(park.population.index_of(job.uid))
		"patrol":
			w.patrol_due=patrol_clock+30.0
			w.last_patrol=c
	if completed:
		completed_jobs[job.kind]=int(completed_jobs.get(job.kind,0))+1
		park.guide.tutorial.staff_event(w,c,job.kind)
	invalidate_board()
	release(w)
	park.persist()

func water_available(c: Vector2i) -> bool:
	return water_stock.get(c,park.welfare.water_capacity(c))>0

func use_water(c: Vector2i,dt: float):
	if park.welfare.facilities.get(c)=="water":
		water_stock[c]=maxf(0.0,float(water_stock.get(c,park.welfare.water_capacity(c)))-dt*.65)

func public_cleanliness(c: Vector2i) -> float:
	return clampf(100.0-18.0*float(litter.get(c,0)),0,100)

func draw_litter():
	var items: Array=[]
	for c in litter:
		for j in mini(int(litter[c]),4):
			items.append(park.construction_view.transform_at(cell_world(c)+Vector3(-.55+j*.23,.09,.55),Vector3(.16,.07,.12)))
	park.construction_view.update_group(litter_group,items)

func deposit_litter(c: Vector2i):
	if not road(c): return
	for d in DIRS:
		var b: Vector2i=c+d
		if park.guests.facilities.get(b)=="bin" and int(bin_load.get(b,0))<6 and park.guests.access(b).has(c):
			bin_load[b]=int(bin_load.get(b,0))+1
			return
	litter[c]=mini(6,int(litter.get(c,0))+1)

func step(dt: float):
	patrol_clock+=dt
	litter_clock+=dt
	if litter_clock>=18:
		litter_clock=fmod(litter_clock,18)
		for g in park.visitors:
			if posmod(g.id+int(patrol_clock/18),4)==0: deposit_litter(park.construction.cell(g.node.position))
		draw_litter()
	waste_clock+=dt
	if waste_clock>=24.0:
		waste_clock-=24.0
		for i in park.animals.size():
			if park.crisis.escaped(i): continue
			var c:=animal_cell(i)
			if park.construction.wet_cells.has(c):
				var home:int=park.habitats.region_at(c)
				if not park.habitats.usable(home):continue
				c=park.habitats.regions[home].entries[0]
			waste[c]=mini(int(waste.get(c,0))+1,6)
		draw_waste()
	in_staff_step=true
	if patrol_clock>=board_due:refresh_board()
	for w in workers:
		if patrol_clock>=board_due:refresh_board()
		w.pay+=dt
		if w.pay>=WAGE_PERIOD:
			w.pay-=WAGE_PERIOD
			w.debt+=int(ROLES[w.role].wage)
		if w.debt>0 and park.cash>=w.debt:
			park.cash-=w.debt
			wage_spent+=w.debt
			w.debt=0
		if w.debt>0:
			release(w)
			w.state="unpaid"
			continue
		if w.state=="rest":
			w.energy=minf(100,w.energy+dt*(12.0 if rest_built else 3.0))
			if w.energy>=95:
				release(w)
			continue
		if not w.job.is_empty() and (not same_zone(w.job.target,w.zone) or (patrol_clock>=float(w.get("validate_due",0)) and not job_valid(w.job))):
			release(w)
		if patrol_clock>=float(w.get("validate_due",0)):w.validate_due=patrol_clock+.5
		if not w.job.is_empty() and w.state!="work" and patrol_clock>=w.dispatch_due:
			w.dispatch_due=patrol_clock+2.0+(float(w.id%8)*.03 if park.capacity.tier()>0 else 0.0)
			for urgent in job_candidates(w):
				if urgent.priority>=110 and urgent.priority>int(w.job.priority)+30 and not task_reserved(urgent,w.id) and job_valid(urgent) and patrol_clock>=float(w.get("preempt_due",0)):
					var start: Vector2i=PREP if urgent.kind=="feed" and not feed_prepared(w,urgent) else urgent.target
					if not route(park.construction.cell(w.node.position),start).is_empty() and not route(start,urgent.target).is_empty():
						preemptions+=1
						w.preempt_due=patrol_clock+6.0
						release(w)
						break
		if w.energy<10 and not w.job.is_empty():
			release(w)
		if w.state in ["to_prep","prep","to_job","work","to_rest"]:
			w.energy=maxf(0,w.energy-dt*float(ROLES[w.role].energy))
		if w.state in ["to_prep","to_job","to_rest"]:travel_seconds+=dt
		if w.state in ["prep","work"]:work_seconds+=dt
		if w.state in ["to_prep","to_job","to_rest"]:
			if walk(w,dt):
				match w.state:
					"to_prep": w.state="prep"; w.wait=2.0
					"to_job":
						w.state="work"
						w.wait=float(ROLES[w.role].work)*(0.65 if (maintenance_built and w.job.kind in ["repair","gate"]) or (cleaning_built and w.job.kind in ["clean","litter"]) else 1.0)
						# Adjacent unobstructed cells are within actual cleaning reach.
						# Reserve and pay extra working time, no remote cleanup.
						w.wait+=plan_sweep(w)*.75
					"to_rest": w.state="rest"
		elif w.state=="prep":
			w.wait-=dt
			if w.wait<=0:
				# A real trip to the prep room packs at most three portions of
				# one diet. Charges and stock transfers occur only on delivery.
				w.prepared_diet=w.job.get("diet","plant")
				w.prepared_portions=3 if park.capacity.tier()>0 else 1
				if not start_path(w,w.job.target,"to_job"):release(w)
		elif w.state=="work":
			w.wait-=dt
			w.node.get_node("Tool").rotation.z=sin(w.wait*8.0)*.6
			if w.wait<=0:
				complete_job(w)
		else:
			w.wait-=dt
			if w.wait<=0:
				decide(w)
	in_staff_step=false
	update_gate_access()

func walk(w: Dictionary,dt: float) -> bool:
	if w.path.is_empty():
		return true
	var here: Vector2i=park.construction.cell(w.node.position)
	if here!=w.path[0] and not allowed(here,w.path[0]):
		release(w)
		return false
	var point:=cell_world(w.path[0])
	var diff: Vector3=point-w.node.position
	diff.y=0
	if diff.length()<=0.05:
		w.node.position=point
		w.path.pop_front()
		return w.path.is_empty()
	w.node.rotation.y=atan2(-diff.z,diff.x)
	w.node.position=park.construction.grounded(w.node.position+diff.normalized()*minf(diff.length(),dt*float(ROLES[w.role].speed)))
	return false

func update_gate_access():
	var active: Array[Vector3i]=[]
	var original:=false
	for w in workers:
		if w.path.is_empty():
			continue
		var pos: Vector3=w.node.position
		var c: Vector2i=park.construction.cell(pos)
		for d: Vector2i in DIRS:
			var e: Vector3i=park.habitats.edge(c,c+d)
			if park.construction.gates.has(e) and pos.distance_to(park.construction.edge_center(e))<0.85 and not active.has(e):
				active.append(e)
		if pos.distance_to(Vector3(-5,0,3.3))<0.9:
			original=true
	if is_instance_valid(park.crisis):
		for e in park.crisis.broken_gates():
			if not active.has(e): active.append(e)
	if active!=open_gates or original!=starter_open:
		open_gates=active
		starter_open=original
		park.construction_view.set_open_gates(active)
		park.set_starter_gate(original)

func snapshot() -> Dictionary:
	var saved: Array=[]
	for w in workers:
		saved.append({"id":w.id,"energy":w.energy,"pay":w.pay,"debt":w.debt,"zone":w.zone,"role":w.role,"priority":w.priority,"pos":w.node.position})
	return {"prep":prep_built,"rest":rest_built,"maintenance":maintenance_built,"cleaning":cleaning_built,"wages":wage_spent,"repairs":repairs_spent,"next":next_id,"workers":saved,"waste":waste.duplicate(),"condition":condition.duplicate(),"waste_clock":waste_clock,"water_stock":water_stock.duplicate(),"litter":litter.duplicate(),"bin_load":bin_load.duplicate()}

func numeric(value: Variant, fallback: float=0.0) -> float:
	if (value is int or value is float) and is_finite(float(value)):
		return float(value)
	return fallback

func restore(data: Variant):
	if not data is Dictionary:
		return
	prep_built=data.get("prep",false)==true
	rest_built=data.get("rest",false)==true
	maintenance_built=data.get("maintenance",false)==true
	cleaning_built=data.get("cleaning",false)==true
	wage_spent=maxi(0,int(numeric(data.get("wages",0))))
	repairs_spent=maxi(0,int(numeric(data.get("repairs",0))))
	next_id=maxi(1,int(numeric(data.get("next",1),1)))
	waste_clock=clampf(numeric(data.get("waste_clock",0)),0,23.99)
	var saved_waste=data.get("waste",{})
	if saved_waste is Dictionary:
		for c in saved_waste:
			if c is Vector2i and (starter_inside(c) or park.habitats.usable(park.habitats.region_at(c))):
				var amount:=clampi(int(numeric(saved_waste[c])),0,6)
				if amount>0:
					waste[c]=amount
	var saved_condition=data.get("condition",{})
	if saved_condition is Dictionary:
		for c in saved_condition:
			if c is Vector2i and park.welfare.facilities.has(c):
				condition[c]=clampf(numeric(saved_condition[c],100),0,100)
	var ids: Dictionary={}
	var saved_workers=data.get("workers",[])
	if saved_workers is Array:
		for saved in saved_workers:
			if workers.size()>=park.capacity.staff_limit():
				break
			if not saved is Dictionary:
				continue
			var id:=maxi(1,int(numeric(saved.get("id",next_id),next_id)))
			if ids.has(id):
				continue
			ids[id]=true
			next_id=maxi(next_id,id+1)
			var role: String=str(saved.get("role","keeper"))
			if not ROLES.has(role): role="keeper"
			var w:=new_worker(id,role)
			w.priority="near" if saved.get("priority")=="near" else "urgent"
			w.energy=clampf(numeric(saved.get("energy",100),100),0,100)
			w.pay=clampf(numeric(saved.get("pay",0)),0,WAGE_PERIOD-0.001)
			w.debt=maxi(0,int(numeric(saved.get("debt",0))))
			var zone=saved.get("zone",null)
			w.zone=zone if zone==null or (zone is String and zone in ["starter","public"]) or zone is Vector2i or (zone is Vector3i and zone.z==1 and zone.x in range(4) and zone.y in range(4)) else null
			var pos=saved.get("pos",cell_world(SPAWN))
			if pos is Vector3 and pos.is_finite() and not route(park.construction.cell(pos),SPAWN).is_empty():
				w.node.position=pos
			workers.append(w)
	var saved_water_stock: Variant=data.get("water_stock",{})
	for c in saved_water_stock if saved_water_stock is Dictionary else {}:
		if c is Vector2i and park.welfare.facilities.get(c)=="water": water_stock[c]=clampf(numeric(data.water_stock[c],park.welfare.water_capacity(c)),0,park.welfare.water_capacity(c))
	var saved_litter: Variant=data.get("litter",{})
	for c in saved_litter if saved_litter is Dictionary else {}:
		if c is Vector2i and road(c): litter[c]=clampi(int(numeric(data.litter[c])),0,6)
	var saved_bin_load: Variant=data.get("bin_load",{})
	for c in saved_bin_load if saved_bin_load is Dictionary else {}:
		if c is Vector2i: bin_load[c]=clampi(int(numeric(data.bin_load[c])),0,6)
	draw_buildings()
	draw_waste()
	draw_litter()
