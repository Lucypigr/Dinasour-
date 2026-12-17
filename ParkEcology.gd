extends RefCounted
## Transient, bounded ecology sampling; stable animal IDs and existing path planner.
const SPECIES=preload("res://ParkSpecies.gd")
const INTERVAL=2.0
var park: Node
var timer:=0.0
var elapsed:=0.0
var profiles: Dictionary={}
var groups: Dictionary={}
var environment: Dictionary={}
var fitness: Dictionary={}
var cooldown: Dictionary={}
var encounters:=0
var scans:=0
var terrain_cache:Dictionary={}
var geometry_signature:=0
var rng:=RandomNumberGenerator.new()

func _init(p: Node):
	park=p
	rng.seed=92483
	for key in SPECIES.DATA: profiles[key]=SPECIES.ecology(key)

func profile(i: int) -> Dictionary:
	return profiles[park.population.records[i].species]

func home(i: int) -> int:
	return park.crisis.home_id(i)

func group_key(i: int) -> String:
	return str(home(i))+":"+str(park.population.records[i].species)

func invalidate():
	terrain_cache.clear()
	timer=0.0
	fitness.clear()
	groups.clear()
	environment.clear()

func group_members(i: int) -> Array:
	var result: Array=[]
	for j in groups.get(group_key(i),[]):
		if j>=0 and j<park.animals.size() and park.same_habitat(i,j) and park.population.records[i].species==park.population.records[j].species:
			result.append(j)
	return result

func social_score(i: int,count: int,space: float,adults:=-1) -> float:
	var p:=profile(i)
	if not p.group:
		if adults<0:
			adults=0
			for j in group_members(i):
				if park.population.stage(park.population.records[j])!="幼年": adults+=1
		return clampf(100.0-maxi(0,adults-1)*(30.0+p.territory*20.0)*(1.0-space*.005),20,100)
	if count<=1: return 35.0
	if count>p.max_group: return clampf(100.0-(count-int(p.max_group))*14.0,20,100)
	# Compatibility: established two-capybara enclosures still meet basic social needs.
	if park.population.records[i].species=="capybara": return 100.0
	return clampf(100.0-(maxi(0,int(p.ideal)-count))*10.0,55,100)

func refresh():
	var signature:int=hash([park.construction.elevations,park.construction.fences,park.construction.fence_styles,park.habitats.regions.size()])
	if signature!=geometry_signature:terrain_cache.clear();geometry_signature=signature
	scans+=1
	groups.clear()
	environment.clear()
	fitness.clear()
	for i in park.animals.size():
		if park.crisis.escaped(i): continue
		var id:=home(i)
		var k:=group_key(i)
		if not groups.has(k): groups[k]=[]
		groups[k].append(i)
		if not environment.has(id):
			environment[id]={"trees":0,"ponds":0,"shelter":0,"enrich":{},"water":0,"baths":0,"slope":0.0,"area":79.2 if id<0 else float(park.habitats.regions[id].area),"need":0.0,"animals":0,"members":[],"exposure":.7,"security":100,"rocks":0}
		var e: Dictionary=environment[id]
		e.need+=float(park.population.profile(park.population.records[i]).space)
		e.animals+=1
		e.members.append(i)
	for id in environment:
		var e: Dictionary=environment[id]
		if id<0:
			e.trees=2; e.ponds=1; e.shelter=1; e.water=1
		else:
			if terrain_cache.has(id):
				e.merge(terrain_cache[id],true)
			else:
				var cells: Array=park.habitats.regions[id].cells
				var varied:=0
				for c in cells:
					var base: Vector2i=c
					var h: float=park.construction.level(base)
					if park.construction.level(base+Vector2i.RIGHT)!=h or park.construction.level(base+Vector2i.DOWN)!=h or park.construction.level(base+Vector2i.ONE)!=h: varied+=1
				e.slope=float(varied)/maxi(1,cells.size())
				var perimeter:=0
				var exposure:=0.0
				for c in cells:
					for d in park.habitats.DIRECTIONS:
						if park.habitats.region_at(c+d)==id: continue
						var edge:Vector3i=park.habitats.edge(c,c+d)
						if park.construction.fences.has(edge):
							perimeter+=1
							exposure+=park.construction.transparency(edge)
							e.security=mini(e.security,park.construction.security(edge))
				e.exposure=exposure/maxi(1,perimeter)
				terrain_cache[id]={"slope":e.slope,"exposure":e.exposure,"security":e.security}

	for c in park.habitat_art.items:
		var id: int=park.habitats.region_at(c)
		if id<0 or not environment.has(id): continue
		var e: Dictionary=environment[id]
		var kind: String=park.habitat_art.items[c]
		kind=preload("res://ParkBuildCatalog.gd").group(kind)
		match kind:
			"tree": e.trees+=1
			"pond": e.ponds+=1
			"bath":
				if park.habitat_art.pool_usable(c):e.baths+=1
				e.enrich[kind]=int(e.enrich.get(kind,0))+1
			"rock": e.rocks+=1
			"shelter": e.shelter+=1
			"arboreal":
				if park.habitat_art.items[c]=="eucalyptus":e.trees+=1;e.shelter+=1
				elif park.habitat_art.items[c]=="high_platform":e.shelter+=1
				e.enrich[kind]=int(e.enrich.get(kind,0))+1
			"ball","log","feeder": e.enrich[kind]=int(e.enrich.get(kind,0))+1
	for c in park.welfare.facilities:
		var id: int=park.habitats.region_at(c)
		if environment.has(id) and id>=0 and park.staff.serviceable(c) and park.welfare.facilities[c]=="water" and park.staff.water_available(c): environment[id].water+=1
	for i in park.animals.size():
		if not park.crisis.escaped(i):
			fitness[park.population.records[i].id]=calculate(i)

