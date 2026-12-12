extends Node3D
## Editable habitat scenery and species-compatible behavioral enrichment.
const BIOMES={"grass":"草地","jungle":"雨林","desert":"乾旱","alpine":"高地"}
const ITEMS={"ball":["玩具球",18],"log":["氣味木",22],"feeder":["枝葉架",25],"tree":["樹木",14],"rock":["岩石",10],"pond":["水景",30],"shelter":["遮蔭棚",28]}
const ITEM_LIMIT=64
const CATEGORIES=[["grass","jungle","desert","alpine"],["ball","log","feeder"],["tree","rock","pond","shelter"]]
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
const PREFERRED={
	"capybara":["grass","jungle"],"wolf":["grass","alpine"],"deer":["grass","jungle"],"fox":["grass","alpine"],
	"lion":["grass","desert"],"tiger":["jungle","grass"],"elephant":["grass","jungle"],"giraffe":["grass","desert"],
	"zebra":["grass","desert"],"triceratops":["grass","jungle"],"apatosaurus":["jungle","grass"],"brachiosaurus":["jungle","grass"],
	"stegosaurus":["grass","alpine"],"trex":["grass","jungle"],"raptor":["desert","grass"],"parasaurolophus":["grass","jungle"],"spinosaurus":["jungle","grass"]
}
func update_biome_mix():
	biome_mix.clear()
	for id in park.habitats.regions.size():
		if not park.habitats.usable(id): continue
		var counts: Dictionary={}
		for c in park.habitats.regions[id].cells:
			var k: String=terrain.get(c,"grass")
			counts[k]=int(counts.get(k,0))+1
		biome_mix[id]=counts

func biome_fit(i: int) -> float:
	if not park.relocated[i]: return 100.0
	var id: int=park.habitats.region_at(park.construction.cell(park.animals[i].position))
	if not biome_mix.has(id): return 100.0
	var counts: Dictionary=biome_mix[id]
	var likes: Array=PREFERRED.get(park.population.records[i].species,["grass"])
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
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://art/biome.gdshader")
		mat.set_shader_parameter("base",Color({"jungle":"526c40","desert":"bd945e","alpine":"879480"}[key]))
		group.multimesh.mesh.material=mat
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
	piece(n,Vector3(0,.78*k,0),Vector3(.22,1.56,.22)*k,"765b40")
	for i in 3:
		var angle:=i*TAU/3
		piece(n,Vector3(cos(angle)*.33,1.6+i*.15,sin(angle)*.33)*k,Vector3(.98,.78,1.04)*k,["416b42","64884b","4f7743"][i],true)

func make_shelter(n: Node3D,k:=1.0):
	for x in [-.65,.65]:
		for z in [-.53,.53]:
			piece(n,Vector3(x,.58,z)*k,Vector3(.10,1.16,.10)*k,"775d3c")
	for i in 6:
		var panel:=piece(n,Vector3(-.65+i*.26,1.2,0)*k,Vector3(.28,.12,1.4)*k,"b5a26d")
		panel.rotation.z=0.08
	piece(n,Vector3(0,.055,0),Vector3(1.32,.1,1.1)*k,"c9b48b")

func region() -> int:
	return park.habitats.region_at(target) if target is Vector2i else -1

func valid_cell(c: Variant) -> bool:
	if not c is Vector2i: return false
	var id: int=park.habitats.region_at(c)
	return park.habitats.usable(id) and not park.habitats.regions[id].entries.has(c)

func decor_cell(c: Variant) -> bool:
	return c is Vector2i and park.construction.within_cell(c) and not park.construction.protected_path(c) and not park.staff.road(c) and not park.guests.facilities.has(c) and (valid_cell(c) or park.habitats.region_at(c)<0)

func free_cell(c: Variant,decor:=false) -> bool:
	if not (decor_cell(c) if decor else valid_cell(c)) or not park.construction.flat_cell(c) or items.has(c) or park.welfare.facilities.has(c) or park.habitat_food.get(c,0)>0 or park.habitat_meat.get(c,0)>0: return false
	for egg in park.population.eggs:
		if egg.relocated and park.construction.cell(egg.position)==c: return false
	return true

