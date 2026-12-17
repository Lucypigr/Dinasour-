extends Node3D
## Editable habitat scenery and species-compatible behavioral enrichment.
const BIOMES={"grass":"草地","jungle":"雨林","desert":"乾旱","alpine":"高地","mud":"泥土","snow":"雪地","leaf":"落葉"}
const ART=preload("res://ParkFormalArt.gd")
const CATALOG=preload("res://ParkBuildCatalog.gd")
const MODELS=preload("res://ParkSceneryModels.gd")
const ITEMS=CATALOG.PROPS
const ITEM_LIMIT=160
const CATEGORIES=CATALOG.PAGES+[[],[],[],[],CATALOG.CLIMATE]
const LABELS=["地表","豐容","裝飾","地形","植被","岩石","水景","公共裝飾","動物造景","濕地水域","鳥園","水族館","雨林與展示箱","氣候設備"]
var themes:Dictionary={}
var rotations:Dictionary={}
var paid:Dictionary={}
var theme:="forest"
var rotation_step:=0
var page:=0
var pending:=""
var moving:Variant=null
var ghost:Node3D
var park: Node
var active:=false
var category:=0
var wide_brush:=false
var target: Variant=null
var status:=""
var items: Dictionary={}
var terrain: Dictionary={}
var nodes: Dictionary={}
var groups: Dictionary={}
var uses:=0
var biome_mix: Dictionary={}
# Gameplay preferences, not scientific animal husbandry or dinosaur paleoecology.
const SPECIES=preload("res://ParkSpecies.gd")
func update_biome_mix():
	biome_mix.clear()
	for id in park.habitats.regions.size():
		if not park.habitats.usable(id): continue
		var counts: Dictionary={}
		for c in park.habitats.regions[id].cells:
			var k: String=park.construction.painted.get(c,terrain.get(c,"grass"))
			counts[k]=int(counts.get(k,0))+1
		biome_mix[id]=counts

func biome_fit(i: int) -> float:
	if not park.relocated[i]: return 100.0
	var id: int=park.habitats.region_at(park.construction.cell(park.animals[i].position))
	if not biome_mix.has(id): return 100.0
	var counts: Dictionary=biome_mix[id]
	var likes: Array=SPECIES.ecology(park.population.records[i].species).biomes
	var fit:=0.0
	var total:=0
	for key in counts:
		total+=int(counts[key])
		fit+=float(counts[key])*(1.0 if likes.has(key) else .40)
	return 100.0*fit/maxi(1,total)

var prop_root:=Node3D.new()

func _ready():
	add_child(prop_root)
	for key in BIOMES:
		if key=="grass": continue
		var group: MultiMeshInstance3D=park.construction_view.batch(Color.WHITE)
		park.construction_view.remove_child(group)
		add_child(group)
		group.multimesh.mesh.material=ART.terrain_material(key)
		groups[key]=group
	seed_starter()

func seed_starter():
	# Fixed original scenery in the protected starter corners, no extra simulated resources.
	var n:=Node3D.new()
	add_child(n)
	n.position=Vector3(-4.5,0,-2.3)
	make_shelter(n,1.15)
	for p in [Vector3(4.9,0,-2.3),Vector3(-5.0,0,1.9)]:
		var a:=Node3D.new()
		add_child(a)
		a.position=p
		make_tree(a,.8)
	for p in [Vector3(1.0,0,-2.65),Vector3(4.9,0,2.2),Vector3(-5.0,0,-1.1)]:
		park.shape(self,p+Vector3.UP*.16,Vector3(.68,.32,.49),"918977",true)

func piece(parent: Node3D,p: Vector3,s: Vector3,c: String,r:=false) -> MeshInstance3D:
	return park.shape(parent,p,s,c,r)

func make_tree(n: Node3D,k:=1.0):
	ART.add(n,"world/tree_default",Vector3.ZERO,Vector3(1.7,2.3,1.7)*k)

func make_shelter(n: Node3D,k:=1.0):
	ART.add(n,"survival/structure-roof",Vector3.ZERO,Vector3(1.75,1.35,1.65)*k)

func region() -> int:
	return park.habitats.region_at(target) if target is Vector2i else -1

func valid_cell(c: Variant) -> bool:
	if not c is Vector2i: return false
	var id: int=park.habitats.region_at(c)
	return park.habitats.usable(id) and not park.habitats.regions[id].entries.has(c)

func decor_cell(c: Variant) -> bool:
	return c is Vector2i and not park.staff.logistics.sites.has(c) and park.construction.within_cell(c) and not park.construction.protected_path(c) and not park.staff.road(c) and not park.construction.reserved(c) and not park.guests.facilities.has(c) and not park.guests.platforms.has(c) and (valid_cell(c) or park.habitats.region_at(c)<0)