func calculate(i: int) -> Dictionary:
	var p:=profile(i)
	var e: Dictionary=environment[home(i)]
	var count:=group_members(i).size()
	var space:=clampf(e.area/maxf(e.need,1.0)*100,0,100)
	var factor:=maxf(1.0,float(count)/float(p.ideal))
	var trees:=clampf(float(e.trees)/maxf(1.0,p.trees*factor)*100,0,100)
	var water:=100.0 if e.water>0 else 0.0
	var pool_count:float=e.baths if park.population.records[i].species in ["hippo","tapir"] else e.ponds+e.baths
	var ponds:=100.0 if p.ponds==0 else clampf(pool_count/maxf(1.0,p.ponds*factor)*100,0,100)
	var shade:=clampf(float(e.shelter)/maxf(1.0,p.shelter*factor)*100,0,100)
	var enrich:=0.0
	for k in p.enrich:
		if e.enrich.get(k,0)>0 and (k!="bath" or e.baths>0): enrich+=100.0/float(p.enrich.size())
	var slope: float=100.0-e.slope*75 if p.slope=="flat" else minf(100.0,75+e.slope*100+minf(15.0,e.rocks*4.0))
	var biome: float=park.habitat_art.biome_fit(i)
	var social:=social_score(i,count,space)
	var crowd:=0
	for g in park.visitors:
		if g.node.position.distance_squared_to(park.animals[i].position)<36: crowd+=1
	var privacy:=clampf(100.0-crowd*p.sensitivity*7.0*(.45+e.exposure/.7*.55)*(1.0-shade*.007),0,100)
	var mix:=100.0
	var advice: Array[String]=[]
	for j in e.members:
		if i==j or not park.same_habitat(i,j) or park.population.records[i].species==park.population.records[j].species: continue
		var r:=SPECIES.mixing(park.population.records[i].species,park.population.records[j].species)
		mix=minf(mix,100.0 if r.level==0 else 45.0 if r.level==2 else minf(95.0,space*.65+shade*.15+social*.15))
		if r.level>0 and not advice.has(r.reason): advice.append(r.reason)
	var parts: Dictionary={"空間":space,"地表":biome,"植被":trees,"水槽":water,"水景":ponds,"遮蔽":shade,"豐容":enrich,"地形":slope,"社交":social,"遊客干擾":privacy,"混養":mix}
	var weights: Array=[.18,.12,.09,.10,.07,.08,.08,.05,.10,.07,.06]
	var result:=0.0
	var n:=0
	for k in parts:
		result+=float(parts[k])*weights[n]
		n+=1
	if p.guild=="arboreal":
		var requirement:float=4.0 if park.population.records[i].species in ["orangutan","tree_kangaroo"] else 2.0
		var tree_score:float=clampf(float(e.enrich.get("arboreal",0))*100.0/requirement,0,100)
		parts["樹棲"]=tree_score
		result=result*.8+tree_score*.2
		if tree_score<50:advice.append("缺少可攀爬樹棲設施")
	var climate_outdoor:bool=park.climate!=null and park.climate.active() and not SPECIES.MARINE.has(park.population.records[i].species) and not park.rainforest.cell_rooms.has(park.construction.cell(park.animals[i].position)) and not SPECIES.EXHIBIT.has(park.population.records[i].species)
	if climate_outdoor or (park.climate==null or not park.climate.active()) and park.population.records[i].species in SPECIES.PHASE242+SPECIES.PHASE243+SPECIES.PHASE244:
		var thermal:float=park.climate.animal(i).score if climate_outdoor else temperature_fit(i)
		parts["溫度"]=thermal
		result=result*.82+thermal*.18 if climate_outdoor else result*.90+thermal*.10
		if thermal<65:advice.append("調整地表或提供冷暖休息區")
	if park.population.records[i].species in SPECIES.PHASE243+["great_white_pelican","white_stork"] or (park.population.records[i].species in ["hippo","tapir","capybara"] and park.wetland.has_water(home(i))):
		var aquatic:float=park.wetland.habitat_score(i)
		parts["實際水域"]=aquatic
		result=result*.78+aquatic*.22
		if aquatic<70:advice.append("增加適合深度且可達的水域，維持水質")
	if park.population.records[i].species in SPECIES.PHASE244:
		var aviary_fit:float=park.aviary.habitat_score(i)
		parts["鳥園"]=aviary_fit
		result=result*.70+aviary_fit*.30
		if aviary_fit<65:advice.append("檢查鳥園有效體積、起降空間與棲木巢穴")
	if SPECIES.MARINE.has(park.population.records[i].species):
		var tank_fit:float=park.aquarium.habitat_score(i)
		parts["海洋水族館"]=tank_fit
		result=tank_fit*.70+social*.20+mix*.10
		if tank_fit<70:advice.append("檢查海水溫度、溶氧、水質及游泳體積")
	var enclosure_fit:float=park.rainforest.score(i)
	if park.rainforest.cell_rooms.has(park.construction.cell(park.animals[i].position)) or SPECIES.EXHIBIT.has(park.population.records[i].species):
		parts["室內溫濕度"]=enclosure_fit
		result=enclosure_fit*.65+result*.35 if SPECIES.EXHIBIT.has(park.population.records[i].species) else result*.75+enclosure_fit*.25
		if enclosure_fit<70:advice.append("檢查展示箱溫濕度、通風和照明")
	return {"score":clampf(result,0,100),"parts":parts,"count":count,"mix":mix,"advice":advice}

