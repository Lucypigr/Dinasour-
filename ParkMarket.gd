extends Node
const CATALOG=preload("res://ParkSpecies.gd")
const SPECIES=preload("res://ParkSpecies.gd").DATA
var park: Node
var active:=false
var selling:=false
var picking:=false
var species:="deer"
var sex:="F"
var target: Variant=null # null means starter
var sale_id:=-1
var panel:=PanelContainer.new()
var status:=""
var built_cards:Dictionary={}
var cards:Dictionary:
	get:
		if built_cards.size()<SPECIES.size() and responsive_grid!=null:make_cards(SPECIES.size())
		return built_cards
var preview_view:=SubViewport.new()
var preview_root:=Node3D.new()
var preview_camera:=Camera3D.new()
var preview_water:MeshInstance3D
var preview_model: Node3D
var preview_key: String=""
var preview_caption:=Label.new()
var candidate_label:=Label.new()
var candidate_epoch:=-1
var category:=OptionButton.new()
var empty_results:=Label.new()
var search:=LineEdit.new()
var catalog_scroll:=ScrollContainer.new()
var responsive_grid:GridContainer
var responsive_row:BoxContainer
var responsive_holder:SubViewportContainer

func build_ui():
	park.ui.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left=-336
	panel.offset_right=336
	panel.offset_top=-95
	panel.offset_bottom=73
	var layout:=VBoxContainer.new()
	var content_scroll:=ScrollContainer.new()
	content_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(content_scroll)
	var row:=BoxContainer.new()
	responsive_row=row
	row.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.size_flags_vertical=Control.SIZE_EXPAND_FILL
	content_scroll.add_child(row)
	row.add_child(layout)
	layout.size_flags_vertical=Control.SIZE_EXPAND_FILL
	layout.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var title:=Label.new()
	title.text="物種交易所"
	title.add_theme_font_size_override("font_size",18)
	title.add_theme_color_override("font_color",Color("e8d0a2"))
	var heading:=HBoxContainer.new()
	layout.add_child(heading)
	heading.add_child(title)
	candidate_label.add_theme_font_size_override("font_size",12)
	candidate_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	candidate_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	heading.add_child(candidate_label)
	var filters:=HBoxContainer.new()
	search.clear_button_enabled=true
	search.text_submitted.connect(func(_q):search.release_focus())
	search.custom_minimum_size.y=44
	category.custom_minimum_size.y=44
	var filter_scroll:ScrollContainer=park.ux.row_scroll(layout,filters,42)
	filters.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	filter_scroll.scroll_deadzone=8
	for label in CATALOG.CATEGORIES:category.add_item(label)
	filters.add_child(category)
	search.placeholder_text="名稱／棲地／價格"
	search.custom_minimum_size.x=112
	search.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	filters.add_child(search)
	category.item_selected.connect(func(_i):filter_cards())
	search.text_changed.connect(func(_q):filter_cards())
	var grid:=GridContainer.new()
	responsive_grid=grid
	grid.columns=4
	grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var list:=catalog_scroll
	list.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	list.size_flags_vertical=Control.SIZE_EXPAND_FILL
	list.scroll_deadzone=9
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	list.custom_minimum_size.y=58
	empty_results.text="找不到符合條件的物種"
	empty_results.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	empty_results.hide()
	layout.add_child(empty_results)
	layout.add_child(list)
	list.add_child(grid)
	var col:=VBoxContainer.new()
	col.custom_minimum_size.x=205
	row.add_child(col)
	var holder:=SubViewportContainer.new()
	responsive_holder=holder
	holder.custom_minimum_size=Vector2(205,126)
	holder.size_flags_vertical=Control.SIZE_EXPAND_FILL
	holder.stretch=true
	holder.mouse_filter=Control.MOUSE_FILTER_IGNORE
	col.add_child(holder)
	preview_view.own_world_3d=true
	preview_view.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
	preview_view.transparent_bg=false
	holder.add_child(preview_view)
	preview_view.add_child(preview_root)
	var world:=WorldEnvironment.new()
	world.environment=Environment.new()
	world.environment.background_mode=Environment.BG_COLOR
	world.environment.background_color=Color("253c36")
	world.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color=Color("f6e5c5")
	world.environment.ambient_light_energy=.75
	preview_root.add_child(world)
	var light:=DirectionalLight3D.new()
	preview_root.add_child(light)
	light.rotation_degrees=Vector3(-40,-35,0)
	light.light_energy=1.12
	preview_root.add_child(preview_camera)
	preview_camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	preview_camera.current=true
	preview_view.size_changed.connect(frame_preview)
	preview_water=preload("res://ParkCatalogWater.gd").attach(preview_camera)
	preview_caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	preview_caption.add_theme_font_size_override("font_size",14)
	col.add_child(preview_caption)
	catalog_scroll.resized.connect(reveal_selection)
	panel.hide()