func free_cell(c: Variant,decor:=false) -> bool:
	if park.aviary!=null and park.aviary.props.has(c):return false
	if park.aquarium!=null and park.aquarium.occupied(c):return false
	if park.wetland!=null and (park.wetland.props.has(c) or park.construction.wet_cells.has(c)):return false
	if not (decor_cell(c) if decor else valid_cell(c)) or not park.construction.flat_cell(c) or park.construction.reserved(c) or items.has(c) or park.welfare.facilities.has(c) or park.habitat_food.get(c,0)>0 or park.habitat_meat.get(c,0)>0 or park.habitat_eucalyptus.get(c,0)>0: return false
	for supply in park.specialist_food.values():
		if supply.get(c,0)>0:return false
	for egg in park.population.eggs:
		if egg.relocated and park.construction.cell(egg.position)==c: return false
	return true

func finish(msg: String) -> bool:
	if park.aviary!=null:park.aviary.invalidate()
	status=msg
	if park.climate!=null:park.climate.rebuild_influence()
	if park.ecology!=null: park.ecology.invalidate()
	park.persist()
	update()
	return true

func fail(msg: String) -> bool:
	status=msg
	update()
	return false

func place(kind: String,c: Variant) -> bool:
	if park.crisis.closed(): return fail("閉園期間不能施工")
	if items.size()>=park.capacity.scaled_limit(ITEM_LIMIT): return fail("已達園區景物上限")
	if not ITEMS.has(kind) or not free_cell(c,CATALOG.public_prop(kind)): return fail("請選擇平坦且無設施的空格")
	if kind in CATALOG.CLIMATE:
		if park.climate.readonly():return fail("劇情採原有氣候平衡")
		if park.rainforest.occupied(c):return fail("室內場館使用原有溫控")
		if kind=="climate_lamp" and not valid_cell(c) and park.guests.access(c).is_empty():return fail("照明須連接公共道路")
		if not park.economy.allows("build",ITEMS[kind][1]):return fail("建設預算不足")
	var cost: int=ITEMS[kind][1]
	if park.cash<cost: return fail("資金不足")
	if CATALOG.public_prop(kind) and not park.economy.allows("build",cost):return fail("建設預算不足")
	items[c]=kind
	themes[c]=theme
	rotations[c]=rotation_step
	paid[c]=cost
	park.cash-=cost
	park.ledger[2]+=cost
	if kind in CATALOG.CLIMATE:park.economy.extras.climate_build+=cost;park.climate.conditions[c]=100.0;park.staff.route_cache.clear()
	draw_item(c)
	if is_instance_valid(park.builder):park.builder.note_prop(c,kind,cost)
	return finish("已設置 "+ITEMS[kind][0])

func remove(c: Variant) -> bool:
	if park.crisis.closed() or not items.has(c): return fail("此處沒有可移除景物")
	var refund:=floori(float(paid.get(c,0))/4.0)
	park.cash+=refund
	park.ledger[2]-=refund
	park.economy.extras.refunds+=refund
	park.arboreal.invalidate_cell(c)
	park.habitat_eucalyptus.erase(c)
	for supply in park.specialist_food.values():supply.erase(c)
	items.erase(c)
	if park.climate!=null:park.climate.conditions.erase(c);park.staff.route_cache.clear()
	park.guests.directions.erase(c)
	park.guests.refresh_guide_labels()
	themes.erase(c)
	rotations.erase(c)
	paid.erase(c)
	drop_node(c)
	return finish("已移除")

func paint(kind: String,c: Variant) -> bool:
	if park.crisis.closed(): return fail("閉園期間不能施工")
	if not BIOMES.has(kind) or not c is Vector2i or not park.habitats.usable(park.habitats.region_at(c)): return fail("請選擇封閉棲地")
	var id: int=park.habitats.region_at(c)
	var changed:=false
	for cell in park.habitats.regions[id].cells:
		if park.construction.painted.get(cell,terrain.get(cell,"grass"))!=kind: changed=true
	if not changed: return fail("已是此地表")
	var cost:=0 if kind=="grass" else 28
	if park.cash<cost: return fail("資金不足")
	for cell in park.habitats.regions[id].cells:
		park.construction.painted.erase(cell)
		if kind=="grass": terrain.erase(cell)
		else: terrain[cell]=kind
	park.cash-=cost
	park.ledger[2]+=cost
	draw_terrain()
	park.terrain_editor.rebuild()
	if is_instance_valid(park.advanced_build):park.advanced_build.rebuild()
	return finish("棲地已變更為 "+BIOMES[kind])

func drop_node(c: Variant):
	var n: Node3D=nodes.get(c)
	if is_instance_valid(n):
		n.hide()
		n.queue_free()
	nodes.erase(c)