func report(i: int) -> Dictionary:
	if park.crisis.escaped(i): return {"score":0.0,"parts":{},"count":0,"mix":0.0,"advice":[]}
	var uid: int=park.population.records[i].id
	if not fitness.has(uid): refresh()
	return fitness.get(uid,{"score":100.0,"parts":{},"count":1,"mix":100.0,"advice":[]})

func advice(i: int) -> String:
	var r:=report(i)
	var weak: Array[String]=[]
	var tips: Dictionary={"空間":"擴建棲地","地表":"換合適地表","植被":"加樹","水槽":"補水槽","水景":"加水景","遮蔽":"加遮蔽","豐容":"加豐容","地形":"調整地形","社交":"調整群體","遊客干擾":"增加遮蔽","混養":"分開混養"}
	for k in r.parts:
		if r.parts[k]<65: weak.append(tips.get(k,{"溫度":"檢查氣候與冷暖遮蔽","水域":"檢查水質與水溫","室內溫濕度":"檢查室內溫濕度及設備"}.get(k,"檢查"+k)))
	return "適合度 %d%%｜%s"%[roundi(r.score),"、".join(weak) if not weak.is_empty() else "環境合適"]

func essential(i: int) -> bool:
	var a: Dictionary=park.welfare.individuals[i]
	return park.hunger[i]<58 or a.water<55 or a.energy<50 or park.crisis.ill(i) or park.eating[i]>0 or a.health<=25

