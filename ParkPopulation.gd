extends RefCounted
## Stable identities and reproductive records. All times are accelerated gameplay values.
const YEAR_SECONDS := 240.0
const MAX_ANIMALS := 24
const SPECIES := preload("res://ParkSpecies.gd").DATA
var profiles: Dictionary=SPECIES.duplicate(true)
var park: Node
var records: Array[Dictionary]=[]
var eggs: Array[Dictionary]=[]
var egg_nodes: Dictionary={}
var next_id:=3
var births:=0
var deaths:=0
var last_event: String=""
var rng:=RandomNumberGenerator.new()
var scan_time:=0.0

func _init(p: Node):
	park=p
	for key in profiles: profiles[key]["ecology"]=preload("res://ParkSpecies.gd").ecology(key)
	rng.seed=938271
	records.append(founder(1,"栗子","F",2.6,0.5))
	records.append(founder(2,"阿栗","M",2.2,0.0))

func founder(id: int,name: String,sex: String,age: float,size: float,species: String="capybara") -> Dictionary:
	return {"id":id,"name":name,"species":species,"sex":sex,"age":age,"genes":{"size":size,"vitality":0.5,"fertility":0.5},"parents":[],"cooldown":180.0,"court":0.0,"mate":-1,"pregnancy":{}}

func profile(record: Dictionary) -> Dictionary:
	return profiles[record.species]

func stage(record: Dictionary) -> String:
	if record.age<profile(record).adult:
		return "幼年"
	if record.age>=profile(record).elder:
		return "老年"
	return "成年"

func scale_of(record: Dictionary) -> float:
	var growth:=lerpf(0.48,1.0,clampf(record.age/profile(record).adult,0,1))
	return growth*lerpf(0.88,1.12,record.genes.size)

func apply_traits(i: int):
	var r:=records[i]
	park.animals[i].scale=Vector3.ONE*scale_of(r)
	park.brains[i].speed=(1.28 if r.id%2==1 else 1.13)*lerpf(0.75,1.0,clampf(r.age/profile(r).adult,0,1))
	if r.species!="capybara":
		park.brains[i].speed=profile(r).speed*lerpf(0.75,1.0,clampf(r.age/profile(r).adult,0,1))
	if stage(r)=="老年":
		park.brains[i].speed*=0.8

func index_of(id: int) -> int:
	for i in records.size():
		if records[i].id==id:
			return i
	return -1

func related(a: Dictionary,b: Dictionary) -> bool:
	if a.id==b.id or a.parents.has(b.id) or b.parents.has(a.id):
		return true
	for id in a.parents:
		if b.parents.has(id):
			return true
	return false

func pending_count() -> int:
	var count:=records.size()+eggs.size()
	for r in records:
		if not r.pregnancy.is_empty():
			count+=1
	return count

func eligible(i: int) -> bool:
	var r:=records[i]
	return not park.crisis.ill(i) and not park.crisis.escaped(i) and stage(r)=="成年" and r.cooldown<=0 and r.pregnancy.is_empty() and park.welfare_scores(i).min()>=55 and park.welfare.overall(park.welfare_scores(i))>=72

func room(i: int) -> bool:
	var required: float=profile(records[i]).area
	for j in records.size():
		if park.same_habitat(i,j):
			required+=profile(records[j]).area
			if not records[j].pregnancy.is_empty():
				required+=profile(records[j]).area
	var area:=79.2
	if park.relocated[i]:
		var id: int=park.habitats.region_at(park.construction.cell(park.animals[i].position))
		if not park.habitats.usable(id):
			return false
		area=park.habitats.regions[id].area
	for egg in eggs:
		if egg.relocated==park.relocated[i] and (not egg.relocated or park.habitats.region_at(park.construction.cell(egg.position))==park.habitats.region_at(park.construction.cell(park.animals[i].position))):
			required+=profile(egg.child).area
	return area>=required

func compatible(i: int,j: int) -> bool:
	var a:=records[i]
	var b:=records[j]
	return a.sex=="F" and b.sex=="M" and a.species==b.species and not related(a,b) and park.same_habitat(i,j) and eligible(i) and eligible(j)