func draw_item(c: Vector2i):
	drop_node(c)
	var n:=Node3D.new()
	prop_root.add_child(n)
	n.position=park.construction.cell_world(c)
	n.rotation.y=float(rotations.get(c,0))*PI/2
	nodes[c]=n
	model(n,items[c],themes.get(c,"forest"))

func model(n:Node3D,kind:String,style:String):
	if ART.prop(n,kind):return
	match kind:
		"ball":
			piece(n,Vector3(0,.31,0),Vector3.ONE*.62,"c47846",true)
			piece(n,Vector3(0,.31,0),Vector3(.65,.09,.65),"efc984",true)
		"log":
			var log_piece:=piece(n,Vector3(0,.25,0),Vector3(1.35,.43,.43),"805d3d",true)
			log_piece.rotation.y=.3
			for x in [-.57,.57]:
				piece(n,Vector3(x,.25,0),Vector3(.12,.4,.4),"c3a77b",true)
		"feeder":
			piece(n,Vector3(0,.57,0),Vector3(.13,1.14,.13),"826344")
			piece(n,Vector3(0,1.13,0),Vector3(.9,.1,.14),"826344")
			for j in 5:
				piece(n,Vector3(-.35+j*.17,.89,0),Vector3(.30,.48,.31),"658b46",true)
		"tree": make_tree(n)
		"rock":
			piece(n,Vector3(-.22,.23,0),Vector3(.8,.46,.74),"969184",true)
			piece(n,Vector3(.30,.15,.15),Vector3(.56,.31,.47),"b4ab91",true)
		"rope_high","tree_bridge","climb_tower","hanging_feeder","primate_nest":
			var h:float=preload("res://ParkArboreal.gd").HEIGHTS[kind]
			for x in [-.58,.58]:
				piece(n,Vector3(x,h*.5,0),Vector3(.15,h,.15),"927455")
			if kind=="rope_high":
				for q in 6:piece(n,Vector3(-.6+q*.24,h-.13*sin(q*PI/5),0),Vector3(.25,.08,.08),"d3b77e")
			elif kind=="tree_bridge":
				ART.add(n,"nature/bridge_woodNarrow",Vector3(0,h-.06,0),Vector3(1.45,.32,.72))
			elif kind=="climb_tower":
				for q in 4:piece(n,Vector3(0,.4+q*.44,0),Vector3(1.10,.1,.8),"a9865d")
			elif kind=="hanging_feeder":
				piece(n,Vector3(0,h+.35,0),Vector3(1.4,.1,.10),"8c7452")
				piece(n,Vector3(0,h+.13,0),Vector3(.06,.42,.06),"bba27e")
				piece(n,Vector3(0,h,0),Vector3(.72,.24,.6),"809451")
			else:
				piece(n,Vector3(0,h,0),Vector3(1.3,.13,1.0),"9b8258")
				for q in 8:piece(n,Vector3(cos(q*PI/4)*.48,h+.14,sin(q*PI/4)*.39),Vector3(.38,.23,.28),"c2b594",true)
		"puzzle_feeder":
			piece(n,Vector3(0,.24,0),Vector3(.86,.48,.68),"89664b")
			for q in 4:piece(n,Vector3(-.29+q*.19,.5,0),Vector3(.12,.08,.38),["d6ac58","799459","d88458","7796a9"][q])
		"climate_heater","climate_cooler":
			var color:="bf8058" if kind=="climate_heater" else "679cae"
			piece(n,Vector3(0,.44,0),Vector3(.90,.88,.63),"605e55")
			piece(n,Vector3(0,.50,.34),Vector3(.76,.55,.09),color)
			for j in 4:piece(n,Vector3(-.28+j*.19,.50,.40),Vector3(.07,.50,.04),"d8d8c8")
			piece(n,Vector3(0,.91,0),Vector3(1.04,.10,.75),"948f80")
		"rain_shelter","climate_rest":
			for x in [-.65,.65]:
				for z in [-.55,.55]:piece(n,Vector3(x,.65,z),Vector3(.13,1.3,.13),"8a7559")
			piece(n,Vector3(0,1.33,0),Vector3(1.65,.16,1.46),"658d80" if kind=="rain_shelter" else "b18a68")
			if kind=="climate_rest":
				piece(n,Vector3(0,.64,-.56),Vector3(1.45,1.22,.10),"997a5b")
				piece(n,Vector3(0,.13,0),Vector3(1.32,.22,1.1),"d5b684")
		"climate_lamp":
			piece(n,Vector3(0,.92,0),Vector3(.14,1.84,.14),"566a61")
			piece(n,Vector3(0,1.87,0),Vector3(.55,.27,.55),"e8ce86").material_override=park.climate.lamp_material()
			piece(n,Vector3(0,2.05,0),Vector3(.72,.10,.72),"566a61")
		"cool_zone","warm_zone":
			var color: String="75afb9" if kind=="cool_zone" else "bc7f5c"
			piece(n,Vector3(0,.07,0),Vector3(1.4,.14,1.23),color)
			for x in [-.61,.61]:piece(n,Vector3(x,.57,-.43),Vector3(.12,1.14,.12),"81705c")
			piece(n,Vector3(0,1.14,0),Vector3(1.48,.15,1.3),color)
			for q in 4:piece(n,Vector3(-.45+q*.3,1.24,0),Vector3(.14,.08,1.1),"e7d6b4")
		"eucalyptus","climb_trunk","arboreal_frame","high_platform","leaf_rack":
			var height:float=preload("res://ParkArboreal.gd").HEIGHTS[kind]
			var wood:="9d8162"
			piece(n,Vector3(0,height*.5,0),Vector3(.24,height,.26),wood)
			if kind=="eucalyptus":
				piece(n,Vector3(0,height*.75,0),Vector3(.22,height*1.1,.24),"b5a18b")
				for j in 5:
					var branch:=piece(n,Vector3(cos(j*2.4)*.36,height*.85+j*.13,sin(j*2.4)*.36),Vector3(.85,.38,.75),"799966",true)
					branch.rotation.y=j*2.4
			elif kind=="climb_trunk":
				for j in 4:
					piece(n,Vector3(.18,.35+j*.29,0),Vector3(.45,.10,.25),wood)
			else:
				for z in [-.55,.55]:
					piece(n,Vector3(-.45,height*.5,z),Vector3(.16,height,.16),wood)
				for j in 4:
					piece(n,Vector3(.03,.28+j*height*.18,0),Vector3(.34,.09,.74),wood)
				piece(n,Vector3(.15,height,0),Vector3(1.12,.12,1.02),wood)
				if kind=="leaf_rack":
					for j in 5:
						piece(n,Vector3(.31,height+.13,-.35+j*.17),Vector3(.26,.22,.30),"86aa6e",true)
				elif kind=="arboreal_frame":
					piece(n,Vector3(0,height*.66,.48),Vector3(1.1,.12,.14),wood)
				else:
					piece(n,Vector3(-.23,height+.52,0),Vector3(1.17,.12,1.1),"647954")
		"wallow":
			piece(n,Vector3(0,-.025,0),Vector3(1.98,.05,1.98),"6d8178")
			var water:=piece(n,Vector3(0,.015,0),Vector3(1.98,.025,1.98),"438e98")
			var mat:=ShaderMaterial.new()
			mat.shader=preload("res://art/pond.gdshader")
			water.material_override=mat
		"pond":
			piece(n,Vector3(0,.035,0),Vector3(1.65,.07,1.53),"8f8067",true)
			var water:=piece(n,Vector3(0,.075,0),Vector3(1.38,.07,1.25),"4e9b96",true)
			var mat:=ShaderMaterial.new()
			mat.shader=preload("res://art/pond.gdshader")
			water.material_override=mat
			for j in 4:
				piece(n,Vector3(cos(j*PI/2)*.73,.14,sin(j*PI/2)*.67),Vector3(.24,.23,.21),"81975b",true)
		"shelter": make_shelter(n)
		_: MODELS.draw(park,n,kind,style)