func snapshot() -> Dictionary:
	var remaining: Dictionary={}
	for uid in cooldown:
		if cooldown[uid]>elapsed: remaining[uid]=minf(32,cooldown[uid]-elapsed)
	return {"cooldown":remaining,"encounters":encounters,"rng":rng.state}

func restore(data: Variant):
	if not data is Dictionary: return
	if data.get("cooldown") is Dictionary:
		for uid in data.cooldown:
			if uid is int and park.population.index_of(uid)>=0 and (data.cooldown[uid] is int or data.cooldown[uid] is float):
				cooldown[uid]=clampf(float(data.cooldown[uid]),0,32)
	if data.get("encounters") is int: encounters=maxi(0,data.encounters)
	if data.get("rng") is int: rng.state=data.rng
	invalidate()

func leader(i: int) -> int:
	var record: Dictionary=park.population.records[i]
	# Young choose a living parent even for normally solitary species.
	var parent: int=park.population.parent_index(i)
	if parent>=0: return parent
	if not profile(i).group: return -1
	var best:=-1
	var lowest:=2147483647
	for j in group_members(i):
		if park.population.stage(park.population.records[j])=="幼年" or essential(j): continue
		var uid: int=park.population.records[j].id
		if uid<lowest: best=j; lowest=uid
	return best

func target(i: int,pos: Vector3) -> Variant:
	if not park.relocated[i]: return pos
	var c: Vector2i=park.construction.cell(pos)
	if park.habitats.region_at(c)==home(i): return c
	return park.construction.cell(park.animals[i].position)

func group_goal(i: int) -> bool:
	if essential(i) or park.brains[i].social_cooldown>0: return false
	if not groups.has(group_key(i)): refresh()
	var j:=leader(i)
	if j<0:
		if not profile(i).group:
			for other in group_members(i):
				if other==i or park.population.stage(park.population.records[other])=="幼年": continue
				var direction: Vector3=park.animals[i].position-park.animals[other].position
				if direction.length()>2.2: continue
				if direction.length_squared()<.01: direction=Vector3.RIGHT
				park.plan_goal(i,"avoid",target(i,park.animals[i].position+direction.normalized()*3))
				park.brains[i].remaining=3.0
				return park.brains[i].intent=="avoid"
		return false
	if j==i:
		if group_members(i).size()<2: return false
		var period:=posmod(int(elapsed/9.0)+int(park.population.records[i].id),4)
		if period in [1,2]:
			var brain=park.brains[i]
			brain.reset()
			brain.intent="idle"; brain.state="active"; brain.remaining=4.0
			brain.activity="group_rest" if period==1 else "group_forage"
			return true
		return false
	var b=park.brains[i]
	var distance: float=park.animals[i].position.distance_to(park.animals[j].position)
	var parent: bool=park.population.dependency(i)>0 and park.population.records[i].parents.has(park.population.records[j].id)
	var phase:=posmod(int(elapsed/9.0)+int(park.population.records[j].id),4)
	if parent or phase!=3:
		var kind: String="parent" if parent else "gather" if distance>2.6 else "group_rest" if phase==1 else "group_forage" if phase==2 else "follow"
		var offset: Vector3=Vector3(cos(i*2.4),0,sin(i*2.4))*1.2
		park.plan_goal(i,"herd",target(i,park.animals[j].position+offset),j)
		if b.intent!="herd": return false
		b.activity=kind
		b.remaining=5.0 if parent else 4.0
		return true
	# One phase deliberately allows individuals to disperse and browse independently.
	return false