func reveal_selection():
	if not panel.visible or not cards.has(species):return
	# Wait until both grid and scrollbar have their new ranges after rotation.
	await get_tree().process_frame
	await get_tree().process_frame
	if panel.visible and cards[species].visible:
		var card:Button=cards[species]
		var offset:=float(catalog_scroll.scroll_vertical)
		if card.position.y<offset or card.position.y+card.size.y>offset+catalog_scroll.size.y:
			catalog_scroll.scroll_vertical=roundi(card.position.y-(catalog_scroll.size.y-card.size.y)*.5)

func update_preview():
	if not panel.visible or preview_key==species: return
	if is_instance_valid(preview_model):
		preview_model.free()
	preview_model=park.create_animal_visual(preview_root,1.0,species)
	preview_key=species
	reveal_selection()
	var p: Dictionary=SPECIES[species]
	preview_water.visible=CATALOG.MARINE.has(species)
	frame_preview()
	preview_caption.text="%s  ·  %s  ·  %s"%[p.name,preload("res://ParkSpecies.gd").diet_label(species),"卵生" if p.mode=="egg" else "胎生"]

func frame_preview():
	if not is_instance_valid(preview_model) or not preview_camera.is_inside_tree():return
	var view:=preload("res://ParkCatalogWater.gd").angle(species)
	var direction:=Vector3(cos(view.x)*cos(view.y),sin(view.y),sin(view.x)*cos(view.y)) if CATALOG.MARINE.has(species) else Vector3(5,2.1,5)
	preload("res://ParkCatalogCamera.gd").frame(preview_camera,species,"idle",direction)

func open():
	active=true
	selling=false
	picking=false
	target=null
	status=""
	park.selected=-1
	park.set_view(false)
	panel.show()
	update()
	reveal_selection()

func close():
	active=false
	panel.hide()
	park.construction_view.highlight_habitat([])
	park.info="點選動物查看健康、遺傳及生活狀態。"
	park.draw_buttons()
	park.refresh()

func select_species(key: String):
	species=key
	status=""
	update()
	if active and panel.visible:
		if key in CATALOG.PREHISTORIC:park.guide.context("dinosaur","百科：查看史前物種的安全、食性與空間。")
		if CATALOG.EXHIBIT.has(key):park.guide.learning_event("exhibit","市場："+SPECIES[key].name)

func switch_sex():
	sex="M" if sex=="F" else "F"
	update()

func choose_home():
	picking=true
	panel.hide()
	status="點選地圖中的封閉棲地，或原棲地。"
	update()

func show_species():
	selling=false
	picking=false
	panel.show()
	status=""
	update()

func tap(p: Vector3):
	if not picking or selling:
		return
	var c: Vector2i=park.construction.cell(p)
	var id: int=park.habitats.region_at(c)
	if Rect2(-6,-3.3,12,6.6).has_point(Vector2(p.x,p.z)):
		target=null
	elif park.habitats.usable(id):
		target=c
	else:
		status="此處不是可入住棲地。"
		update()
		return
	picking=false
	status=""
	highlight()
	update()

func destination() -> int:
	return -1 if target==null else park.habitats.region_at(target)

func focus_home(pos: Vector3):
	park.camera_control.center=pos
	park.camera_control.overview_size=maxf(park.camera_control.overview_size,16.0)
	park.camera_control.set_view(false,null)

func highlight():
	var id:=destination()
	park.construction_view.highlight_habitat(park.habitats.regions[id].cells if park.habitats.usable(id) else [])