func draw_terrain():
	update_biome_mix()
	for kind in groups:
		var placements: Array=[]
		for c in terrain:
			if terrain[c]==kind and park.construction.flat_cell(c) and not park.construction.painted.has(c):
				placements.append(park.construction_view.transform_at(park.construction.cell_world(c)+Vector3.UP*.019,Vector3(1.99,.01,1.99)))
		park.construction_view.update_group(groups[kind],placements)

func reconcile():
	var changed:=false
	for c in items.keys():
		if not (decor_cell(c) if CATALOG.public_prop(items[c]) else valid_cell(c)) or park.welfare.facilities.has(c):
			items.erase(c)
			themes.erase(c)
			rotations.erase(c)
			paid.erase(c)
			drop_node(c)
	for c in terrain.keys():
		if not park.habitats.usable(park.habitats.region_at(c)):
			terrain.erase(c)
			changed=true
	update_biome_mix()
	if changed:
		draw_terrain()
		park.terrain_editor.rebuild()

func compatible(kind: String,i: int) -> bool:
	if i<0 or i>=park.animals.size(): return false
	if preload("res://ParkArboreal.gd").HEIGHTS.has(kind):return false
	if kind=="wallow":return park.population.records[i].species in ["hippo","tapir"]
	if kind in ["cool_zone","warm_zone"]:return park.population.records[i].species in SPECIES.PHASE242+SPECIES.PHASE243+SPECIES.PHASE244
	return SPECIES.ecology(park.population.records[i].species).enrich.has(CATALOG.group(kind))

