extends RefCounted
## Stable identities and reproductive records. All times are accelerated gameplay values.
const YEAR_SECONDS := 240.0
const MAX_ANIMALS := 24
const GENE_KEYS := ["size","vitality","fertility","resistance","adaptation"]
const HISTORY_LIMIT := 512
const MARKET_PERIOD := 120.0
var history: Dictionary={}
var claimed: Dictionary={}
var evidence: Dictionary={}
var market_age:=0.0
var market_slots: Dictionary={}
var care: Dictionary={}
var care_targets: Dictionary={}
var diversity_time: Dictionary={}
var diversity_scan:=0.0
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
	return {"id":id,"name":name,"species":species,"sex":sex,"age":age,"genes":{"size":size,"vitality":0.5,"fertility":0.5,"resistance":0.5,"adaptation":0.5},"parents":[],"generation":0,"breeding":true,"preferred":-1,"care":0.0,"cooldown":180.0,"court":0.0,"mate":-1,"pregnancy":{}}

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
	# Modest adult sexual size dimorphism, visual only. Does not change prices,
	# collision, habitat needs, genetics, or the original juvenile growth curve.
	var model:Node3D=park.animals[i].get_meta("motion_model")
	if r.species=="indian_peafowl":
		park.peafowl_plumage(model,r.sex=="M" and r.age>=profile(r).adult)
	if r.species in ["lion","tiger","elephant"]:
		var adulthood:float=clampf(r.age/float(profile(r).adult),0,1)
		if r.species=="lion":
			var mane:=model.find_child("Mane",true,false) as MeshInstance3D
			if mane:mane.visible=r.sex=="M" and adulthood>=1.
		var factor:float=lerpf(1.0,1.045 if r.sex=="M" else .97,adulthood)
		model.scale=Vector3(model.get_meta("original_visual_scale"))*factor
		var y:float=float(model.get_meta("original_visual_y"))*factor
		model.set_meta("base_y",y)

	park.brains[i].speed=(1.28 if r.id%2==1 else 1.13)*lerpf(0.75,1.0,clampf(r.age/profile(r).adult,0,1))
	if r.species!="capybara":
		park.brains[i].speed=profile(r).speed*lerpf(0.75,1.0,clampf(r.age/profile(r).adult,0,1))
	park.brains[i].speed*=lerpf(.9,1.1,float(r.genes.vitality))
	if stage(r)=="老年":
		park.brains[i].speed*=0.8

func index_of(id: int) -> int:
	for i in records.size():
		if records[i].id==id:
			return i
	return -1

func lookup(uid: int) -> Dictionary:
	var i:=index_of(uid)
	return records[i] if i>=0 else history.get(uid,{})

func normalize(r: Dictionary):
	if r.get("species")=="tapir" and str(r.get("name","")).begins_with("馬來貘 "):
		var suffix:String=str(r.name).trim_prefix("馬來貘 ")
		if suffix.is_valid_int():r.name="低地貘 "+suffix
	for k in GENE_KEYS:
		var value: Variant=r.genes.get(k,.5)
		r.genes[k]=clampf(float(value),0,1) if (value is float or value is int) and is_finite(float(value)) else .5
	r.breeding=r.get("breeding",true)==true
	r.preferred=int(r.get("preferred",-1)) if r.get("preferred",-1) is int else -1
	r.generation=maxi(0,int(r.get("generation",0)))
	r.care=clampf(float(r.get("care",0.0)),0,60) if r.get("care",0) is float or r.get("care",0) is int else 0.0
	# Older records retain known parent IDs; unknown ancestors are not invented.
	r.parents=r.parents.filter(func(id):return id is int and id>0 and id!=r.id).slice(0,2)

func ancestors(r: Dictionary,depth:=3) -> Dictionary:
	var out: Dictionary={r.id:true}
	var frontier: Array=r.parents.duplicate()
	for level in depth:
		var next: Array=[]
		for uid in frontier:
			if out.has(uid): continue
			out[uid]=true
			var parent:=lookup(uid)
			if not parent.is_empty(): next.append_array(parent.parents)
		frontier=next
	return out

func related(a: Dictionary,b: Dictionary) -> bool:
	var aa:=ancestors(a)
	var bb:=ancestors(b)
	for uid in aa:
		if bb.has(uid): return true
	return false