func rejection(key: String,id: int,exclude:=-1,enforce_area:=true) -> String:
	if not SPECIES.has(key):
		return "未知物種"
	var p: Dictionary=SPECIES[key]
	if id<0 and (p.diet!="plant" or key in park.research.DINOS or key in ["ostrich","hippo","tapir"] or key in CATALOG.PHASE242 or key in CATALOG.PHASE243):
		return "此物種需要獨立新棲地"
	if id>=0 and not park.habitats.usable(id):
		return "棲地尚未完成"
	var marine_error:String=park.aquarium.rejection(key,id,exclude)
	if not marine_error.is_empty():return marine_error
	var aviary_error:String=park.aviary.rejection(key,id,exclude)
	if not aviary_error.is_empty():return aviary_error
	var exhibit_error:String=park.rainforest.rejection(key,id,exclude)
	if not exhibit_error.is_empty():return exhibit_error
	var required: float=p.area
	for i in park.animals.size():
		if i==exclude: continue
		var home: int=park.crisis.home_id(i)
		if home!=id: continue
		var r: Dictionary=park.population.records[i]
		var other: Dictionary=SPECIES[r.species]
		var mix: Dictionary=preload("res://ParkSpecies.gd").mixing(key,r.species)
		if mix.level==2: return "禁止混養："+mix.reason
		required+=other.area*(1 if r.pregnancy.is_empty() else 2)
	for egg in park.population.eggs:
		var home: int=park.habitats.region_at(park.construction.cell(egg.position)) if egg.relocated else -1
		if home!=id: continue
		var other: Dictionary=SPECIES[egg.child.species]
		if preload("res://ParkSpecies.gd").mixing(key,egg.child.species).level==2:
			return "棲地內有不相容的蛋"
		required+=other.area
	var area: float=79.2 if id<0 else park.habitats.regions[id].area
	if enforce_area and required>area and not CATALOG.MARINE.has(key):
		return "空間不足，需要 %d 平方公尺"%ceili(required)
	return ""

# Long animals face +X when delivered. Prefer a dry turning space before
# applying the original maximum-spacing rule, without rejecting small exhibits.
func delivery_cells(cells:Array)->Array:
	if species not in ["nile_crocodile","american_alligator","green_anaconda","polar_bear","tiger","jaguar","leopard","snow_leopard","cheetah","eurasian_lynx","wolf","fox","dingo","hyena"]:return cells
	var open:Array=[]
	for c:Vector2i in cells:
		if park.construction.wet_cells.has(c) or park.wetland.props.has(c) or park.welfare.facilities.has(c) or park.habitat_art.items.has(c):continue
		var adjacent:Array=park.habitats.neighbors(c)
		if adjacent.size()==4 and not adjacent.any(func(n):return park.construction.wet_cells.has(n) or park.wetland.props.has(n)):
			open.append(c)
	return open if not open.is_empty() else cells

func buy() -> bool:
	if not park.research.unlocked(species):
		status="請先完成物種研究"
		update()
		return false
	var p: Dictionary=SPECIES[species]
	var id:=destination()
	status=rejection(species,id) if target==null or id>=0 else "請重新選擇棲地"
	if status.is_empty() and park.population.pending_count()>=park.capacity.animal_limit():
		status="已達手機版動物上限"
	if status.is_empty() and park.cash<p.price:
		status="資金不足"
	if not status.is_empty():
		update()
		return false
	var pos: Vector3=park.starter_birth_slot(park.animals.size())
	if id>=0:
		var cells: Array=delivery_cells(park.habitats.regions[id].cells)
		var cell: Vector2i=cells[0]
		var best:=-1.0
		for c: Vector2i in cells:
			if park.construction.wet_cells.has(c):continue
			var nearest:=999.0
			for i in park.animals.size():
				nearest=minf(nearest,park.animals[i].position.distance_squared_to(park.construction.cell_world(c)))
			if nearest>best:
				cell=c
				best=nearest
		pos=park.cell_slot(park.animals.size(),cell)
	var uid: int=park.population.next_id
	var r: Dictionary=park.population.candidate(species,sex)
	r.name="%s %d"%[p.name,uid]
	park.population.consume_candidate(species,sex)
	park.population.next_id+=1
	park.cash-=p.price
	park.economy.acquisitions+=p.price
	park.population.records.append(r)
	park.append_individual(r,pos,id>=0)
	park.population.last_event="已引入%s"%r.name
	park.population_changed()
	park.guide.tutorial.purchase(uid)
	park.persist()
	status="已購買%s，請留意飼料、水及休息區。"%r.name
	panel.hide()
	focus_home(pos)
	park.persist()
	update()
	return true