func risk(i: int,j: int) -> float:
	if not park.same_habitat(i,j): return 0
	var a:=profile(i)
	var b:=profile(j)
	var r:=report(i)
	var s:=report(j)
	var mix:=SPECIES.mixing(park.population.records[i].species,park.population.records[j].species)
	var shortage:=1.0-minf(r.parts.get("空間",100),s.parts.get("空間",100))/100.0
	var crowd:=maxf(0.0,float(r.count-a.max_group))/maxf(1.0,a.max_group)
	crowd=maxf(crowd,maxf(0.0,float(s.count-b.max_group))/maxf(1.0,b.max_group))
	var territorial:=maxf(a.territory if not a.group else a.territory*.25,b.territory if not b.group else b.territory*.25)
	return clampf(shortage*.50+minf(1,crowd)*.4+territorial*.38+maxf(a.aggression,b.aggression)*.18+(0.30 if mix.level==2 else .12 if mix.level==1 and park.population.records[i].species!=park.population.records[j].species else 0),0,1)

func conflict(i: int,j: int,force:=false) -> bool:
	if i==j or not park.same_habitat(i,j) or essential(i) or essential(j): return false
	if park.population.stage(park.population.records[i])=="幼年" or park.population.stage(park.population.records[j])=="幼年": return false
	var u: int=park.population.records[i].id
	var v: int=park.population.records[j].id
	if cooldown.get(u,0)>elapsed or cooldown.get(v,0)>elapsed: return false
	if park.animals[i].position.distance_to(park.animals[j].position)>2.8: return false
	var chance:=risk(i,j)
	if chance<.38 or (not force and rng.randf()>chance*.40): return false
	cooldown[u]=elapsed+32.0; cooldown[v]=elapsed+32.0
	encounters+=1
	for k in [i,j]:
		var a: Dictionary=park.welfare.individuals[k]
		a.stress=minf(100.0,a.stress+8.0+chance*10)
		a.health=maxf(10.0,a.health-(4+chance*8))
	var bi=park.brains[i]
	bi.reset()
	bi.intent="idle"; bi.activity="threat"; bi.companion=j; bi.remaining=3.0; bi.state="active"
	var direction: Vector3=park.animals[j].position-park.animals[i].position
	if direction.length_squared()<.01: direction=Vector3.RIGHT
	park.plan_goal(j,"avoid",target(j,park.animals[j].position+direction.normalized()*3.0))
	park.brains[j].remaining=4.0
	if chance>=.72:
		park.crisis.injure(j,chance*35.0)
	return true

func step(dt: float):
	elapsed+=dt
	timer-=dt
	if timer>0: return
	timer=INTERVAL
	refresh()
	for u in cooldown.keys():
		if cooldown[u]<=elapsed: cooldown.erase(u)
	# At most one encounter per sample; groups are bounded by the 24 animal cap.
	for e in environment.values():
		var members: Array=e.members
		for a in members.size():
			for b in range(a+1,members.size()):
				if conflict(members[a],members[b]): return

func temperature_fit(i:int)->float:
	if not park.relocated[i]:return 100.0
	var c:Vector2i=park.construction.cell(park.animals[i].position)
	var id:int=park.habitats.region_at(c)
	var temp:float={"grass":21.0,"jungle":26.0,"desert":31.0,"alpine":8.0,"snow":2.0,"leaf":19.0,"mud":22.0}.get(park.habitat_art.terrain.get(c,"grass"),21.0)
	var target:float=SPECIES.preferred_temperature(park.population.records[i].species)
	# Local influence only, no immediate injury or legacy penalties. Facilities incur upkeep.
	var best:=absf(temp-target)
	for cell in park.habitat_art.items:
		if park.habitats.region_at(cell)!=id or cell.distance_squared_to(c)>4:continue
		var kind:String=park.habitat_art.items[cell]
		if kind in ["warm_zone","cool_zone"]:
			best=minf(best,absf(temp+ (10.0 if kind=="warm_zone" else -10.0)-target))
	return clampf(100.0-best*4.0,45.0,100.0)