func finish(msg: String) -> bool:
	status=msg
	park.persist()
	update()
	return true

func fail(msg: String) -> bool:
	status=msg
	update()
	return false

func place(kind: String,c: Variant) -> bool:
	if park.crisis.closed(): return fail("閉園期間不能施工")
	if items.size()>=ITEM_LIMIT: return fail("已達景物上限 64")
	if not ITEMS.has(kind) or not free_cell(c,kind in CATEGORIES[2]): return fail("請選擇平坦且無設施的空格")
	var cost: int=ITEMS[kind][1]
	if park.cash<cost: return fail("資金不足")
	items[c]=kind
	park.cash-=cost
	park.ledger[2]+=cost
	draw_item(c)
	return finish("已設置 "+ITEMS[kind][0])

func remove(c: Variant) -> bool:
	if park.crisis.closed() or not items.has(c): return fail("此處沒有可移除景物")
	items.erase(c)
	drop_node(c)
	return finish("已移除")

func paint(kind: String,c: Variant) -> bool:
	if park.crisis.closed(): return fail("閉園期間不能施工")
	if not BIOMES.has(kind) or not c is Vector2i or not park.habitats.usable(park.habitats.region_at(c)): return fail("請選擇封閉棲地")
	var id: int=park.habitats.region_at(c)
	var changed:=false
	for cell in park.habitats.regions[id].cells:
		if terrain.get(cell,"grass")!=kind: changed=true
	if not changed: return fail("已是此地表")
	var cost:=0 if kind=="grass" else 28
	if park.cash<cost: return fail("資金不足")
	for cell in park.habitats.regions[id].cells:
		if kind=="grass": terrain.erase(cell)
		else: terrain[cell]=kind
	park.cash-=cost
	park.ledger[2]+=cost
	draw_terrain()
	park.terrain_editor.rebuild()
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
	nodes[c]=n
	match items[c]:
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
		"pond":
			piece(n,Vector3(0,.035,0),Vector3(1.65,.07,1.53),"8f8067",true)
			var water:=piece(n,Vector3(0,.075,0),Vector3(1.38,.07,1.25),"4e9b96",true)
			var mat:=ShaderMaterial.new()
			mat.shader=preload("res://art/pond.gdshader")
			water.material_override=mat
			for j in 4:
				piece(n,Vector3(cos(j*PI/2)*.73,.14,sin(j*PI/2)*.67),Vector3(.24,.23,.21),"81975b",true)
		"shelter": make_shelter(n)

func draw_terrain():
	update_biome_mix()
	for kind in groups:
		var placements: Array=[]
		for c in terrain:
			if terrain[c]==kind and park.construction.flat_cell(c):
				placements.append(park.construction_view.transform_at(park.construction.cell_world(c)+Vector3.UP*.019,Vector3(1.99,.01,1.99)))
		park.construction_view.update_group(groups[kind],placements)

func reconcile():
	var changed:=false
	for c in items.keys():
		if not (decor_cell(c) if items[c] in CATEGORIES[2] else valid_cell(c)) or park.welfare.facilities.has(c):
			items.erase(c)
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
	var r: Dictionary=park.population.records[i]
	match kind:
		"ball": return r.species not in ["brachiosaurus","apatosaurus","trex","spinosaurus"]
		"log": return park.diet(i)=="meat"
		"feeder": return park.diet(i)=="plant"
	return false

func source(i: int) -> Variant:
	if not park.relocated[i] or park.crisis.escaped(i) or park.crisis.ill(i): return null
	var id: int=park.habitats.region_at(park.construction.cell(park.animals[i].position))
	var closest: Variant=null
	var dist:=INF
	for c in items:
		if park.habitats.region_at(c)!=id or not compatible(items[c],i): continue
		var d: float=park.animals[i].position.distance_squared_to(park.construction.cell_world(c))
		if d<dist:
			closest=c
			dist=d
	return closest

func valid_goal(i: int,c: Variant) -> bool:
	return items.has(c) and compatible(items[c],i) and not park.crisis.ill(i) and park.relocated[i] and park.habitats.region_at(c)==park.habitats.region_at(park.construction.cell(park.animals[i].position))