func sell_mode():
	selling=true
	picking=false
	panel.hide()
	sale_id=park.population.records[0].id if not park.population.records.is_empty() else -1
	status=""
	update()

func cycle_sale(delta: int):
	if park.animals.is_empty(): return
	var i: int=park.population.index_of(sale_id)
	i=posmod(i+delta,park.animals.size())
	sale_id=park.population.records[i].id
	status=""
	update()

func sale_value(i: int) -> int:
	if i<0 or i>=park.animals.size() or park.crisis.ill(i) or park.crisis.escaped(i): return 0
	var r: Dictionary=park.population.records[i]
	if park.population.stage(r)!="成年" or not r.pregnancy.is_empty(): return 0
	var genetic:=0.0
	for k in park.population.GENE_KEYS: genetic+=float(r.genes.get(k,.5))/5.0
	var age_factor:=clampf(1.0-(r.age-park.population.profile(r).adult)/maxf(1.0,park.population.profile(r).elder-park.population.profile(r).adult),0,1)
	return maxi(1,mini(int(SPECIES[r.species].price*.79),roundi(SPECIES[r.species].price*(0.35+0.25*park.welfare.overall(park.welfare_scores(i))/100.0+.1*genetic+.08*age_factor))))

func sell() -> bool:
	var i: int=park.population.index_of(sale_id)
	var price:=sale_value(i)
	if price<=0:
		status="只有未懷孕的成年動物可出售"
		update()
		return false
	var name: String=park.population.records[i].name
	park.cash+=price
	park.economy.animal_sales+=price
	park.population.archive(park.population.records[i],"出售")
	park.population.records.remove_at(i)
	park.population.prune_history()
	park.remove_individual(i)
	sale_id=park.population.records[mini(i,park.animals.size()-1)].id if not park.animals.is_empty() else -1
	status="已出售%s，收入 %d"%[name,price]
	park.persist()
	update()
	return true

# A complete enclosure with visitor road, gate, water and resting area.
func blueprint(min_side:int=0,north_first:=false) -> Dictionary:
	var p: Dictionary=SPECIES[species]
	var side:=maxi(3,ceili(sqrt(p.space*maxi(p.social,1)/4.0)))
	if CATALOG.FLIGHT.has(species) and CATALOG.FLIGHT[species][0]>0:side=maxi(side,ceili(float(CATALOG.FLIGHT[species][0]))+3)
	var marine_setup:Dictionary={}
	if CATALOG.MARINE.has(species):
		var m:Dictionary=CATALOG.MARINE[species]
		side=maxi(side,ceili(sqrt(float(m.volume)*maxi(1,p.social)/(4.0*m.depth)))+2*ceili(m.radius/2.0)+2)
		marine_setup=m.duplicate()
	side=maxi(side,min_side)
	var data: RefCounted=park.construction
	for row in ([-5,2] if north_first else [2,-5]):
		for x in range(6,26-side):
			var z: int=row if row==2 else row-side+1
			var clear:=true
			for a in range(x,x+side):
				for b in range(z,z+side):
					var c:=Vector2i(a,b)
					if not data.flat_cell(c) or data.protected_path(c) or data.paths.has(c) or park.habitats.region_at(c)>=0 or park.guests.facilities.has(c) or park.habitat_art.items.has(c):
						clear=false
					for e in [Vector3i(a,b,0),Vector3i(a,b+1,0),Vector3i(a,b,1),Vector3i(a+1,b,1)]:
						if data.fences.has(e): clear=false
			if not clear: continue
			var copy: RefCounted=preload("res://ParkConstruction.gd").new()
			copy.restore(data.snapshot())
			var cost:=0
			var road_y:=z-1 if row==2 else z+side
			var segments: Array=[[Vector2i(6,1),Vector2i(x+side-1,1)]]
			if road_y!=1:
				segments.append([Vector2i(x+side-1,1),Vector2i(x+side-1,road_y)])
				segments.append([Vector2i(x,road_y),Vector2i(x+side-1,road_y)])
			for segment in segments:
				var plan: Dictionary=copy.path_preview(segment[0],segment[1])
				if plan.items.is_empty(): continue
				for c in plan.items:
					if park.guests.facilities.has(c) or park.habitat_art.items.has(c) or park.habitats.region_at(c)>=0: clear=false
				if not clear or not copy.commit(plan,100000): clear=false; break
				cost+=plan.price
			if not clear: continue
			var corners:=[Vector2i(x,z),Vector2i(x+side,z),Vector2i(x+side,z+side),Vector2i(x,z+side)]
			for i in 4:
				var plan: Dictionary=copy.fence_preview(corners[i],corners[(i+1)%4])
				if not copy.commit(plan,100000): clear=false; break
				cost+=plan.price
			if not clear: continue
			var edge:=Vector3i(x,z if row==2 else z+side,0)
			var gate: Dictionary=copy.gate_preview(copy.edge_center(edge))
			if not copy.commit(gate,100000): continue
			cost+=gate.price+44+park.feed_cost(p.diet)+(75 if species=="koala" else 0)
			var bird_setup:Dictionary={}
			if CATALOG.FLIGHT.has(species) and CATALOG.FLIGHT[species][0]>0:
				if park.aviary.roofs.size()+side*side>park.capacity.scaled_limit(park.aviary.LIMIT):continue
				var h:float=CATALOG.FLIGHT[species][1]
				var wall:String="reinforced" if h>6 else "metal_mesh" if h>4 else "wood_mesh"
				var roof:String="dome" if h>6 else "glass" if h>4 else "mesh"
				cost+=4*side*int(park.aviary.WALLS[wall][1])+side*side*int(park.aviary.ROOFS[roof][1])+26
				bird_setup={"wall":wall,"roof":roof,"gate":edge}
			if not marine_setup.is_empty():cost+=side*side*14+130
			var exhibit:String=CATALOG.EXHIBIT.get(species,{}).get("box","")
			if not exhibit.is_empty():
				if park.rainforest.total_cells()+side*side>park.rainforest.MAX_CELLS:continue
				cost+=park.rainforest.cost(side*side,exhibit)
			return {"exhibit":exhibit,"marine":marine_setup,"data":copy.snapshot(),"cost":cost,"cell":Vector2i(x,z if row==2 else z+side-1),"water":Vector2i(x+1,z),"rest":Vector2i(x+2,z),"rack":Vector2i(x+1,z+1),"tree":Vector2i(x+2,z+1),"bird":bird_setup}
	return {}