func offspring(a: Dictionary,b: Dictionary) -> Dictionary:
	var genes: Dictionary={}
	for k in a.genes:
		genes[k]=clampf((a.genes[k]+b.genes[k])*0.5+rng.randf_range(-0.12,0.12),0,1)
	var id:=next_id
	next_id+=1
	return {"id":id,"name":"幼獸 %d"%id,"species":a.species,"sex":"F" if rng.randf()<0.5 else "M","age":0.0,"genes":genes,"parents":[a.id,b.id],"cooldown":0.0,"court":0.0,"mate":-1,"pregnancy":{}}

func conceive(i: int,j: int) -> bool:
	if pending_count()>=MAX_ANIMALS or not compatible(i,j) or not room(i):
		return false
	var a:=records[i]
	var b:=records[j]
	a.pregnancy={"remaining":profile(a).gestation,"child":offspring(a,b)}
	a.court=0.0
	a.mate=-1
	b.cooldown=140.0
	last_event="%s 懷孕"%a.name if profile(a).mode=="live" else "%s 即將產蛋"%a.name
	return true

func finish_pregnancy(i: int):
	var r:=records[i]
	var child: Dictionary=r.pregnancy.child
	r.pregnancy={}
	r.cooldown=160.0
	var pos: Vector3=park.birth_position(i)
	if profile(r).mode=="egg":
		var egg: Dictionary={"child":child,"remaining":profile(r).incubation,"position":pos,"relocated":park.relocated[i]}
		eggs.append(egg)
		draw_egg(egg)
		last_event="%s 產蛋"%r.name
	else:
		add_child_record(child,pos,park.relocated[i])

func add_child_record(child: Dictionary,pos: Vector3,relocated: bool):
	records.append(child)
	park.append_individual(child,pos,relocated)
	births+=1
	last_event="%s 出生"%child.name
	park.population_changed()

func draw_egg(egg: Dictionary):
	egg.position=park.construction.grounded(egg.position)
	var n: Node3D=park.shape(park,egg.position+Vector3.UP*0.24,Vector3(0.34,0.48,0.34),"efe0b6",true)
	egg_nodes[egg.child.id]=n

func eggs_safe() -> bool:
	for egg in eggs:
		if egg.relocated and not park.habitats.usable(park.habitats.region_at(park.construction.cell(egg.position))):
			return false
	return true

func step(dt: float):
	var living_before:=records.size()
	for i in range(eggs.size()-1,-1,-1):
		var egg:=eggs[i]
		egg.remaining-=dt
		if egg.remaining<=0:
			var node: Node3D=egg_nodes.get(egg.child.id)
			if is_instance_valid(node):
				node.queue_free()
			egg_nodes.erase(egg.child.id)
			eggs.remove_at(i)
			add_child_record(egg.child,egg.position,egg.relocated)
	for i in range(living_before-1,-1,-1):
		var r:=records[i]
		r.age+=dt/YEAR_SECONDS
		r.cooldown=maxf(0,r.cooldown-dt)
		var max_age: float=profile(r).lifespan*lerpf(0.9,1.1,r.genes.vitality)
		if r.age>=max_age:
			deaths+=1
			last_event="%s 自然死亡"%r.name
			records.remove_at(i)
			park.remove_individual(i)
			continue
		if not r.pregnancy.is_empty():
			r.pregnancy.remaining-=dt
			if r.pregnancy.remaining<=0:
				finish_pregnancy(i)
	scan_time+=dt
	if scan_time<0.5:
		return
	var interval:=scan_time
	scan_time=0.0
	for i in records.size():
		apply_traits(i)
		var r:=records[i]
		if r.sex!="F" or not eligible(i) or not room(i) or pending_count()>=MAX_ANIMALS:
			r.court=0.0
			r.mate=-1
			continue
		var mate: int=index_of(r.mate)
		if mate<0 or not compatible(i,mate):
			r.court=0.0
			r.mate=-1
			mate=-1
			var nearest:=INF
			for j in records.size():
				if compatible(i,j):
					var distance: float=park.animals[i].position.distance_to(park.animals[j].position)
					if distance<nearest:
						nearest=distance
						mate=j
			if mate>=0:
				r.mate=records[mate].id
		if mate<0:
			continue
		if park.near_companion(i,mate):
			r.court+=interval
			if r.court>=lerpf(15.0,7.0,r.genes.fertility):
				conceive(i,mate)
		else:
			r.court=maxf(0,r.court-interval*0.5)
			# Courtship is a low-priority social goal. Basic needs are never interrupted.
			var brain: RefCounted=park.brains[i]
			if brain.intent in ["","idle","explore","social"] and park.hunger[i]>=58 and park.welfare.individuals[i].water>=55 and park.welfare.individuals[i].energy>=50:
				var target: Variant=park.construction.cell(park.animals[mate].position) if park.relocated[i] else park.animals[mate].position+(park.animals[i].position-park.animals[mate].position).normalized()*0.9
				park.plan_goal(i,"social",target,mate)
				brain.remaining=10.0