func source(i: int,bath_only:=false) -> Variant:
	if not park.relocated[i] or park.crisis.escaped(i) or park.crisis.ill(i): return null
	var id: int=park.habitats.region_at(park.construction.cell(park.animals[i].position))
	var closest: Variant=null
	var dist:=INF
	for c in items:
		if park.habitats.region_at(c)!=id or not compatible(items[c],i) or (bath_only and items[c]!="wallow"): continue
		if items[c]=="wallow" and not pool_usable(c):continue
		var d: float=park.animals[i].position.distance_squared_to(park.construction.cell_world(c))
		if d<dist:
			closest=c
			dist=d
	return closest

func pool_usable(c:Vector2i)->bool:
	for d in [Vector2i.RIGHT,Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN]:
		if items.get(c+d)=="wallow" and park.habitats.region_at(c)==park.habitats.region_at(c+d):return true
	return false

func valid_goal(i: int,c: Variant) -> bool:
	if items.get(c)=="wallow" and not pool_usable(c):return false
	return items.has(c) and compatible(items[c],i) and not park.crisis.ill(i) and park.relocated[i] and park.habitats.region_at(c)==park.habitats.region_at(park.construction.cell(park.animals[i].position))

func interaction(i: int,c: Vector2i,dt: float):
	# Active play is an animation/relaxation behavior, not a free food supply.
	var a: Dictionary=park.welfare.individuals[i]
	a.stress=maxf(0,a.stress-dt*(3.0 if items.get(c)=="wallow" else 2.6 if items.get(c)=="puzzle_feeder" else 1.7))
	if items.get(c) in ["warm_zone","cool_zone"]:a.energy=minf(100.0,a.energy+dt*.6)
	if items.get(c)=="wallow":a.energy=minf(100.0,a.energy+dt*.7)
	var n: Node3D=nodes.get(c)
	if is_instance_valid(n) and items.get(c)=="ball":
		n.rotation.z+=dt*1.8

func snapshot() -> Dictionary:
	return {"items":items.duplicate(),"terrain":terrain.duplicate(),"uses":uses,"themes":themes.duplicate(),"rotations":rotations.duplicate(),"paid":paid.duplicate()}

func restore(data: Variant):
	if not data is Dictionary: return
	uses=maxi(0,int(data.get("uses",0)))
	var saved_themes:Dictionary=data.get("themes",{}) if data.get("themes",{}) is Dictionary else {}
	var saved_rotations:Dictionary=data.get("rotations",{}) if data.get("rotations",{}) is Dictionary else {}
	var saved_paid:Dictionary=data.get("paid",{}) if data.get("paid",{}) is Dictionary else {}
	if data.get("items") is Dictionary:
		for c in data.items:
			if items.size()<park.capacity.scaled_limit(ITEM_LIMIT) and ITEMS.has(data.items[c]) and not park.welfare.facilities.has(c) and (decor_cell(c) if CATALOG.public_prop(data.items[c]) else valid_cell(c)) and park.construction.flat_cell(c):
				items[c]=data.items[c]
				themes[c]=CATALOG.theme(saved_themes.get(c,"forest"))
				rotations[c]=posmod(int(saved_rotations.get(c,0)) if saved_rotations.get(c,0) is int else 0,4)
				paid[c]=clampi(int(saved_paid.get(c,0)) if saved_paid.get(c,0) is int else 0,0,ITEMS[items[c]][1])
				draw_item(c)
	if data.get("terrain") is Dictionary:
		for c in data.terrain:
			if c is Vector2i and park.habitats.usable(park.habitats.region_at(c)) and BIOMES.has(data.terrain[c]) and data.terrain[c]!="grass":
				terrain[c]=data.terrain[c]
	draw_terrain()

func open():
	active=true
	target=null
	park.selected=-1
	park.set_view(false)
	status="點選地格，切換分類可調整地形"
	update()

func close():
	if park.wetland.viewing!=null:park.wetland.observe(park.wetland.viewing)
	if park.aquarium!=null and park.aquarium.visiting!=null:park.aquarium.observe(park.aquarium.visiting)
	active=false
	cancel_prop()
	park.terrain_editor.select(null)
	park.construction_view.highlight_habitat([])
	park.draw_buttons()
	park.refresh()

func switch_category():
	category=(category+1)%CATEGORIES.size()
	page=0
	cancel_prop()
	refresh_target()
	update()

func brush_size():
	wide_brush=not wide_brush
	refresh_target()
	update()

