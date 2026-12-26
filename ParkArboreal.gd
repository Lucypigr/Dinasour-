extends RefCounted
## Reusable one-cell tree nodes with stable animal IDs, reservations and routes.
const Rack=preload("res://ParkCanopyRack.gd")
const HEIGHTS={"eucalyptus":1.75,"climb_trunk":1.45,"arboreal_frame":1.35,"high_platform":1.65,"leaf_rack":1.20,"rope_high":1.40,"tree_bridge":1.40,"climb_tower":1.80,"hanging_feeder":Rack.HEIGHT,"primate_nest":1.50}
var park:Node
var states:Dictionary={}
var reservations:Dictionary={}
func _init(p:Node):park=p
func eligible(i:int)->bool:
	return park.ecology.profile(i).guild=="arboreal" and park.relocated[i] and not park.crisis.escaped(i)
func ground(i:int):
	park.animals[i].position=park.construction.grounded(park.animals[i].position)
	park.animals[i].rotation.z=0
	var shadow:Node3D=park.animals[i].get_meta("contact_shadow")
	shadow.visible=true
func release(uid:int):
	if states.has(uid):
		var state:Dictionary=states[uid]
		for c in reservations.keys():
			if reservations[c]==uid:reservations.erase(c)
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
func rack(id:int,kind:String="eucalyptus")->Variant:
	for c in park.habitat_art.items:
		if park.habitat_art.items[c]==("leaf_rack" if kind=="eucalyptus" else "hanging_feeder") and park.habitats.region_at(c)==id and park.staff.serviceable(c):return c
	return null
func food_kind(i:int,c:Vector2i)->String:
	return park.food_at(i,c)
func edible(i:int,c:Vector2i)->bool:
	var kind:String=park.habitat_art.items.get(c,"")
	if park.diet(i)=="eucalyptus":return kind=="leaf_rack" and park.habitat_eucalyptus.get(c,0)>0
	return kind=="hanging_feeder" and park.diet(i) in park.specialist_food and park.food_supply(food_kind(i,c)).get(c,0)>0
func source(i:int,food:bool)->Variant:
	var uid:int=park.population.records[i].id
	var from:Vector2i=park.construction.cell(park.animals[i].position)
	var best:Variant=null
	var distance:=INF
	for c:Vector2i in park.habitat_art.items:
		if not valid(i,c) or reservations.get(c,uid)!=uid:continue
		var kind:String=park.habitat_art.items[c]
		if food and not edible(i,c):continue
		if not food and kind in ["leaf_rack","hanging_feeder"]:continue
		if park.habitats.route(from,c).is_empty():continue
		var d:=from.distance_squared_to(c)
		if d<distance:best=c;distance=d
	return best
func start(i:int,c:Vector2i,food:bool)->bool:
	if not valid(i,c) or (food and not edible(i,c)):return false
	var uid:int=park.population.records[i].id
	if states.has(uid) or reservations.has(c):return false
	var route:Array[Vector2i]=park.habitats.route(park.construction.cell(park.animals[i].position),c)
	if route.is_empty():return false
	reservations[c]=uid
	states[uid]={"cell":c,"phase":"walk","route":route,"food":food,"remaining":0.0,"height":float(HEIGHTS[park.habitat_art.items[c]])}
	park.brains[i].reset()
	return true
func feeding_seat(i:int)->float:
	return -.287 if park.population.records[i].species=="red_panda" else Rack.SEAT