func inferred_generation(r: Dictionary,depth:=8) -> int:
	var generation: int=r.get("generation",0)
	if depth<=0: return generation
	for uid in r.parents:
		var ancestor:=lookup(uid)
		generation=maxi(generation,1 if ancestor.is_empty() else 1+inferred_generation(ancestor,depth-1))
	return generation

func archive(r: Dictionary,status: String):
	var copy: Dictionary={"id":r.id,"name":r.name,"species":r.species,"sex":r.sex,"age":r.age,"genes":r.genes.duplicate(),"parents":r.parents.duplicate(),"generation":r.get("generation",0),"status":status}
	history[r.id]=copy
	diversity_time.erase(r.species)
	care.erase(r.id)
	care_targets.erase(r.id)

func prune_history():
	if history.size()<=HISTORY_LIMIT: return
	var protected: Dictionary={}
	var living: Array=records.duplicate()
	for r in records:
		if not r.pregnancy.is_empty(): living.append(r.pregnancy.child)
	for egg in eggs: living.append(egg.child)
	for r in living: protected.merge(ancestors(r),true)
	var keys:=history.keys()
	keys.sort()
	for uid in keys:
		if history.size()<=HISTORY_LIMIT: break
		if not protected.has(uid): history.erase(uid)

func family(uid: int) -> Dictionary:
	var r:=lookup(uid)
	if r.is_empty(): return {}
	var grandparents: Array=[]
	for parent in r.parents:
		var a:=lookup(parent)
		if not a.is_empty():
			for id in a.parents:
				if not grandparents.has(id): grandparents.append(id)
	var children: Array=[]
	for child in records+history.values():
		if child.parents.has(uid) and not children.has(child.id): children.append(child.id)
	return {"parents":r.parents,"grandparents":grandparents,"children":children,"generation":r.get("generation",0)}

func member_text(uid: int) -> String:
	var r:=lookup(uid)
	if r.is_empty(): return "#%d 血統未知"%uid
	return "%s #%d｜%s｜%s"%[r.name,uid,r.get("status","園內"),gene_text(r.genes)]

func breed_reason(i: int) -> String:
	var r:=records[i]
	if not r.get("breeding",true): return "繁殖停用"
	if park.crisis.ill(i) or park.crisis.escaped(i): return "疾病或逃脫"
	if stage(r)!="成年": return "年齡不符"
	if not r.pregnancy.is_empty(): return "繁殖中"
	if r.cooldown>0: return "冷卻 %.0f 秒"%r.cooldown
	if park.welfare_scores(i).min()<55 or park.welfare.overall(park.welfare_scores(i))<72: return "福利不足"
	if pending_count()>=park.capacity.animal_limit(): return "容量已滿"
	if not room(i): return "棲地空間不足"
	if r.species in preload("res://ParkSpecies.gd").PHASE244 and r.sex=="F" and park.aviary.nest_for(i)==null:return "缺少可用巢穴"
	return ""

func pair_reason(i: int,j: int) -> String:
	if i==j or i<0 or j<0 or i>=records.size() or j>=records.size(): return "無配對"
	var a:=records[i]; var b:=records[j]
	if a.species!=b.species or a.sex==b.sex: return "物種或性別不符"
	if related(a,b): return "三代內有共同血統"
	if not park.same_habitat(i,j): return "不同棲地"
	var reason:=breed_reason(i)
	if not reason.is_empty(): return reason
	return breed_reason(j)

func set_breeding(uid: int,enabled: bool) -> bool:
	var i:=index_of(uid)
	if i<0: return false
	records[i].breeding=enabled
	records[i].court=0.0
	records[i].mate=-1
	return true

func set_preferred(uid: int,other: int) -> bool:
	var i:=index_of(uid); var j:=index_of(other)
	if i<0: return false
	if other!=-1 and (j<0 or i==j or records[i].species!=records[j].species or records[i].sex==records[j].sex or related(records[i],records[j])): return false
	records[i].preferred=other
	records[i].court=0.0
	records[i].mate=-1
	return true