func interaction(i: int,c: Vector2i,dt: float):
	# Active play is an animation/relaxation behavior, not a free food supply.
	var a: Dictionary=park.welfare.individuals[i]
	a.stress=maxf(0,a.stress-dt*1.7)
	var n: Node3D=nodes.get(c)
	if is_instance_valid(n) and items.get(c)=="ball":
		n.rotation.z+=dt*1.8

func snapshot() -> Dictionary:
	return {"items":items.duplicate(),"terrain":terrain.duplicate(),"uses":uses}

func restore(data: Variant):
	if not data is Dictionary: return
	uses=maxi(0,int(data.get("uses",0)))
	if data.get("items") is Dictionary:
		for c in data.items:
			if items.size()<ITEM_LIMIT and ITEMS.has(data.items[c]) and not park.welfare.facilities.has(c) and (decor_cell(c) if data.items[c] in CATEGORIES[2] else valid_cell(c)) and park.construction.flat_cell(c):
				items[c]=data.items[c]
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
	active=false
	park.terrain_editor.select(null)
	park.construction_view.highlight_habitat([])
	park.draw_buttons()
	park.refresh()

func switch_category():
	category=(category+1)%4
	refresh_target()
	update()

func brush_size():
	wide_brush=not wide_brush
	refresh_target()
	update()

func tap(p: Vector3):
	target=park.construction.cell(p)
	refresh_target()
	update()

func refresh_target():
	if category==3:
		park.construction_view.highlight_habitat([])
		park.terrain_editor.select(target,wide_brush)
		status="選擇地格後升降或平整" if target is Vector2i else "請點選地面"
	else:
		park.terrain_editor.select(null)
		var valid: bool=decor_cell(target) if category==2 else park.habitats.usable(region())
		park.construction_view.highlight_habitat([target] if valid else [])
		status="已選擇地格" if valid else "點選園區空地" if category==2 else "請選擇封閉新棲地"

func details() -> String:
	if category==3:
		var height: float=park.construction.height_at(park.construction.cell_world(target)) if target is Vector2i else 0.0
		return "地形工具｜高度 %.1f m｜每次 0.5 m｜平整回到原地面\n%s｜道路、圍欄與設施周圍受保護"%[height,status]
	var spot: String="尚未選擇" if not (decor_cell(target) if category==2 else park.habitats.usable(region())) else "%s｜%s"%[BIOMES[terrain.get(target,"grass")],ITEMS[items[target]][0] if items.has(target) else "未放置景物"]
	var heading: String="棲地造景｜%s｜動物豐容互動 %d"%[["地表","豐容","裝飾","地形"][category],uses]
	if category==0 and park.habitats.usable(region()):
		for i in park.animals.size():
			if park.relocated[i] and park.habitats.region_at(park.construction.cell(park.animals[i].position))==region():
				var likes: Array=PREFERRED.get(park.population.records[i].species,["grass"])
				heading="%s｜地表 %d%%｜偏好 %s"%[park.animal_name(i),roundi(biome_fit(i)),"／".join(likes.map(func(k):return BIOMES[k]))]
				break
	return "%s\n%s｜%s"%[heading,spot,status]

func update():
	if active:
		park.draw_buttons()
		park.refresh()

func buttons():
	park.button(["地表","豐容","裝飾","地形"][category]+" ▸",switch_category)
	if category==3:
		park.button("3×3" if wide_brush else "1×1",brush_size)
		for pair in [["升高","raise"],["降低","lower"],["平整","flat"]]:
			var cost:=12 if wide_brush else 4
			park.button("%s −%d"%[pair[0],cost],park.terrain_editor.sculpt.bind(target,pair[1],wide_brush)).disabled=park.terrain_editor.plan(target,pair[1],wide_brush).is_empty() or park.cash<cost
		park.button("返回",close)
		return
	for key in CATEGORIES[category]:
		if category==0:
			park.button(BIOMES[key]+(" −28" if key!="grass" else ""),paint.bind(key,target)).disabled=not park.habitats.usable(region())
		else:
			park.button("%s −%d"%ITEMS[key],place.bind(key,target)).disabled=not free_cell(target,category==2)
	if category!=0: park.button("移除",remove.bind(target)).disabled=not items.has(target)
	park.button("返回",close)
