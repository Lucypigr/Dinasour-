extends RefCounted
## Reusable one-cell tree nodes with stable animal IDs, reservations and routes.
const HEIGHTS={"eucalyptus":1.75,"climb_trunk":1.45,"arboreal_frame":1.35,"high_platform":1.65,"leaf_rack":1.20}
var park:Node
var states:Dictionary={}
var reservations:Dictionary={}
func _init(p:Node):park=p
func eligible(i:int)->bool:
	return preload("res://ParkSpecies.gd").ecology(park.population.records[i].species).guild=="arboreal" and park.relocated[i] and not park.crisis.escaped(i)
func ground(i:int):
	park.animals[i].position=park.construction.grounded(park.animals[i].position)
	park.animals[i].rotation.z=0
	var shadow:Node3D=park.animals[i].get_meta("contact_shadow")
	shadow.visible=true
func release(uid:int):
	if states.has(uid):
		var state:Dictionary=states[uid]
		if reservations.get(state.cell)==uid:reservations.erase(state.cell)
		states.erase(uid)
		var i:int=park.population.index_of(uid)
		if i>=0:
			ground(i)
			park.brains[i].reset()
func clear():
	for uid in states.keys():release(uid)
func invalidate_cell(c:Vector2i):
	if reservations.has(c):release(reservations[c])
func valid(i:int,c:Vector2i)->bool:
	if not eligible(i) or not HEIGHTS.has(park.habitat_art.items.get(c,"")):return false
	var home:int=park.habitats.region_at(park.construction.cell(park.animals[i].position))
	return park.habitats.usable(home) and park.habitats.region_at(c)==home
func rack(id:int)->Variant:
	for c in park.habitat_art.items:
		if park.habitat_art.items[c]=="leaf_rack" and park.habitats.region_at(c)==id and park.staff.serviceable(c):return c
	return null
func source(i:int,food:bool)->Variant:
	var uid:int=park.population.records[i].id
	var from:Vector2i=park.construction.cell(park.animals[i].position)
	var best:Variant=null
	var distance:=INF
	for c:Vector2i in park.habitat_art.items:
		if not valid(i,c) or reservations.get(c,uid)!=uid:continue
		var kind:String=park.habitat_art.items[c]
		if food and (kind!="leaf_rack" or park.habitat_eucalyptus.get(c,0)<=0):continue
		if not food and kind=="leaf_rack":continue
		if park.habitats.route(from,c).is_empty():continue
		var d:=from.distance_squared_to(c)
		if d<distance:best=c;distance=d
	return best
func start(i:int,c:Vector2i,food:bool)->bool:
	if not valid(i,c) or (food and (park.habitat_art.items.get(c)!="leaf_rack" or park.habitat_eucalyptus.get(c,0)<=0)):return false
	var uid:int=park.population.records[i].id
	if states.has(uid) or reservations.has(c):return false
	var route:Array[Vector2i]=park.habitats.route(park.construction.cell(park.animals[i].position),c)
	if route.is_empty():return false
	reservations[c]=uid
	states[uid]={"cell":c,"phase":"walk","route":route,"food":food,"remaining":0.0,"height":float(HEIGHTS[park.habitat_art.items[c]])}
	park.brains[i].reset()
	return true
func step(i:int,dt:float)->Variant:
	var uid:int=park.population.records[i].id
	if not eligible(i):
		if states.has(uid):release(uid)
		return null
	if park.crisis.ill(i):
		if states.has(uid):release(uid)
		return null
	var welfare:Dictionary=park.welfare.individuals[i]
	if not states.has(uid):
		if welfare.water<42:return null
		var hungry:bool=park.hunger[i]<65
		var candidate:Variant=source(i,true) if hungry else source(i,false) if welfare.energy<86 else null
		if candidate!=null:start(i,candidate,hungry)
		else:return null
	var state:Dictionary=states[uid]
	var cell:Vector2i=state.cell
	if not valid(i,cell):
		release(uid)
		return null
	var animal:Node3D=park.animals[i]
	var center:Vector3=park.construction.cell_world(cell)
	var base:Vector3=center+Vector3(.28,0,0)
	base=park.construction.grounded(base)
	var top:=base+Vector3.UP*float(state.height)
	if state.phase=="walk":
		park.actions[i]="前往攀爬設施"
		if not state.route.is_empty():
			var next:Vector2i=state.route[0]
			if park.move_animal(i,park.cell_slot(i,next),dt):state.route.pop_front()
			return ""
		if not park.move_animal(i,base,dt):return ""
		state.phase="up"
		animal.position=base
		return ""
	if state.phase=="up":
		park.actions[i]="攀爬上樹"
		animal.position=animal.position.move_toward(top,dt*.72)
		animal.rotation.y=0
		animal.rotation.z=PI*.38
		animal.get_meta("contact_shadow").visible=false
		park.animate(i,"walk")
		if animal.position.distance_to(top)<.025:
			state.phase="perch";state.remaining=4.0 if state.food else 8.0
			animal.rotation.z=0
			if state.food:
				if park.habitat_eucalyptus.get(cell,0)<=0:state.phase="down"
				else:
					park.habitat_eucalyptus[cell]-=1
					park.hunger[i]=minf(100,park.hunger[i]+38)
					park.guide.tutorial.animal_event(i,"food")
					park.persist()
		return ""
	if state.phase=="perch":
		park.actions[i]="樹上進食" if state.food else "樹上休息"
		park.animate(i,"eat" if state.food else "rest")
		state.remaining-=dt
		if state.remaining<=0 or welfare.water<35:state.phase="down"
		return "" if state.food else "tree_rest"
	if state.phase=="down":
		park.actions[i]="安全爬下樹"
		animal.rotation.z=PI*.38
		park.animate(i,"walk")
		animal.position=animal.position.move_toward(base,dt*.8)
		if animal.position.distance_to(base)<.025:release(uid)
		return ""
	return null