func candidate(key: String,sex: String) -> Dictionary:
	var token:=key+":"+sex
	var random:=RandomNumberGenerator.new()
	random.seed=abs(hash("%s:%d:%d"%[token,int(market_age/MARKET_PERIOD),int(market_slots.get(token,0))]))
	var r:=founder(next_id,SPECIES[key].name,sex,float(SPECIES[key].adult)+random.randf_range(.2,.8),.5,key)
	for k in GENE_KEYS: r.genes[k]=random.randf_range(.22,.82)
	return r

func consume_candidate(key: String,sex: String):
	var token:=key+":"+sex
	market_slots[token]=int(market_slots.get(token,0))+1

func dependency(i: int) -> float:
	var r:=records[i]
	if stage(r)!="幼年": return 0.0
	var duration:=.75 if profile(r).ecology.group else .60
	return clampf(1.0-r.age/(float(profile(r).adult)*duration),0,1)

func parent_index(i: int) -> int:
	if dependency(i)<=0: return -1
	for uid in records[i].parents:
		var j:=index_of(uid)
		if j>=0 and park.same_habitat(i,j) and not park.crisis.ill(j): return j
	return -1

func needs_keeper(i: int) -> bool:
	return dependency(i)>.05 and parent_index(i)<0 and records[i].get("care",0.0)<=0 and not park.crisis.escaped(i)

func tend(i: int) -> bool:
	if i<0 or i>=records.size() or not needs_keeper(i): return false
	records[i].care=45.0
	care[records[i].id]=true
	return true

func care_stress(i: int) -> float:
	var uid: int=records[i].id
	return dependency(i)*(-6.0 if care.get(uid,false) or records[i].get("care",0)>0 else 15.0)

func parental_goal(i: int) -> bool:
	if park.ecology.essential(i): return false
	var uid: int=records[i].id
	var j:=index_of(care_targets.get(uid,-1))
	if j<0 or parent_index(j)!=i or not park.same_habitat(i,j): return false
	if park.brains[i].social_cooldown>0: return false
	var pos: Vector3=park.animals[j].position
	park.plan_goal(i,"herd",park.ecology.target(i,pos),j)
	if park.brains[i].intent!="herd": return false
	park.brains[i].activity="parent_care"
	park.brains[i].remaining=4.0
	return true

func sample_care():
	care.clear(); care_targets.clear()
	for i in records.size():
		if dependency(i)<=0: continue
		var j:=parent_index(i)
		if j>=0:
			care[records[i].id]=park.near_companion(i,j) and not park.crisis.ill(j)
			if not care_targets.has(records[j].id) or not care[records[i].id]:
				care_targets[records[j].id]=records[i].id
		else: care[records[i].id]=records[i].get("care",0)>0

func stats(key: String) -> Dictionary:
	var result: Dictionary={"count":0,"F":0,"M":0,"幼年":0,"成年":0,"老年":0,"pregnant":0,"eggs":0,"eligible":0,"risk":0,"pairs":0,"diversity":0.0}
	var members: Array=[]
	for i in records.size():
		var r:=records[i]
		if r.species!=key: continue
		members.append(i)
		result.count+=1
		result[r.sex]+=1
		result[stage(r)]+=1
		if not r.pregnancy.is_empty(): result.pregnant+=1
		if breed_reason(i).is_empty(): result.eligible+=1
	for egg in eggs:
		if egg.child.species==key: result.eggs+=1
	var diverse:=0
	var total:=0
	var variation:=0.0
	for a in members.size():
		for b in range(a+1,members.size()):
			var i: int=members[a]; var j: int=members[b]
			var kin:=related(records[i],records[j])
			total+=1
			if not kin: diverse+=1
			for k in GENE_KEYS: variation+=absf(float(records[i].genes.get(k,.5))-float(records[j].genes.get(k,.5)))/5.0
			if records[i].sex!=records[j].sex:
				result.pairs+=1
				if kin: result.risk+=1
	result.diversity=clampf(80.0*diverse/maxi(1,total)+20.0*minf(1.0,variation/maxi(1,total)*4.0),0,100)
	return result

func record_evidence(r: Dictionary,kind: String):
	if r.parents.size()!=2: return
	var e: Dictionary=evidence.get(r.species,{})
	e[kind]=true
	evidence[r.species]=e

func diverse_population(key: String) -> bool:
	var st:=stats(key)
	return st.count>=3 and st.F>0 and st.M>0 and st.diversity>=65