func tap(p: Vector3):
	target=park.construction.cell(p)
	refresh_target()
	preview_prop()
	update()
	if active and target is Vector2i and park.construction.within_cell(target):
		var key:String={9:"wetland",10:"aviary",11:"aquarium",12:"rainforest",13:"climate"}.get(category,"")
		if not key.is_empty():park.guide.learning_event(key,"查看地格 "+str(target))

func refresh_target():
	if category==12:
		park.terrain_editor.select(null)
		park.construction_view.highlight_habitat([target] if target is Vector2i else [])
		status="選擇場館棲地或可達步道"
	elif category in [3,9]:
		park.construction_view.highlight_habitat([])
		park.terrain_editor.select(target,wide_brush)
		status=("選擇挖水、加深、排水或建造" if category==9 else "選擇地格後升降或平整") if target is Vector2i else "請點選地面"
	else:
		park.terrain_editor.select(null)
		var valid: bool=decor_cell(target) if category==2 or category>=4 else park.habitats.usable(region())
		park.construction_view.highlight_habitat([target] if valid else [])
		status="已選擇地格" if valid else "點選園區空地" if category==2 or category>=4 else "請選擇封閉新棲地"

func details() -> String:
	if category==13:return park.climate.details(target)+"\n"+status
	if category==12:return park.rainforest.details(target)+"\n"+status
	if category==11:return park.aquarium.details(target)+"\n"+status
	if category==10:return park.aviary.details(target)+"\n"+status
	if category==9:
		return "濕地｜實際池水 %.2f m｜水格 %d｜水質 %d%%｜水域活動 %d\n%s"%[park.wetland.depth(target) if target is Vector2i else 0.0,park.construction.wet_cells.size(),roundi(park.wetland.pool_quality(region())),park.wetland.visits,status]
	if category==3:
		var height: float=park.construction.height_at(park.construction.cell_world(target)) if target is Vector2i else 0.0
		return "地形工具｜高度 %.1f m｜每次 0.5 m｜平整回到原地面\n%s｜道路、圍欄與設施周圍受保護"%[height,status]
	var spot: String="尚未選擇" if not (decor_cell(target) if category==2 or category>=4 else park.habitats.usable(region())) else "%s｜%s"%[BIOMES[terrain.get(target,"grass")],ITEMS[items[target]][0] if items.has(target) else "未放置景物"]
	var heading: String="棲地造景｜%s｜動物豐容互動 %d"%[LABELS[category],uses]
	if category==0 and park.habitats.usable(region()):
		for i in park.animals.size():
			if park.relocated[i] and park.habitats.region_at(park.construction.cell(park.animals[i].position))==region():
				var likes: Array=SPECIES.ecology(park.population.records[i].species).biomes
				heading="%s｜地表 %d%%｜偏好 %s"%[park.animal_name(i),roundi(biome_fit(i)),"／".join(likes.map(func(k):return BIOMES[k]))]
				break
	return "%s\n%s｜%s"%[heading,spot,status]

func update():
	if active:
		park.draw_buttons()
		park.refresh()

func cancel_prop():
	pending=""
	moving=null
	clear_ghost()

func clear_ghost():
	if is_instance_valid(ghost):
		ghost.hide()
		ghost.queue_free()
	ghost=null

func preview_prop():
	clear_ghost()
	if pending.is_empty() or not target is Vector2i: return
	ghost=Node3D.new()
	add_child(ghost)
	ghost.position=park.construction.cell_world(target)
	ghost.rotation.y=rotation_step*PI/2
	model(ghost,pending,theme)
	var ok:bool=free_cell(target,CATALOG.public_prop(pending)) and (moving!=null or park.cash>=ITEMS[pending][1])
	for child in ghost.get_children():
		if child is MeshInstance3D:
			var m:=StandardMaterial3D.new()
			m.albedo_color=Color(.35,1,.5,.55) if ok else Color(1,.25,.22,.6)
			m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			child.material_override=m
	status="%s｜%s｜%s"%[ITEMS[pending][0],"純裝飾" if CATALOG.group(pending)=="decor" else "棲地景物","可確認" if ok else ("資金不足" if moving==null and park.cash<ITEMS[pending][1] else "格子須平坦、空置且符合棲地")]

func select_prop(kind:String):
	pending=kind
	status="%s −%d｜點選位置再確認"%[ITEMS[kind][0],ITEMS[kind][1]]
	moving=null
	preview_prop()
	update()
	if active and CATALOG.group(kind)=="arboreal":park.guide.learning_event("arboreal","設施預覽："+ITEMS[kind][0])

func turn_prop():
	rotation_step=(rotation_step+1)%4
	preview_prop()
	update()

func next_theme():
	var keys:=CATALOG.THEMES.keys()
	theme=keys[(keys.find(theme)+1)%keys.size()]
	preview_prop()
	update()