func description(i: int) -> String:
	var r:=records[i]
	var text: String="%s｜%s｜%.1f 歲｜%s" % [profile(r).name,"雌性" if r.sex=="F" else "雄性",r.age,stage(r)]
	if not r.pregnancy.is_empty():
		text+="｜%s %.0f 秒"%["懷孕" if profile(r).mode=="live" else "待產蛋",maxf(0,r.pregnancy.remaining)]
	elif r.court>0:
		text+="｜求偶中"
	return text

func genetic_text(i: int) -> String:
	var g: Dictionary=records[i].genes
	return "遺傳 體型 %d｜活力 %d｜生育 %d" % [roundi(g.size*100),roundi(g.vitality*100),roundi(g.fertility*100)]

func snapshot() -> Dictionary:
	return {"records":records.duplicate(true),"eggs":eggs.duplicate(true),"next":next_id,"births":births,"deaths":deaths,"rng":rng.state,"event":last_event}

func valid_record(r: Variant) -> bool:
	if not r is Dictionary or not ["id","name","species","sex","age","genes","parents","cooldown","court","mate","pregnancy"].all(func(k): return r.has(k)):
		return false
	if not r.id is int or r.id<1 or not r.name is String or not profiles.has(r.species) or r.sex not in ["F","M"] or not r.parents is Array or not r.pregnancy is Dictionary or not r.genes is Dictionary:
		return false
	for k in ["size","vitality","fertility"]:
		if not r.genes.has(k) or not (r.genes[k] is float or r.genes[k] is int) or not is_finite(float(r.genes[k])) or r.genes[k]<0 or r.genes[k]>1:
			return false
	for k in ["age","cooldown","court"]:
		if not (r[k] is float or r[k] is int) or not is_finite(float(r[k])) or r[k]<0:
			return false
	return r.mate is int

func restore(data: Variant) -> bool:
	if not data is Dictionary or not data.get("records") is Array or data.records.size()>MAX_ANIMALS:
		return false
	var ids: Dictionary={}
	for r in data.records:
		if not valid_record(r) or ids.has(r.id):
			return false
		ids[r.id]=true
	records.assign(data.records)
	next_id=maxi(3,int(data.get("next",3)))
	births=maxi(0,int(data.get("births",0)))
	deaths=maxi(0,int(data.get("deaths",0)))
	last_event=str(data.get("event",""))
	if data.get("rng") is int:
		rng.state=data.rng
	for r in records:
		next_id=maxi(next_id,r.id+1)
		if not r.pregnancy.is_empty() and (not r.pregnancy.has("child") or not valid_record(r.pregnancy.child) or not r.pregnancy.has("remaining") or ids.has(r.pregnancy.child.id)):
			r.pregnancy={}
		if not r.pregnancy.is_empty():
			ids[r.pregnancy.child.id]=true
			next_id=maxi(next_id,r.pregnancy.child.id+1)
	for egg in data.get("eggs",[]):
		if pending_count()>=MAX_ANIMALS:
			break
		if egg is Dictionary and egg.has("child") and valid_record(egg.child) and not ids.has(egg.child.id) and egg.get("position") is Vector3 and egg.has("remaining") and egg.get("relocated") is bool:
			eggs.append(egg)
			ids[egg.child.id]=true
			next_id=maxi(next_id,egg.child.id+1)
	return true