func sample_diversity(dt: float):
	diversity_scan+=dt
	if diversity_scan<5.0: return
	var span:=minf(diversity_scan,5.0)
	diversity_scan=0.0
	var keys: Dictionary={}
	for r in records: keys[r.species]=true
	for key in diversity_time.keys():
		if not keys.has(key): diversity_time.erase(key)
	for key in keys:
		diversity_time[key]=minf(30.0,float(diversity_time.get(key,0))+span) if diverse_population(key) else 0.0

func conservation_status(key: String) -> Array[bool]:
	var e: Dictionary=evidence.get(key,{})
	var dino: bool=key in park.research.DINOS
	var diversity: bool=diversity_time.get(key,0)>=30 and diverse_population(key)
	var released: bool=e.get("released",false)
	return [e.get("birth",false),e.get("healthy",false),diversity,e.get("ready",false) if dino else released]

func claim(key: String,task: int) -> bool:
	if not SPECIES.has(key) or task<0 or task>4: return false
	var token:=key+":"+str(task)
	if claimed.has(token): return false
	var status:=conservation_status(key)
	if task==4:
		for t in 4:
			if not claimed.has(key+":"+str(t)): return false
	elif not status[task]: return false
	claimed[token]=true
	park.research.conservation+=3 if task<4 else 5
	park.research.reputation=minf(100.0,park.research.reputation+(1.0 if task<4 else 3.0))
	return true

func pending_count() -> int:
	var count:=records.size()+eggs.size()
	for r in records:
		if not r.pregnancy.is_empty():
			count+=1
	return count

func eligible(i: int) -> bool:
	var r:=records[i]
	return r.get("breeding",true) and not park.crisis.ill(i) and not park.crisis.escaped(i) and stage(r)=="成年" and r.cooldown<=0 and r.pregnancy.is_empty() and park.welfare_scores(i).min()>=55 and park.welfare.overall(park.welfare_scores(i))>=72

func room(i: int) -> bool:
	if preload("res://ParkSpecies.gd").MARINE.has(records[i].species):return park.aquarium.rejection(records[i].species,park.crisis.home_id(i)).is_empty()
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
	return a.sex=="F" and b.sex=="M" and a.species==b.species and not related(a,b) and park.same_habitat(i,j) and eligible(i) and eligible(j) and (a.species not in preload("res://ParkSpecies.gd").PHASE244 or park.aviary.nest_for(i)!=null)

func offspring(a: Dictionary,b: Dictionary) -> Dictionary:
	var genes: Dictionary={}
	for k in GENE_KEYS:
		genes[k]=clampf((float(a.genes.get(k,.5))+float(b.genes.get(k,.5)))*0.5+rng.randf_range(-0.12,0.12),0,1)
	var id:=next_id
	next_id+=1
	return {"id":id,"name":"幼獸 %d"%id,"species":a.species,"sex":"F" if rng.randf()<0.5 else "M","age":0.0,"genes":genes,"parents":[a.id,b.id],"generation":maxi(a.get("generation",0),b.get("generation",0))+1,"breeding":true,"preferred":-1,"care":0.0,"cooldown":0.0,"court":0.0,"mate":-1,"pregnancy":{}}

func conceive(i: int,j: int) -> bool:
	if pending_count()>=park.capacity.animal_limit() or not compatible(i,j) or not room(i):
		return false
	var a:=records[i]
	var b:=records[j]
	var nest:Variant=park.aviary.nest_for(i) if a.species in preload("res://ParkSpecies.gd").PHASE244 else null
	a.pregnancy={"remaining":profile(a).gestation,"child":offspring(a,b)}
	if nest!=null:a.pregnancy.nest=nest
	a.court=0.0
	a.mate=-1
	b.cooldown=140.0
	last_event="%s 懷孕"%a.name if profile(a).mode=="live" else "%s 即將產蛋"%a.name
	return true