func next_page():
	page=(page+1)%maxi(1,ceili(CATEGORIES[category].size()/4.0))
	update()

func start_move():
	if not items.has(target): return
	moving=target
	pending=items[target]
	rotation_step=rotations.get(target,0)
	theme=themes.get(target,"forest")
	preview_prop()
	update()

func rotate_existing(c:Vector2i)->bool:
	if park.crisis.closed() or not items.has(c) or not CATALOG.public_prop(items[c]):return false
	# Only visual rotation. Functional arboreal links and resources never change.
	rotations[c]=(int(rotations.get(c,0))+1)%4
	drop_node(c);draw_item(c)
	if is_instance_valid(park.builder):park.builder.undo.clear()
	return finish("已旋轉")

func move_prop(from:Vector2i,to:Vector2i)->bool:
	if park.crisis.closed() or not items.has(from) or not free_cell(to,CATALOG.public_prop(items[from])): return false
	if items[from] in CATALOG.CLIMATE:
		if park.climate.readonly() or park.rainforest.occupied(to):return fail("室內場館使用原有溫控")
		if items[from]=="climate_lamp" and not valid_cell(to) and park.guests.access(to).is_empty():return fail("照明須連接公共道路")
		park.climate.conditions[to]=park.climate.conditions.get(from,100.0)
		park.climate.conditions.erase(from)
		park.staff.route_cache.clear()
	park.arboreal.invalidate_cell(from)
	if park.habitat_eucalyptus.has(from):
		park.habitat_eucalyptus[to]=park.habitat_eucalyptus[from]
		park.habitat_eucalyptus.erase(from)
	for supply in park.specialist_food.values():
		if supply.has(from):supply[to]=supply[from];supply.erase(from)
	items[to]=items[from]
	if park.guests.directions.has(from):
		park.guests.directions[to]=park.guests.directions[from]
		park.guests.directions.erase(from)
	themes[to]=theme
	rotations[to]=rotation_step
	paid[to]=paid.get(from,0)
	items.erase(from)
	themes.erase(from)
	rotations.erase(from)
	paid.erase(from)
	drop_node(from)
	draw_item(to)
	park.guests.refresh_guide_labels()
	return finish("已移動")

func confirm_prop():
	if pending.is_empty() or not target is Vector2i: return
	if moving!=null:
		if move_prop(moving,target): cancel_prop()
	else:
		if place(pending,target) and is_instance_valid(park.builder) and not park.builder.continuous:cancel_prop()
	preview_prop()
	update()