var cached_plan: Dictionary={}
func quick_build(min_side:int=0,north_first:=false) -> bool:
	if park.crisis.closed():
		status="緊急閉園中，無法施工"
		update()
		return false
	var plan:=blueprint(min_side,north_first)
	if plan.is_empty() or park.cash<plan.get("cost",999999):
		status="沒有可用建地或資金不足"
		update()
		return false
	var before: Dictionary=park.construction.snapshot()
	park.construction.restore(plan.data)
	park.habitats.rebuild()
	var id: int=park.habitats.region_at(plan.cell)
	if not park.habitats.usable(id) or not park.staff.can_rebuild() or not park.guests.can_rebuild() or not park.guests.reachable.has(Vector2i(plan.cell.x,plan.cell.y-1) if plan.cell.y==2 else Vector2i(plan.cell.x,plan.cell.y+1)):
		park.construction.restore(before)
		park.habitats.rebuild()
		park.staff.route_cache.clear()
		park.guests.rebuild_network()
		status="此建地與既有設施衝突"
		update()
		return false
	park.cash-=plan.cost
	var feed: int=park.feed_cost(SPECIES[species].diet)
	park.ledger[2]+=plan.cost-feed
	park.ledger[3]+=feed
	if plan.marine.is_empty():
		park.welfare.facilities[plan.water]="water"
		park.welfare.facilities[plan.rest]="rest"
	else:
		var entry:Vector2i=park.habitats.regions[id].entries[0]
		for c:Vector2i in park.habitats.regions[id].cells:
			if c.y==entry.y and absi(c.x-entry.x)<3:continue
			park.aquarium.configure(c,plan.marine.depth,plan.marine.temperature,plan.marine.salinity)
		park.aquarium.props[entry]="feeder"
		park.aquarium.props[entry+Vector2i.RIGHT]="circulation"
		park.aquarium.props[entry+Vector2i.RIGHT*2]="temperature"
		if plan.marine.shore:
			for d:Vector2i in park.aquarium.DIR:
				if park.aquarium.tanks.has(entry+d):
					park.aquarium.props[entry+d]="shore";break
		park.aquarium.cache.clear()
	if species=="koala":
		for pair in [[plan.rack,"leaf_rack"],[plan.tree,"eucalyptus"]]:
			var c:Vector2i=pair[0]
			park.habitat_art.items[c]=pair[1]
			park.habitat_art.paid[c]=park.habitat_art.ITEMS[pair[1]][1]
			park.habitat_art.draw_item(c)
		park.add_habitat_food(plan.rack,"eucalyptus")
	else:park.add_habitat_food(plan.cell,SPECIES[species].diet)
	if not plan.bird.is_empty():
		for e in park.aviary.edges(id):park.aviary.walls[e]=plan.bird.wall
		for c in park.habitats.regions[id].cells:park.aviary.roofs[c]=plan.bird.roof
		park.aviary.doors[plan.bird.gate]="double"
	if not plan.get("exhibit","").is_empty():park.rainforest.register_box(plan.cell,plan.exhibit,true)
	park.reconcile_habitats()
	park.staff.reconcile()
	park.guests.reconcile()
	park.construction_view.rebuild()
	park.construction_view.show_facilities(park.welfare.facilities)
	target=plan.cell
	focus_home(park.construction.cell_world(plan.cell))
	panel.hide()
	picking=false
	highlight()
	status="生態展示箱已完工，含環控、休息區及飼料。" if not plan.get("exhibit","").is_empty() else "海洋水族館已完工，包含海水及餵食站。" if not plan.marine.is_empty() else "鳥園已完工，含防逃入口、屋頂、水槽與飼料。" if not plan.bird.is_empty() else "新棲地已完工，含水槽、休息區及飼料。"
	park.persist()
	update()
	return true