func finish_pregnancy(i: int):
	var r:=records[i]
	var child: Dictionary=r.pregnancy.child
	var nest:Variant=r.pregnancy.get("nest")
	if r.species in preload("res://ParkSpecies.gd").PHASE244 and (not park.aviary.props.has(nest) or park.aviary.region(nest)!=park.aviary.region(park.construction.cell(park.animals[i].position))):
		nest=park.aviary.nest_for(i)
		if nest==null:r.pregnancy.remaining=2.0;return
	r.pregnancy={}
	r.cooldown=160.0
	var pos: Vector3=park.birth_position(i)
	if profile(r).mode=="egg":
		var egg: Dictionary={"child":child,"remaining":profile(r).incubation,"position":pos,"relocated":park.relocated[i]}
		if nest is Vector2i:
			egg.nest=nest;egg.position=park.construction.cell_world(nest)
		if r.species in ["green_sea_turtle","hawksbill"]:
			var space:Dictionary=park.aquarium.space(park.crisis.home_id(i),r.species)
			if space.shore!=null:
				egg.position=park.construction.cell_world(space.shore)
				for d:Vector2i in park.aquarium.DIR:egg.position.y=maxf(egg.position.y,park.aquarium.depth(space.shore+d))
		eggs.append(egg)
		draw_egg(egg)
		last_event="%s 產蛋"%r.name
	else:
		add_child_record(child,pos,park.relocated[i])

func add_child_record(child: Dictionary,pos: Vector3,relocated: bool):
	normalize(child)
	records.append(child)
	record_evidence(child,"birth")
	park.append_individual(child,pos,relocated)
	births+=1
	if park.challenge.is_story() and child.parents.is_empty() and child.species in park.research.DINOS:park.challenge.career.hatches+=1
	last_event="%s 出生"%child.name
	park.population_changed()

func draw_egg(egg: Dictionary):
	if egg.get("marine_embryo",false):return
	if not preload("res://ParkSpecies.gd").MARINE.has(egg.child.species):egg.position=park.construction.grounded(egg.position)
	var height:float=0.0
	if egg.get("nest") is Vector2i and park.aviary!=null and park.aviary.props.has(egg.nest):height=float(park.aviary.PROPS[park.aviary.props[egg.nest]][2])
	var size:Vector3=Vector3(.34,.48,.34)
	if preload("res://ParkSpecies.gd").EXHIBIT.has(egg.child.species):
		size*=clampf(float(SPECIES[egg.child.species].length)*.26,.065,.55)
	var n: Node3D=park.shape(park,egg.position+Vector3.UP*(size.y*.5+height),size,"efe0b6",true)
	egg_nodes[egg.child.id]=n

func reconcile_nests():
	for egg in eggs:
		if not egg.has("nest"):continue
		if not park.aviary.props.has(egg.nest) or park.aviary.region(egg.nest)<0:
			egg.erase("nest")
		if is_instance_valid(egg_nodes.get(egg.child.id)):egg_nodes[egg.child.id].queue_free()
		draw_egg(egg)

func eggs_safe() -> bool:
	for egg in eggs:
		if egg.relocated and not park.habitats.usable(park.habitats.region_at(park.construction.cell(egg.position))):
			return false
	return true

func step(dt: float):
	market_age+=dt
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
			add_child_record(egg.child,park.construction.grounded(egg.position),egg.relocated)
	for i in range(living_before-1,-1,-1):
		var r:=records[i]
		r.age+=dt/YEAR_SECONDS
		r.care=maxf(0.0,float(r.get("care",0))-dt)
		r.cooldown=maxf(0,r.cooldown-dt)
		var max_age: float=profile(r).lifespan*lerpf(0.9,1.1,r.genes.vitality)
		if r.age>=max_age:
			deaths+=1
			last_event="%s 自然死亡"%r.name
			archive(r,"死亡")
			records.remove_at(i)
			park.remove_individual(i)
			prune_history()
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
	sample_care()
	sample_diversity(interval)
	for i in records.size():
		apply_traits(i)
		var r:=records[i]
		if r.parents.size()==2: record_evidence(r,"birth")
		if r.parents.size()==2 and not park.crisis.ill(i) and not park.crisis.escaped(i) and park.welfare.individuals[i].health>=80 and park.welfare.overall(park.welfare_scores(i))>=75:
			if stage(r)!="幼年": record_evidence(r,"healthy")
			if stage(r)=="成年" and r.pregnancy.is_empty(): record_evidence(r,"ready")
		if r.sex!="F" or not eligible(i) or not room(i) or pending_count()>=park.capacity.animal_limit():
			r.court=0.0
			r.mate=-1
			continue
		var mate: int=index_of(r.mate)
		var preferred:=index_of(r.get("preferred",-1))
		if preferred<0:
			for j in records.size():
				if records[j].get("preferred",-1)==r.id and compatible(i,j): preferred=j; break
		if preferred>=0 and compatible(i,preferred) and preferred!=mate:
			mate=preferred; r.mate=records[mate].id; r.court=0.0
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
			if r.court>=lerpf(15.0,7.0,(float(r.genes.fertility)+float(records[mate].genes.fertility))*.5):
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