func buttons():
	park.button(LABELS[category]+" ▸",switch_category)
	var menu:=OptionButton.new()
	for label in LABELS:menu.add_item(label)
	menu.select(category)
	menu.custom_minimum_size=Vector2(100,48)
	menu.set_meta("base_title","分類")
	park.buttons.add_child(menu)
	menu.item_selected.connect(func(i):category=i;page=0;cancel_prop();refresh_target();update())
	if category==12:
		if page==0:
			for k in park.rainforest.TYPES:park.button(park.rainforest.TYPES[k][0],park.rainforest.edit.bind(target,k))
		elif page==1:
			for k in park.rainforest.EQUIPMENT:park.button(park.rainforest.EQUIPMENT[k],park.rainforest.edit.bind(target,k))
			for pair in [["升溫","warm"],["降溫","cool"],["加濕","moist"],["降低濕度","dry_air"]]:park.button(pair[0],park.rainforest.edit.bind(target,pair[1]))
		else:
			for pair in [["步道玻璃屋頂 −28","canopy"],["切換屋頂","roof"],["拆除場館／屋頂","remove"]]:park.button(pair[0],park.rainforest.edit.bind(target,pair[1]))
		park.button("下一頁",func():page=(page+1)%3;update())
		park.button("返回",close)
		return
	if category==11:
		if page==0:
			for k in park.aquarium.THEMES:park.button(park.aquarium.THEMES[k][0],park.aquarium.preset.bind(target,k))
		elif page==1:
			for pair in [["新增/加深水槽","deepen"],["降低水深","shallower"],["拆除水槽格","remove"],["冷水","cold"],["熱帶","tropical"],["淡水","fresh"],["海水","salt"]]:park.button(pair[0],park.aquarium.edit.bind(target,pair[1]))
		elif page==2:
			for pair in [["透明隧道","straight"],["轉角隧道","corner"],["隧道出入口","entrance"],["水下觀景大廳","hall"],["拆除隧道","remove"]]:park.button(pair[0],park.aquarium.tunnel_edit.bind(target,pair[1]))
			park.button("切換水下鏡頭",park.aquarium.observe.bind(target))
		else:
			for k in park.aquarium.PROPS.keys().slice((page-3)*4,(page-2)*4):park.button(park.aquarium.PROPS[k][0],park.aquarium.place.bind(target,k))
			park.button("拆除設施",park.aquarium.remove_prop.bind(target))
		park.button("下一頁",func():page=(page+1)%8;update())
		park.button("返回",close)
		return
	if category==10:
		if not park.aviary.hint_seen:
			status="先圈選棲地並連接道路入口，再選擇圍欄與屋頂。錯誤結構將暫停飛行。"
			park.button("略過提示",func():park.aviary.hint_seen=true;park.persist();update())
		if page==0:
			for kind in park.aviary.WALLS:park.button(park.aviary.WALLS[kind][2],park.aviary.build_wall.bind(target,kind))
			for kind in park.aviary.ROOFS:park.button(park.aviary.ROOFS[kind][2],park.aviary.build_roof.bind(target,kind))
			for kind in park.aviary.DOORS:park.button(park.aviary.DOORS[kind][1],park.aviary.build_door.bind(target,kind))
			park.button("拆除屋頂格",park.aviary.remove_roof.bind(target))
		elif page==6:
			for kind in park.aviary.THEMES:park.button(park.aviary.THEMES[kind][0],park.aviary.preset.bind(target,kind))
		else:
			for kind in park.aviary.PROPS.keys().slice((page-1)*4,page*4):park.button("%s −%d"%[park.aviary.PROPS[kind][0],park.aviary.PROPS[kind][1]],park.aviary.place.bind(target,kind))
			park.button("拆除鳥園設施",park.aviary.remove.bind(target))
		park.button("下一頁",func():page=(page+1)%7;update())
		park.button("返回",close)
		return
	if category==9:
		if not park.wetland.hint_seen:
			status="在封閉棲地點選空地：挖淺水／深水、排水；保留可達岸線。可跳過提示。"
			park.button("略過提示",func():park.wetland.hint_seen=true;park.persist();update())
		park.button("3×3" if wide_brush else "1×1",brush_size)
		for pair in [["挖淺水","shallow"],["加深水池","deep"],["排水","drain"]]:park.button(pair[0],park.wetland.edit.bind(target,pair[1],wide_brush))
		for kind in park.wetland.PROPS.keys().slice(page*4,page*4+4):
			park.button("%s −%d"%[park.wetland.PROPS[kind][0],park.wetland.PROPS[kind][1]],park.wetland.place.bind(target,kind))
		park.button("下一頁",func():page=(page+1)%3;update())
		park.button("拆除濕地設施",park.wetland.remove.bind(target))
		if park.wetland.viewing!=null or park.wetland.props.get(target)=="glass_view":park.button("離開水下觀景" if park.wetland.viewing!=null else "進入水下觀景",func():park.wetland.observe(target);update())
		park.button("返回",close)
		return
	if category==3:
		park.button("3×3" if wide_brush else "1×1",brush_size)
		for pair in [["升高","raise"],["降低","lower"],["平整","flat"]]:
			var cost:=12 if wide_brush else 4
			park.button("%s −%d"%[pair[0],cost],park.terrain_editor.sculpt.bind(target,pair[1],wide_brush)).disabled=park.terrain_editor.plan(target,pair[1],wide_brush).is_empty() or park.cash<cost
		park.button("返回",close)
		return
	for key in CATEGORIES[category].slice(page*4,page*4+4):
		if category==0:
			var tile_button:Button=park.button(BIOMES[key]+(" −28" if key!="grass" else ""),paint.bind(key,target))
			tile_button.icon=ART.texture(key)
			tile_button.add_theme_constant_override("icon_max_width",46)
			tile_button.disabled=not park.habitats.usable(region())
		else:
			park.button("%s −%d"%[ITEMS[key][0],ITEMS[key][1]],select_prop.bind(key))
	if CATEGORIES[category].size()>4: park.button("下一頁",next_page)
	if category!=0:
		park.button(CATALOG.THEMES[theme],next_theme)
		if not pending.is_empty():
			park.button("旋轉",turn_prop)
			park.button("確認 %d"% (0 if moving!=null else ITEMS[pending][1]),confirm_prop).disabled=not free_cell(target,CATALOG.public_prop(pending)) or (moving==null and park.cash<ITEMS[pending][1])
			park.button("取消",func(): cancel_prop(); update())
		else:
			park.button("移動",start_move).disabled=not items.has(target)
			park.button("旋轉現有",rotate_at_target).disabled=not items.has(target) or not CATALOG.public_prop(items.get(target,""))
			park.button("拆除",remove.bind(target)).disabled=not items.has(target)
	park.button("返回",close)

func rotate_at_target():
	if target is Vector2i:rotate_existing(target)