func tick_candidate():
	if active and not selling and candidate_epoch!=int(park.population.market_age/park.population.MARKET_PERIOD): update_candidate()

func update_candidate():
	candidate_epoch=int(park.population.market_age/park.population.MARKET_PERIOD)
	var r: Dictionary=park.population.candidate(species,sex)
	var g: Dictionary=r.genes
	if species=="indian_peafowl" and preview_key==species and is_instance_valid(preview_model):
		park.peafowl_plumage(preview_model.get_meta("motion_model"),sex=="M" and r.age>=SPECIES.indian_peafowl.adult)
	if species=="lion" and preview_key==species and is_instance_valid(preview_model):
		var mane:=preview_model.find_child("Mane",true,false) as MeshInstance3D
		if mane:mane.visible=sex=="M" and r.age>=SPECIES.lion.adult
	candidate_label.text="%s %.1f 歲｜候選｜體型 %d 活力 %d 生育 %d 抗病 %d 適應 %d"%["雌性" if sex=="F" else "雄性",r.age,roundi(g.size*100),roundi(g.vitality*100),roundi(g.fertility*100),roundi(g.resistance*100),roundi(g.adaptation*100)]

func filter_cards():
	var changed:=false
	var count:=0
	for k in cards:
		var shown:bool=CATALOG.matches(k,category.selected,search.text,park.research.unlocked(k))
		if shown:count+=1
		if cards[k].visible!=shown:
			changed=true
			cards[k].visible=shown
	empty_results.visible=count==0
	catalog_scroll.visible=count>0
	if changed:catalog_scroll.scroll_vertical=0

func update():
	update_preview()
	update_candidate()
	for k in cards:
		cards[k].disabled=k==species
		cards[k].text="%s %s\n%s %d㎡"%[SPECIES[k].name,str(SPECIES[k].price) if park.research.unlocked(k) else "鎖定",CATALOG.diet_label(k),SPECIES[k].area]
		cards[k].tooltip_text="建議空間 %d㎡｜%s"%[SPECIES[k].space,"進階" if SPECIES[k].price>=100 else "入門"]
	filter_cards()
	cached_plan=blueprint() if active and not selling else {}
	park.draw_buttons()
	park.refresh()

func buttons():
	if selling:
		park.button("上一隻",cycle_sale.bind(-1))
		park.button("下一隻",cycle_sale.bind(1))
		park.button("出售 +%d"%sale_value(park.population.index_of(sale_id)),sell)
		park.button("購買市場",show_species)
		park.button("返回",close)
	else:
		park.button("選棲地",choose_home)
		park.button("購買 −%d"%SPECIES[species].price if park.research.unlocked(species) else "未解鎖",buy).disabled=not park.research.unlocked(species)
		park.button("雌性" if sex=="F" else "雄性",switch_sex)
		park.button("返回",close)
		park.button("物種",show_species)
		park.button("快建 −%d"%cached_plan.cost if not cached_plan.is_empty() else "無建地",quick_build).disabled=cached_plan.is_empty()
		park.button("出售",sell_mode)