# Move around the outside of the deck. Original climb timing controls
# arrival and consumption, even if a player rotates the feeder mid-climb.
func climb_rack(i:int,base:Vector3,yaw:float,height:float,velocity:float,dt:float)->bool:
	var animal:Node3D=park.animals[i]
	var state:Dictionary=states[park.population.records[i].id]
	var progress:=clampf(float(state.get("rack_progress",0. if velocity>0 else height))+dt*velocity,0.,height)
	state.rack_progress=progress
	var t:=progress/height
	# Keep the root outside the planks until the feet clear the rim.
	var rise:=minf(1.,t/.79)
	var crest:=smoothstep(.79,1.,t)
	var x:=lerpf(Rack.FOOT,Rack.LIP,rise)+(feeding_seat(i)-Rack.LIP)*crest
	var pitch:=atan2(height,Rack.FOOT-Rack.LIP)*smoothstep(0.,.24,t)*(1.-smoothstep(.75,.87,t))
	var previous:=animal.position
	animal.position=base+Vector3(x-Rack.FOOT,height*rise,0).rotated(Vector3.UP,yaw)
	animal.rotation=Vector3(0,yaw+PI,pitch)
	park.animate(i,"walk",previous.distance_to(animal.position)/maxf(dt,.001))
	if velocity<0:park.players[i].speed_scale=-absf(park.players[i].speed_scale)
	return progress>=height-.025 if velocity>0 else progress<.025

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
	var feeder:bool=park.habitat_art.items.get(cell)=="hanging_feeder"
	var yaw:float=float(park.habitat_art.rotations.get(cell,0))*PI*.5
	var base:Vector3=center+(Vector3(Rack.FOOT,0,0).rotated(Vector3.UP,yaw) if feeder else Vector3(.28,0,0))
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
		animal.get_meta("contact_shadow").visible=false
		var arrived:=false
		if feeder:
			arrived=climb_rack(i,base,yaw,state.height,.72,dt)
		else:
			animal.position=animal.position.move_toward(top,dt*.72)
			animal.rotation.y=0
			animal.rotation.z=PI*.38
			park.animate(i,"walk")
			arrived=animal.position.distance_to(top)<.025
		if arrived:
			if feeder:state.rack_progress=state.height
			state.phase="perch";state.remaining=4.0 if state.food else 8.0
			animal.rotation.z=0
			if state.food:
				if not edible(i,cell):state.phase="down"
				else:
					var food_type:String=food_kind(i,cell)
					park.food_supply(food_type)[cell]-=1
					park.population.records[i]["last_food"]=food_type
					park.hunger[i]=minf(100,park.hunger[i]+38)
					park.guide.tutorial.animal_event(i,"food")
					park.persist()
		return ""
	if state.phase=="perch":
		if feeder:
			animal.position=top+Vector3(feeding_seat(i)-Rack.FOOT,0,0).rotated(Vector3.UP,yaw)
			animal.rotation.y=yaw+PI
		park.actions[i]="樹上進食" if state.food else "樹上休息"
		park.animate(i,"eat" if state.food else "rest")
		state.remaining-=dt
		if state.remaining<=0 or welfare.water<35:
			state.phase="down"
			if not state.food and welfare.water>=45 and park.population.records[i].species!="koala" and not state.get("crossed",false):
				for offset in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
					var next:Vector2i=cell+offset
					var kind:String=park.habitat_art.items.get(next,"")
					if kind not in ["tree_bridge","rope_high"] or not valid(i,next) or reservations.has(next):continue
					if absf(float(HEIGHTS[kind])-state.height)>.25 or not park.safe_step(i,base,park.construction.cell_world(next)):continue
					reservations[next]=uid;state.next=next;state.phase="cross";state.crossed=true;break
		return "" if state.food else "tree_rest"
	if state.phase=="cross":
		var next:Vector2i=state.next
		if not valid(i,next) or reservations.get(next)!=uid:
			release(uid);return null
		var next_base:Vector3=park.construction.grounded(park.construction.cell_world(next)+Vector3(.28,0,0))
		if not park.safe_step(i,base,next_base):
			release(uid);return null
		var dest:=next_base+Vector3.UP*float(HEIGHTS[park.habitat_art.items[next]])
		park.actions[i]="跨越高架平台";park.animate(i,"walk")
		animal.position=animal.position.move_toward(dest,dt*.8)
		if animal.position.distance_to(dest)<.025:
			reservations.erase(cell);state.cell=next;state.height=HEIGHTS[park.habitat_art.items[next]];state.phase="perch";state.remaining=3.0
		return ""
	if state.phase=="down":
		park.actions[i]="安全爬下樹"
		if feeder:
			if climb_rack(i,base,yaw,state.height,-.8,dt):release(uid)
			return ""
		animal.rotation.z=PI*.38
		park.animate(i,"walk")
		animal.position=animal.position.move_toward(base,dt*.8)
		if animal.position.distance_to(base)<.025:release(uid)
		return ""
	return null