func gene_text(g: Dictionary) -> String:
	return "遺傳 體型 %d｜活力 %d｜生育 %d｜抗病 %d｜適應 %d"%[roundi(g.get("size",.5)*100),roundi(g.get("vitality",.5)*100),roundi(g.get("fertility",.5)*100),roundi(g.get("resistance",.5)*100),roundi(g.get("adaptation",.5)*100)]

func genetic_text(i: int) -> String:
	return gene_text(records[i].genes)

func snapshot() -> Dictionary:
	return {"records":records.duplicate(true),"eggs":eggs.duplicate(true),"next":next_id,"births":births,"deaths":deaths,"rng":rng.state,"event":last_event,"history":history.duplicate(true),"claimed":claimed.duplicate(),"evidence":evidence.duplicate(true),"market_age":market_age,"market_slots":market_slots.duplicate(),"diversity_time":diversity_time.duplicate()}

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
	if not data is Dictionary or not data.get("records") is Array or data.records.size()>park.capacity.animal_limit():
		return false
	var ids: Dictionary={}
	for r in data.records:
		if not valid_record(r) or ids.has(r.id):
			return false
		ids[r.id]=true
	records.assign(data.records)
	eggs.clear()
	history.clear(); claimed.clear(); evidence.clear(); market_slots.clear(); care.clear(); care_targets.clear()
	for uid in data.get("history",{}) if data.get("history") is Dictionary else {}:
		var r: Variant=data.history[uid]
		if uid is int and uid>0 and not ids.has(uid) and r is Dictionary and r.get("id")==uid and r.get("parents") is Array and r.get("genes") is Dictionary and SPECIES.has(r.get("species")):
			history[uid]=r
	for key in ["claimed","evidence","market_slots","diversity_time"]:
		if data.get(key) is Dictionary: set(key,data[key].duplicate(true))
	market_age=maxf(0,float(data.get("market_age",0)))
	next_id=maxi(3,int(data.get("next",3)))
	births=maxi(0,int(data.get("births",0)))
	deaths=maxi(0,int(data.get("deaths",0)))
	last_event=str(data.get("event",""))
	if data.get("rng") is int:
		rng.state=data.rng
	for r in records:
		normalize(r)
		next_id=maxi(next_id,r.id+1)
		if not r.pregnancy.is_empty() and (not r.pregnancy.has("child") or not valid_record(r.pregnancy.child) or not r.pregnancy.has("remaining") or ids.has(r.pregnancy.child.id)):
			r.pregnancy={}
		if not r.pregnancy.is_empty():
			normalize(r.pregnancy.child)
			ids[r.pregnancy.child.id]=true
			next_id=maxi(next_id,r.pregnancy.child.id+1)
	for egg in data.get("eggs",[]):
		if pending_count()>=park.capacity.animal_limit():
			break
		if egg is Dictionary and egg.has("child") and valid_record(egg.child) and not ids.has(egg.child.id) and egg.get("position") is Vector3 and egg.has("remaining") and egg.get("relocated") is bool:
			normalize(egg.child)
			eggs.append(egg)
			ids[egg.child.id]=true
			next_id=maxi(next_id,egg.child.id+1)
	for uid in history: next_id=maxi(next_id,int(uid)+1)
	for r in records:
		if r.generation==0 and not r.parents.is_empty(): r.generation=inferred_generation(r)
		if not r.pregnancy.is_empty() and r.pregnancy.child.generation==0: r.pregnancy.child.generation=inferred_generation(r.pregnancy.child)
	for egg in eggs:
		if egg.child.generation==0: egg.child.generation=inferred_generation(egg.child)
	prune_history()
	return true