func mixing_warning(key: String,id: int) -> String:
	for i in park.animals.size():
		if park.crisis.home_id(i)!=id: continue
		var mix: Dictionary=preload("res://ParkSpecies.gd").mixing(key,park.population.records[i].species)
		if mix.level==1: return "有條件混養："+mix.reason
	return ""

func details() -> String:
	if selling:
		var i: int=park.population.index_of(sale_id)
		return ("出售｜%s｜可得 %d"%[park.animal_name(i),sale_value(i)] if i>=0 else "沒有動物可出售")+"｜"+status
	var p: Dictionary=SPECIES[species]
	var id:=destination()
	var home:="原棲地" if target==null else "棲地 %d"%(id+1) if id>=0 else "未選棲地"
	var reason:=rejection(species,id) if target==null or id>=0 else "請選棲地"
	if not park.research.unlocked(species): reason="請先完成物種研究"
	elif reason.is_empty():
		var warning:=mixing_warning(species,id)
		if not warning.is_empty(): reason=warning
	return "%s｜%s｜%s｜至少 %d 平方公尺｜建議 %d 隻｜%s\n%s"%[p.name,preload("res://ParkSpecies.gd").diet_label(species),"胎生" if p.mode=="live" else "卵生",p.area,p.social,home,status if not status.is_empty() else ("可以入住" if reason.is_empty() else reason)]+("｜"+candidate_label.text.replace("\n","｜") if not panel.visible else "")

func adapt(extent:Vector2):
	if responsive_grid==null:return
	var narrow:=extent.x<650
	responsive_row.vertical=narrow
	# Reserve enough width for the longest two-line diet and price label.
	responsive_grid.columns=1 if extent.x<488 or (not narrow and extent.x<708) else 2
	panel.offset_left=-minf(336,extent.x/2-5)
	panel.offset_right=minf(336,extent.x/2-5)
	panel.offset_top=-minf(230 if narrow else 92,extent.y/2-5)
	panel.offset_bottom=minf(175 if narrow else 72,extent.y/2-5)
	responsive_holder.custom_minimum_size=Vector2(205,110 if narrow else 92)

func fit_between(top:float,bottom:float):
	if responsive_grid==null:return
	var mid:float=park.get_viewport().get_visible_rect().size.y/2
	# Keep a strip of the park visible for choosing the destination enclosure.
	if not responsive_row.vertical and mid>=195.:bottom=minf(bottom,2*mid-106.)
	panel.offset_top=top-mid
	panel.offset_bottom=maxf(top+64,bottom)-mid

# Warm the hidden roster incrementally. Opening immediately always completes it.
func _process(_delta:float):
	if responsive_grid==null:return
	make_cards(built_cards.size()+3)
	if built_cards.size()==SPECIES.size():set_process(false)

func make_cards(limit:int):
	var keys:=SPECIES.keys()
	for index in range(built_cards.size(),mini(limit,keys.size())):
		var key:String=keys[index]
		var p: Dictionary=SPECIES[key]
		var b:=Button.new()
		b.text="%s  %d"%[p.name,p.price]
		b.add_theme_color_override("font_color",Color("ffd6a2") if key in park.research.DINOS else Color("ccebc9"))
		b.custom_minimum_size=Vector2(108,56)
		b.alignment=HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size",14)
		var selected:=StyleBoxFlat.new()
		selected.bg_color=Color("22584d")
		selected.border_color=Color("e8d0a2")
		selected.set_border_width_all(2)
		selected.set_corner_radius_all(10)
		b.add_theme_stylebox_override("disabled",selected)
		b.add_theme_color_override("font_disabled_color",Color("ffe8b5"))
		b.add_theme_color_override("icon_disabled_color",Color.WHITE)
		b.icon=CATALOG.thumbnail(key)
		b.add_theme_constant_override("icon_max_width",36)
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		b.pressed.connect(select_species.bind(key))
		responsive_grid.add_child(b)
		built_cards[key]=b
