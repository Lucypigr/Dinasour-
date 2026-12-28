extends "res://Habitat.gd"

const SAVE := "user://pond-v1.cfg"
const SANDBOX_SAVE := "user://pond-sandbox-v1.cfg"
static var session_sandbox:=false
static var session_challenge:=""
var challenge:Node
var sandbox:=false
var research: Node
var guide: Node
var progress: Node
var management: Node
var finance: Node
var crisis: Node3D
var crisis_button: Button
var habitat_art: Node3D
var terrain_editor: Node3D
var audio_park: Node
var art_button: Button
var audio_button: Button
var population: RefCounted
var ecology: RefCounted
var cash := 160
var ledger := [0,0,0,0]
var hunger := [28.0,72.0]
var eating := [0.0,0.0]
var actions := ["休息","休息"]
var site := -1
var preview := -1
var stock := 0
var visitors: Array = []
var elapsed := 0.0
var arrival := 0.0
var autosave := 0.0
var selected := -1
var inspecting:=false
var clock := preload("res://ParkClock.gd").new()
var camera_control: RefCounted
var gesture := preload("res://ParkInput.gd").new()
var refresh_timer := 0.0
var speed_buttons: Array[Button] = []
var stats := Label.new()
var shadow_button: Button
var view_button: Button
var debug_stats := Label.new()
var save_path := SAVE
var save_error := false
var banner := Label.new()
var summary := Label.new()
var buttons := GridContainer.new()
var hud_values:Array[Label]=[]
var ui := Control.new()
var ux:Node
var minimap:PanelContainer
var ui_touches:Dictionary={}
var info := "選擇食槽位置，讓水豚靠近觀景步道。"
var account := false
var economy: RefCounted
var price_kind := "ticket"
var report_index := 0
var construction := preload("res://ParkConstruction.gd").new()
var construction_view: Node3D
var entrance:RefCounted
var entrance_saved:Variant=[]
var landscape:Node3D
var habitats := preload("res://ParkHabitatMap.gd").new(construction)
var relocated := [false,false]
var welfare := preload("res://ParkWelfare.gd").new()
var brains := [preload("res://ParkAnimalBrain.gd").new(0),preload("res://ParkAnimalBrain.gd").new(1)]
var facility_mode := false
var pending_facility:=""
var staff: Node3D
var staff_mode := false
var guests: Node3D
var guest_mode := false
var guest_build := ""
var guest_preview:Variant=null
var guest_selected := -1
var guest_facility_selected: Variant=null
var staff_selected := 0
const STAFF_STATES := {"idle":"待命","to_prep":"前往備料室","prep":"準備飼料","to_job":"前往工作","work":"執行工作","to_rest":"前往休息室","to_unload":"退回庫存","rest":"休息","unpaid":"欠薪停工","tired":"體力不足","blocked":"道路未連接"}
var welfare_panel := PanelContainer.new()
var welfare_name := Label.new()
var welfare_warning := Label.new()
var welfare_labels: Array[Label] = []
var welfare_bars: Array[ProgressBar] = []
var welfare_next: Button
var park_alert := Button.new()
const WELFARE_LABELS := ["飽足","水分","體力","健康","舒適","空間","社交"]
var habitat_food: Dictionary = {}
var habitat_meat: Dictionary = {}
var habitat_eucalyptus:Dictionary={}
var specialist_food:Dictionary={"bamboo":{},"fruit":{},"primate":{},"fish":{},"aquatic":{},"seed":{},"insect":{},"algae":{},"seagrass":{},"plankton":{},"rodent":{}}
const FOOD_LABELS={"plant":"草料","meat":"肉類","eucalyptus":"桉葉","bamboo":"竹葉","fruit":"新鮮蔬果","primate":"靈長混合飼料","fish":"魚類飼料","aquatic":"水生無脊椎飼料","seed":"種子飼料","insect":"昆蟲飼料","algae":"藻類","seagrass":"海草","plankton":"浮游生物","rodent":"囓齒類獵物配方"}
const GAME_VERSION="2.0.0"
var climate:Node3D
const SAVE_SLOTS=preload("res://ParkSaveSlots.gd")
static var session_slot:Dictionary={}
var slot_mode:=""
var slot_name:=""
var preview_session:=false
var photo_mode:=false
var photo_exit:Button
var distant_anim:Dictionary={}
var animation_budgeter:=preload("res://ParkVisualBudget.gd").new()
var builder:Node
var advanced_build:Node3D
var transport:Node3D
var capacity:RefCounted
var tick_groups:Dictionary={}
var tick_waste:Dictionary={}
var tick_grouping:=false
var tick_all_safe:=true
var expansion:Node
var performance_mode:Node
var aquarium:Node3D
var rainforest:Node3D
var wetland:Node3D
var aviary:Node3D
var arboreal:RefCounted
var market: Node

var habitat_mode := false
var habitat_animal := 0
var habitat_target: Variant = null
var habitat_starter := false
const BUILD_CATALOG=preload("res://ParkBuildCatalog.gd")
var build_style:="legacy"
var build_theme:="forest"
var build_replace:=false
var guest_page:=0
var build_mode := ""
var build_anchor := Vector2i.ZERO
var build_anchored := false
var build_end_selected := false
var build_plan: Dictionary = {}
var confirm_build: Button
var watching: bool:
	get: return camera_control.watching
var subject: int:
	get: return camera_control.subject
	set(value): camera_control.subject = value


var loading_cover:CanvasLayer

func _ready():
	get_viewport().size_changed.connect(gesture.resize)
	challenge=preload("res://ParkChallenge.gd").new(self)
	add_child(challenge)
	if save_path==SAVE and not session_slot.is_empty():
		var slot:=session_slot.duplicate()
		session_slot.clear()
		slot_mode=slot.get("mode","career")
		slot_name=slot.get("name","園區")
		preview_session=slot.get("preview",false)
		save_path=slot.get("path",SAVE)
		sandbox=slot_mode=="sandbox"
		if sandbox:cash=100000
		if challenge.SCENARIOS.has(slot_mode):
			challenge.id=slot_mode
			cash=challenge.SCENARIOS[slot_mode].cash
		elif challenge.CAREER.owns(slot_mode):
			challenge.id=slot_mode
			cash=challenge.CAREER.STORIES[slot_mode].cash
	elif save_path==SAVE and challenge.SCENARIOS.has(session_challenge):
		challenge.id=session_challenge
		save_path=challenge.path(session_challenge)
		cash=challenge.SCENARIOS[session_challenge].cash
	elif save_path==SAVE and session_sandbox:
		save_path=SANDBOX_SAVE
		sandbox=true
		cash=100000
	if not slot_mode.is_empty() and DisplayServer.get_name()!="headless":
		set_meta("loading",true)
		process_mode=Node.PROCESS_MODE_DISABLED
		hide()
		loading_cover=preload("res://ParkLoading.gd").new()
		add_child(loading_cover)
		await loading_cover.stage("準備棲地",15)
	capacity=preload("res://ParkCapacity.gd").new(self)
	super()
	population=preload("res://ParkPopulation.gd").new(self)
	for i in animals.size():
		population.apply_traits(i)
	camera_control = preload("res://ParkCamera.gd").new(camera, PARK_BOUNDS)
	camera_control.terrain=construction
	construction_view = preload("res://ParkConstructionView.gd").new(construction)
	add_child(construction_view)
	staff = preload("res://ParkStaff.gd").new(self)
	add_child(staff)
	crisis=preload("res://ParkCrisis.gd").new()
	crisis.park=self
	add_child(crisis)
	guests = preload("res://ParkGuests.gd").new(self)
	add_child(guests)
	economy=preload("res://ParkEconomy.gd").new(self)
	economy.start()
	market=preload("res://ParkMarket.gd").new()
	market.park=self
	add_child(market)
	research=preload("res://ParkResearch.gd").new()
	research.park=self
	add_child(research)
	habitat_art=preload("res://ParkHabitatArt.gd").new()
	habitat_art.park=self
	add_child(habitat_art)
	terrain_editor=preload("res://ParkTerrain.gd").new(self)
	add_child(terrain_editor)
	wetland=preload("res://ParkWetland.gd").new(self)
	add_child(wetland)
	audio_park=preload("res://ParkAudio.gd").new()
	add_child(audio_park)
	guide=preload("res://ParkGuide.gd").new()
	guide.park=self
	guide.tutorial=preload("res://ParkTutorial.gd").new(self)
	add_child(guide)
	ecology=preload("res://ParkEcology.gd").new(self)
	arboreal=preload("res://ParkArboreal.gd").new(self)
	aviary=preload("res://ParkAviary.gd").new(self)
	add_child(aviary)
	aquarium=preload("res://ParkAquarium.gd").new(self)
	add_child(aquarium)
	rainforest=preload("res://ParkRainforest.gd").new(self)
	add_child(rainforest)
	climate=preload("res://ParkClimate.gd").new(self)
	add_child(climate)
	progress=preload("res://ParkProgress.gd").new(self)
	add_child(progress)
	var first_game:=(save_path==SAVE or slot_mode=="career") and not preview_session and not FileAccess.file_exists(save_path)
	entrance=preload("res://ParkEntrance.gd").new(self)
	advanced_build=preload("res://ParkAdvancedBuild.gd").new(self)
	add_child(advanced_build)
	transport=preload("res://ParkTransport.gd").new(self)
	add_child(transport)
	if loading_cover:await loading_cover.stage("讀取園區",29)
	restore()
	apply_park_bounds()
	entrance.migrate(entrance_saved)
	if loading_cover:await loading_cover.stage("整理地形",44)
	landscape=preload("res://ParkLandscape.gd").new(self)
	add_child(landscape)
	staff.draw_buildings()
	guests.draw_facilities()
	crisis.draw_clinic()
	research.draw_buildings()
	if first_game:
		guide.tutorial.start(true)
		if slot_mode=="career":
			guide.tutorial.opening={"version":1}
			welfare.individuals[0].water=46.
			welfare.individuals[1].energy=42.
		climate.set_enabled(true)
	terrain_editor.rebuild()
	construction_view.rebuild()
	if is_instance_valid(advanced_build):advanced_build.rebuild()
	construction_view.show_food(habitat_food,habitat_meat)
	construction_view.show_facilities(welfare.facilities)
	# The original pond already supplies water; add a visible resting bed.
	var starter_bed:=MeshInstance3D.new()
	starter_bed.name="StarterBedding"
	starter_bed.mesh=construction_view.rest_group.multimesh.mesh
	starter_bed.position=Vector3(-3.2,.065,-.8)
	starter_bed.scale=Vector3(1.25,.13,1.15)
	add_child(starter_bed)
	if site >= 0:
		info = "補料後觀察水豚。"
	if loading_cover:await loading_cover.stage("整理手記",58)
	await build_ui()
	expansion=preload("res://ParkExpansion.gd").new(self)
	add_child(expansion)
	expansion.build_ui()
	performance_mode=preload("res://ParkPerformance.gd").new(self)
	add_child(performance_mode)
	performance_mode.build_ui()
	set_view(false)
	if save_path in [SAVE,SANDBOX_SAVE] or not slot_mode.is_empty() or not challenge.id.is_empty():
		# New career parks start with the pond in frame. Lessons never move the camera.
		if first_game and slot_mode=="career":
			camera_control.overview_size=23.0 if get_viewport().get_visible_rect().size.aspect()<1.0 else 16.0
			camera_control.apply_overview()
		elif entrance.start==entrance.EDGE:
			camera_control.center=Vector3(-26,0,4.2)
			camera_control.overview_size=45.0
			camera_control.apply_overview()
	sync_bowl()
	draw_buttons()
	refresh()
	if first_game:
		guide.open_help()
		persist()
	elif not challenge.is_story() and not slot_mode.is_empty() and not preview_session and not FileAccess.file_exists(save_path):
		persist()
	if preview_session:
		set_speed(0)
		guide.open_encyclopedia.call_deferred()
	if loading_cover:await loading_cover.stage("準備建造工具",91)
	builder=preload("res://ParkBuildTools.gd").new(self)
	add_child(builder)
	builder.setup()
	advanced_build.setup()
	transport.setup()
	install_photo()
	if challenge.is_story() and not FileAccess.file_exists(save_path):
		challenge.career.seed()
		if challenge.career.ready:persist()
		refresh()
	elif challenge.is_story() and challenge.career.ready and challenge.medal>0:
		challenge.career.record_best()

	if loading_cover:
		show()
		loading_cover.hide()
		loading_cover.queue_free()
		loading_cover=null
		remove_meta("loading")
		process_mode=Node.PROCESS_MODE_INHERIT

func build_ui():
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var theme:=preload("res://ParkTheme.gd").create_theme()
	ux=preload("res://ParkUI.gd").new(self)
	add_child(ux)
	ui.theme = theme
	var top := PanelContainer.new()
	ui.add_child(top)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 8
	top.offset_right = -8
	top.offset_top = 8
	top.offset_bottom = 8
	var lines := VBoxContainer.new()
	top.add_child(lines)
	var header := BoxContainer.new()
	ux.hud_header=header
	lines.add_child(header)
	summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summary.add_theme_color_override("font_color",Color("e9d7a3"))
	summary.add_theme_font_size_override("font_size",17)
	summary.hide()
	header.add_child(summary)
	var hud:=HFlowContainer.new()
	hud.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	hud.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	header.add_child(hud)
	for pair in [["現金","manage"],["飼料","habitat"],["遊客","guest"],["動物","animal"]]:
		var chip:=HBoxContainer.new()
		var pic:=TextureRect.new()
		pic.texture=ux.icon(pair[1])
		pic.custom_minimum_size=Vector2(20,20)
		pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		chip.add_child(pic)
		var value:=Label.new()
		value.text=pair[0]+" 0"
		chip.add_child(value)
		hud.add_child(chip)
		hud_values.append(value)
	var clock_row:=HBoxContainer.new()
	header.add_child(clock_row)
	clock_row.add_child(stats)
	park_alert.add_theme_color_override("font_color",Color("ffcd84"))
	clock_row.add_child(park_alert)
	park_alert.flat=true
	park_alert.add_theme_font_size_override("font_size",14)
	park_alert.custom_minimum_size=Vector2(48,44)
	park_alert.pressed.connect(func():guide.care.open_top())
	summary.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	banner.add_theme_font_size_override("font_size",15)
	banner.add_theme_color_override("font_color",Color("d2e5dc"))
	lines.add_child(banner)
	banner.max_lines_visible=2
	banner.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	var bottom := PanelContainer.new()
	ui.add_child(bottom)
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_left = 8
	bottom.offset_right = -8
	bottom.offset_top = -106
	bottom.offset_bottom = -8
	var controls := VBoxContainer.new()
	bottom.add_child(controls)
	var tools := HBoxContainer.new()
	ux.row_scroll(controls,tools)
	for i in range(4):
		var b := Button.new()
		b.text = ["暫停", "1x", "2x", "3x"][i]
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(48, 44)
		tools.add_child(b)
		speed_buttons.append(b)
		b.pressed.connect(set_speed.bind(i))
	var overview:=Button.new()
	overview.text="全園"
	overview.custom_minimum_size=Vector2(64,44)
	overview.pressed.connect(fit_park)
	var entry_button:=Button.new()
	entry_button.text="入口定位"
	entry_button.custom_minimum_size=Vector2(76,44)
	entry_button.pressed.connect(locate_entrance)
	tools.add_child(entry_button)
	tools.add_child(overview)
	shadow_button=Button.new()
	shadow_button.text="陰影 開" if sun.shadow_enabled else "陰影 關"
	shadow_button.custom_minimum_size=Vector2(80,40)
	shadow_button.pressed.connect(toggle_shadows)
	tools.add_child(shadow_button)
	view_button=Button.new()
	view_button.text="觀景"
	view_button.custom_minimum_size=Vector2(64,44)
	view_button.pressed.connect(show_view)
	tools.add_child(view_button)
	crisis_button=Button.new()
	crisis_button.text="危機"
	crisis_button.custom_minimum_size=Vector2(64,44)
	crisis_button.pressed.connect(crisis.open)
	tools.add_child(crisis_button)
	art_button=Button.new()
	art_button.text="造景"
	art_button.custom_minimum_size=Vector2(64,44)
	art_button.pressed.connect(habitat_art.open)
	tools.add_child(art_button)
	audio_button=Button.new()
	audio_button.text="音效 關"
	audio_button.custom_minimum_size=Vector2(78,40)
	audio_button.pressed.connect(toggle_audio)
	tools.add_child(audio_button)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.free()
	var rotate := Button.new()
	rotate.text = "旋轉"
	rotate.custom_minimum_size = Vector2(64,44)
	rotate.pressed.connect(rotate_camera)
	tools.add_child(rotate)
	var build_scroll:=ScrollContainer.new()
	build_scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	build_scroll.scroll_deadzone=10
	build_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
	build_scroll.custom_minimum_size.y=40
	controls.add_child(build_scroll)
	buttons.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	build_scroll.add_child(buttons)
	buttons.add_theme_constant_override("h_separation", 4)
	buttons.add_theme_constant_override("v_separation", 4)
	debug_stats.visible = OS.is_debug_build() and OS.get_cmdline_user_args().has("--park-debug")
	lines.add_child(debug_stats)
	build_welfare_ui()
	market.build_ui()
	research.build_ui()
	var utilities:=tools
	if loading_cover:await loading_cover.stage("準備百科",70)
	guide.build_ui(utilities)
	progress.build_ui(utilities)
	if loading_cover:await loading_cover.stage("準備管理工具",78)
	management=preload("res://ParkManagement.gd").new(self)
	add_child(management)
	management.build_ui(utilities)
	finance=preload("res://ParkFinance.gd").new(self)
	add_child(finance)
	finance.build_ui()
	challenge.build_ui()
	ux.setup(bottom,controls,tools,build_scroll)
	minimap=PanelContainer.new()
	ui.add_child(minimap)
	minimap.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	minimap.offset_left=-174
	minimap.offset_right=-7
	minimap.offset_top=104
	minimap.offset_bottom=314
	var map_col:=VBoxContainer.new();minimap.add_child(map_col)
	var map_view:=preload("res://ParkMiniMap.gd").new(self);map_col.add_child(map_view)
	var map_tools:=HBoxContainer.new();map_col.add_child(map_tools)
	var map_zoom:=Button.new();map_zoom.text="縮放";map_zoom.custom_minimum_size.y=44;map_tools.add_child(map_zoom);map_zoom.pressed.connect(map_view.zoom_map)
	var map_mode:=Button.new();map_mode.text="地圖";map_mode.custom_minimum_size.y=44;map_tools.add_child(map_mode)
	map_mode.pressed.connect(func():map_view.next_mode();map_mode.text=["地圖","壅塞","福利"][map_view.mode])
	minimap.hide()
	var map_button:=Button.new()
	map_button.text="小地圖"
	map_button.custom_minimum_size=Vector2(80,44)
	ux.settings_row.add_child(map_button)
	map_button.pressed.connect(func():minimap.visible=not minimap.visible)
	set_speed(1)

func build_welfare_ui():
	ui.add_child(welfare_panel)
	welfare_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	welfare_panel.offset_left = -250
	welfare_panel.offset_right = -8
	welfare_panel.offset_top = 72
	welfare_panel.offset_bottom = 72
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation",0)
	var inspector_scroll:=ScrollContainer.new()
	inspector_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	welfare_panel.add_child(inspector_scroll)
	inspector_scroll.add_child(rows)
	rows.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var head := HBoxContainer.new()
	rows.add_child(head)
	welfare_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	welfare_name.clip_text=true
	welfare_name.add_theme_font_size_override("font_size",14)
	head.add_child(welfare_name)
	var book:=Button.new()
	book.text="百科"
	book.custom_minimum_size=Vector2(44,44)
	head.add_child(book)
	book.pressed.connect(func():
		if selected>=0 and selected<animals.size(): guide.open_encyclopedia(population.records[selected].species,selected))
	welfare_next = Button.new()
	welfare_next.text = "切換"
	welfare_next.custom_minimum_size = Vector2(46,44)
	head.add_child(welfare_next)
	welfare_next.pressed.connect(func():
		if not animals.is_empty(): select_animal((selected+1)%animals.size()))
	var close := Button.new()
	close.text = "關閉"
	close.custom_minimum_size = Vector2(46,44)
	head.add_child(close)
	close.pressed.connect(func(): selected = -1; refresh())
	for title in WELFARE_LABELS:
		var line := HBoxContainer.new()
		rows.add_child(line)
		var label := Label.new()
		label.custom_minimum_size.x = 94
		label.add_theme_font_size_override("font_size",12)
		line.add_child(label)
		welfare_labels.append(label)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0,11)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var fill := preload("res://ParkTheme.gd").skin("progress_green_border",4,Color.WHITE,Vector2.ZERO)
		bar.add_theme_stylebox_override("fill",fill)
		line.add_child(bar)
		welfare_bars.append(bar)
	welfare_warning.add_theme_font_size_override("font_size",12)
	welfare_warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rows.add_child(welfare_warning)
	welfare_panel.hide()

func animal_name(i: int) -> String:
	return population.records[i].name if i>=0 and i<population.records.size() else "無動物"

func starter_birth_slot(i: int) -> Vector3:
	i=posmod(i,14)
	return Vector3(-2+i%5*1.1,0,-1.4+float(i/5)*1.0) if i>=2 else Vector3(-2+i*2,0,0)

func birth_position(i: int) -> Vector3:
	var origin: Vector3=animals[i].position
	if aquarium!=null and preload("res://ParkSpecies.gd").MARINE.has(population.records[i].species):return aquarium.safe_position(population.records[i].species,habitats.region_at(construction.cell(origin)))
	if relocated[i] and construction.wet_cells.has(construction.cell(origin)):
		var id:int=habitats.region_at(construction.cell(origin))
		if habitats.usable(id):origin=cell_slot(i,habitats.regions[id].entries[0])
	var best:=origin
	var distance: float=-1
	for offset in [Vector3(0.8,0,0),Vector3(-0.8,0,0),Vector3(0,0,0.8),Vector3(0,0,-0.8)]:
		var pos: Vector3=origin+offset
		if not safe_step(i,origin,pos):
			continue
		var nearest:=INF
		for j in animals.size():
			if same_habitat(i,j):
				nearest=minf(nearest,pos.distance_to(animals[j].position))
		if nearest>distance:
			best=pos
			distance=nearest
	return best

func append_individual(record: Dictionary,pos: Vector3,home: bool):
	var id: int=record.id
	spawn_body(construction.grounded(pos),lerpf(0.8,1.12,record.genes.size),record.species)
	animals[-1].set_meta("population_uid",id)
	hunger.append(85.0)
	eating.append(0.0)
	actions.append("休息")
	relocated.append(home)
	brains.append(preload("res://ParkAnimalBrain.gd").new(id-1))
	welfare.individuals.append(welfare.DEFAULT.duplicate())
	population.apply_traits(animals.size()-1)
	if aquarium!=null and home and preload("res://ParkSpecies.gd").MARINE.has(record.species):aquarium.place_animal(animals.size()-1,habitats.region_at(construction.cell(pos)))
	players[-1].speed_scale=0.0 if clock.suspended else float(clock.speed)

func remove_individual(i: int):
	if aquarium!=null:aquarium.release(int(animals[i].get_meta("population_uid",-1)))
	if aviary!=null:aviary.release(int(animals[i].get_meta("population_uid",-1)))
	if wetland!=null:wetland.release(int(animals[i].get_meta("population_uid",-1)))
	if arboreal!=null:arboreal.release(int(animals[i].get_meta("population_uid",-1)))
	animals[i].queue_free()
	for list in [animals,players,hunger,eating,actions,relocated,brains,welfare.individuals]:
		list.remove_at(i)
	for b in brains:
		b.reset()
	if selected==i:
		selected=-1
	elif selected>i:
		selected-=1
	if subject==i:
		subject=0
	elif subject>i:
		subject-=1
	if habitat_animal>i:
		habitat_animal-=1
	habitat_animal=clampi(habitat_animal,0,maxi(0,animals.size()-1))
	if animals.is_empty():
		set_view(false)
	population_changed()

func population_changed():
	if aquarium!=null:aquarium.reconcile()
	if rainforest!=null:rainforest.reconcile()
	if ecology!=null: ecology.invalidate()
	guests.refresh_views()
	draw_buttons()
	refresh()

func recover_population():
	# Temporary recovery option until the full species market.
	if animals.size()>=2 or cash<45 or population.pending_count()>=capacity.animal_limit():
		info="引入水豚需要 45 元。"
		refresh()
		return
	cash-=45
	economy.acquisitions+=45
	var sex: String="F" if animals.is_empty() or population.records[0].sex=="M" else "M"
	var r: Dictionary=population.founder(population.next_id,"水豚 %d"%population.next_id,sex,2.0,0.5)
	population.next_id+=1
	population.records.append(r)
	append_individual(r,starter_birth_slot(animals.size()),false)
	population.last_event="已引入水豚"
	population_changed()
	persist()

func select_animal(i: int):
	if i>=0 and i<animals.size() and population.records[i].species=="capybara": guide.tutorial.inspected=true
	if i<0 or i>=animals.size():
		return
	var changed: bool=subject!=i
	selected = i
	subject = i
	if guide.first and guide.first.active() and guide.step==2 and guide.first.fed() and not relocated[i]:guide.first.d.exam=true
	if watching and changed: frame_subject()
	account = false
	refresh()
	if is_instance_valid(guide) and welfare_panel.visible:guide.learning_event("welfare","福利個體："+animal_name(i))

func button(title: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = title
	b.custom_minimum_size = Vector2(64, 40)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(b)
	b.pressed.connect(action)
	if is_instance_valid(ux):ux.decorate(b,title)
	return b

func toggle_audio():
	audio_button.text="音效 開" if audio_park.toggle() else "音效 關"

func draw_buttons():
	if is_instance_valid(ux):ux.sync.call_deferred()
	for child in buttons.get_children():
		buttons.remove_child(child)
		child.queue_free()
	confirm_build = null
	if is_instance_valid(view_button):
		view_button.disabled=habitat_art.active or crisis.active or research.active or market.active or account or guest_mode or staff_mode or habitat_mode or not build_mode.is_empty()
		crisis_button.disabled=view_button.disabled
		art_button.disabled=view_button.disabled
	if habitat_art.active:
		habitat_art.buttons()
		return
	if crisis.active:
		crisis.buttons()
		return
	if research.active:
		research.buttons()
		return
	if market.active:
		market.buttons()
		return
	if account:
		for kind in ["ticket","food","drink"]:
			button("%s %d" % [economy.LABEL[kind],economy.price(kind)],select_price.bind(kind)).disabled=price_kind==kind
		button("−1",adjust_price.bind(-1)).disabled=economy.price(price_kind)==0
		button("+1",adjust_price.bind(1)).disabled=economy.price(price_kind)==economy.MAX_PRICE[price_kind]
		button("報表",cycle_report)
		button("返回",show_book)
		return
	if guest_mode:
		for kind in (["food","drink","toilet","bench","bin"] if guest_page==0 else ["restaurant","souvenir","pavilion","education"]):
			button("%s −%d" % [guests.LABEL[kind],guests.COST[kind]],select_guest_tool.bind(kind)).disabled = guest_build==kind
		button("更多設施",func(): guest_page=1-guest_page; draw_buttons())
		button(BUILD_CATALOG.THEMES[guests.build_theme],func(): var keys:=BUILD_CATALOG.THEMES.keys(); guests.build_theme=keys[(keys.find(guests.build_theme)+1)%keys.size()]; draw_buttons())
		button("觀景台 −%d" % guests.PLATFORM_COST,select_guest_tool.bind("platform")).disabled=guest_build=="platform"
		if not guest_build.is_empty():
			button("確認 %d"%guests.COST.get(guest_build,guests.PLATFORM_COST if guest_build=="platform" else 0),confirm_guest).disabled=not guest_preview_valid()
			button("取消",select_guest_tool.bind(""))
		button("拆除",select_guest_tool.bind("remove")).disabled=guest_build=="remove"
		button("查看",select_guest_tool.bind("")).disabled=guest_build.is_empty()
		button("返回",exit_guests)
		return
	if staff_mode:
		button("聘僱飼養員 −30",hire_staff)
		button("聘清潔員 −22",hire_staff.bind("cleaner"))
		for role in ["vet","mechanic"]:
			button("聘%s −%d"%[staff.ROLES[role].label,staff.ROLES[role].hire],hire_staff.bind(role))
		button("派工管理",open_management_tab.bind(4))
		button("解僱",dismiss_staff).disabled = staff.workers.is_empty()
		button("切換",cycle_staff).disabled = staff.workers.size()<2
		button("備料室 −45" if not staff.prep_built else "備料室已建",build_staff_room.bind("prep")).disabled = staff.prep_built
		button("休息室 −30" if not staff.rest_built else "休息室已建",build_staff_room.bind("rest")).disabled = staff.rest_built
		button("維修站 −60" if not staff.maintenance_built else "維修站已建",build_staff_room.bind("maintenance")).disabled=staff.maintenance_built
		button("清潔站 −45" if not staff.cleaning_built else "清潔站已建",build_staff_room.bind("cleaning")).disabled=staff.cleaning_built
		button("全園",assign_staff.bind(null)).disabled = staff.workers.is_empty()
		button("返回",exit_staff)
		return
	if habitat_mode:
		if facility_mode:
			if not pending_facility.is_empty():
				button("確認 −%d"%facility_cost(pending_facility),confirm_facility).disabled=not facility_valid(pending_facility)
				button("取消",preview_facility.bind(""))
				return
			button("水槽 −24",preview_facility.bind("water")).disabled = not facility_valid("water")
			button("休息區 −20",preview_facility.bind("rest")).disabled = not facility_valid("rest")
			button("大水槽 −48",preview_facility.bind("large_water")).disabled=not facility_valid("large_water")
			button("大食槽 −40",preview_facility.bind("food")).disabled=not facility_valid("food")
			button("補水",refill_water).disabled = welfare.facilities.get(habitat_target)!="water" or not staff.serviceable(habitat_target) or staff.water_stock.get(habitat_target,welfare.water_capacity(habitat_target))>=welfare.water_capacity(habitat_target)
			button("移除設施",remove_facility).disabled = not welfare.facilities.has(habitat_target)
			button("返回棲地",toggle_facilities)
			return
		button("水族館",open_aquarium)
		button("雨林館",open_rainforest)
		button("上一隻",cycle_habitat_animal.bind(-1)).disabled = animals.size()<2
		button("下一隻",cycle_habitat_animal.bind(1)).disabled = animals.size()<2
		button("原棲地",select_starter)
		button("轉移",transfer_animal).disabled = not destination_valid() or animals.is_empty()
		button("補草 −12",feed_habitat.bind("plant")).disabled = not destination_valid() or habitat_starter
		button("補肉 −18",feed_habitat.bind("meat")).disabled = not destination_valid() or habitat_starter
		button("補桉葉 −20",feed_habitat.bind("eucalyptus")).disabled=not destination_valid() or habitat_starter or (arboreal.rack(destination_id())==null if destination_valid() and not habitat_starter else true)
		for kind in specialist_food:
			button("補"+FOOD_LABELS[kind]+" −"+str(feed_cost(kind)),feed_habitat.bind(kind)).disabled=not destination_valid() or habitat_starter
		button("設施",toggle_facilities).disabled = not destination_valid() or habitat_starter
		button("返回",exit_habitat)
		return
	if not build_mode.is_empty():
		button("水族館",open_aquarium)
		button("雨林館",open_rainforest)
		if is_instance_valid(builder):button("建造工具箱",builder.open)
		if is_instance_valid(advanced_build):button("自由建造",advanced_build.open)
		if is_instance_valid(transport):button("交通運輸",transport.open)
		if build_mode in ["path","fence"]:
			var table:Dictionary=BUILD_CATALOG.ROADS if build_mode=="path" else BUILD_CATALOG.FENCES
			for style in table:
				var card:=button("%s −%d"%[table[style][0],table[style][1]],choose_build_style.bind(style))
				card.disabled=style==build_style
				ux.style_card(card,build_mode,style)
				card.tooltip_text="每格價格" if build_mode=="path" else "安全 %d｜透視 %d%%"%[table[style][3],roundi(table[style][4]*100)]
			button(table[build_style][0],cycle_build_style).set_meta("build_option",true)
			button(BUILD_CATALOG.THEMES[build_theme],cycle_build_theme).set_meta("build_option",true)
			button("升級" if build_replace else "新建",toggle_build_replace).set_meta("build_option",true)
		confirm_build = button("確認 %d" % int(build_plan.get("price",0)), apply_construction)
		confirm_build.disabled = not build_plan.get("valid",false) or cash < build_plan.get("price",0)
		button("取消", cancel_construction)
		button("返回", exit_construction)
		return
	if site < 0:
		if preview < 0:
			button("近側食槽 −60",choose.bind(0))
			button("遠側食槽 −60",choose.bind(1))
		else:
			button("確認 −60",build)
			button("取消",choose.bind(-1))
	else:
		button("補料 −12",feed).tooltip_text="原區草料，每次 3 份"
	button("道路圍欄",ux.open_category.bind("build"))
	button("棲地",ux.open_category.bind("habitat"))
	button("造景",ux.open_category.bind("scenery"))
	button("遊客服務",ux.open_category.bind("guest"))
	button("自由建造",advanced_build.open)
	button("交通運輸",transport.open)
	button("市場",market.open)
	button("研究",research.open)
	if not animals.is_empty():
		button("查看個體",select_animal.bind(0))
		button("獸醫",crisis.open)
	button("繁殖",open_management_tab.bind(5))
	button("族群",open_management_tab.bind(6))
	button("帳本",show_book)
	button("財務管理",func(): finance.open())
	button("百科",func(): guide.open_encyclopedia())
	button("管理中心",func(): management.open())
	button("目標",func(): progress.open())
	button("園長生涯" if challenge.is_story() else "挑戰模式",challenge.open)
	button("回到全園" if watching else "近看動物",toggle_view).disabled=animals.is_empty()

func open_management_tab(tab:int):
	management.open()
	management.choose_tab(tab)

func enter_guests():
	if watching:
		set_view(false)
	selected=-1
	account=false
	guest_mode=true
	guest_build=""
	guest_selected=-1
	guest_facility_selected=null
	draw_buttons()
	refresh()

func exit_guests():
	guest_preview=null
	construction_view.highlight_habitat([])
	guest_mode=false
	guest_selected=-1
	guest_facility_selected=null
	guest_build=""
	info="已返回園區。"
	draw_buttons()
	refresh()

func select_guest_tool(kind: String):
	guest_preview=null
	construction_view.highlight_habitat([])
	guest_build=kind
	guest_selected=-1
	guest_facility_selected=null
	info="%s −%d｜點選步道旁空地，再確認。"%[guests.LABEL[kind],guests.COST[kind]] if guests.COST.has(kind) else ("點選遊客服務設施拆除，不退費。" if kind=="remove" else "點選遊客查看個人需求。")
	if kind=="platform": info="點選棲地旁的連通觀景步道（含起始觀景點）。"
	draw_buttons()
	refresh()

func guest_preview_valid()->bool:
	if not guest_preview is Vector2i:return false
	var c:Vector2i=guest_preview
	if guest_build=="remove":return guests.facilities.has(c) or guests.platforms.has(c)
	if guest_build=="platform":return not guests.platforms.has(c) and guests.platforms.size()<guests.PLATFORM_LIMIT and cash>=guests.PLATFORM_COST and guests.valid_platform(c) and economy.allows("build",guests.PLATFORM_COST)
	if guest_build in ["food","drink","restaurant","souvenir"] and not economy.allows("build",guests.COST.get(guest_build,0)):return false
	return guests.COST.has(guest_build) and cash>=guests.COST.get(guest_build,0) and not guests.facilities.has(c) and guests.valid_site(c) and (guest_build!="bin" or guests.facilities.values().count("bin")<24)

func preview_guest(p:Vector2):
	guest_preview=construction.cell(camera_control.project_ground(p))
	construction_view.highlight_habitat([guest_preview])
	info="已選位置，請確認施工。" if guest_preview_valid() else "不可施工：請檢查空地、道路、容量、資金與選擇性建設預算。"
	draw_buttons()
	refresh()

func confirm_guest():
	if not guest_preview_valid():return
	var c:Vector2i=guest_preview
	guest_preview=null
	commit_guest_at(c)
	construction_view.highlight_habitat([])
	draw_buttons()
	refresh()

func commit_guest_at(c:Vector2i):
	var success:bool=guests.remove(c) if guest_build=="remove" else guests.build(c,guest_build)
	info="已完成。" if success else "無法施工：請檢查空地、步道與資金。"
	if success:persist()

func guest_tap(p: Vector2):
	if guest_build.is_empty():
		guest_facility_selected=null
		var c: Vector2i=construction.cell(camera_control.project_ground(p))
		if guests.facilities.has(c) or guests.platforms.has(c):
			guest_facility_selected=c
			guest_selected=-1
			refresh()
			return
		var best:=34.0
		guest_selected=-1
		for g in visitors:
			var distance:=camera.unproject_position(g.node.position+Vector3.UP*0.7).distance_to(p)
			if distance<best:
				best=distance
				guest_selected=g.id
	else:
		var c: Vector2i=construction.cell(camera_control.project_ground(p))
		commit_guest_at(c)
	refresh()

func guest_details() -> String:
	var head: String="遊客 %d｜滿意 %d%%｜吸引 %d%%｜商店 +%d｜擁擠 %d" % [visitors.size(),roundi(guests.rating),roundi(guests.attraction),guests.shop_income,guests.occupancy.values().filter(func(n): return n>3).size()]
	head+="｜排隊 %d" % guests.queue_total()
	if guest_facility_selected!=null:
		var c: Vector2i=guest_facility_selected
		if guests.facilities.has(c):
			var kind: String=guests.facilities[c]
			if kind=="bin": return head+"\n垃圾桶 %d/6"%int(staff.bin_load.get(c,0))
			if kind=="education": return head+"\n"+guests.lesson_text(c)+"｜"+("活動開放" if guests.lesson_available(c) else "等待下一場")+"｜管理設定物種"
			return head+"\n%s｜現場 %d 人｜同時服務 %d 人" % [guests.LABEL[kind],guests.queue_count(c),guests.SERVICE_CAPACITY[kind]]
		if guests.platforms.has(c):
			return head+"\n觀景台｜視野 6m｜位置 %s" % str(c)
	for g in visitors:
		if g.id==guest_selected:
			return head+"\n%s #%d 飽足 %d 水分 %d 如廁 %d 體力 %d｜預算 %d｜滿意 %d%%" % [guests.preference(g),g.id,roundi(g.needs[0]),roundi(g.needs[1]),roundi(g.needs[2]),roundi(g.needs[3]),g.budget,roundi(g.satisfaction)]
	if not guest_build.is_empty():
		return head+"\n"+info
	return head+"｜點選遊客查看需求，或建造服務設施。"

func enter_staff():
	if watching:
		set_view(false)
	selected=-1
	account=false
	staff_mode=true
	staff_selected=clampi(staff_selected,0,maxi(0,staff.workers.size()-1))
	info="點選棲地指定工作區域，或選全園。"
	draw_buttons()
	refresh()

func exit_staff():
	staff_mode=false
	construction_view.highlight_habitat([])
	info="已返回園區。"
	draw_buttons()
	refresh()

func hire_staff(role:String="keeper"):
	if staff.hire(role):
		staff_selected=staff.workers.size()-1
		info="已聘僱"+str(staff.ROLES[role].label)+"。"
		persist()
	else:
		info="員工已達上限，請擴建。" if staff.workers.size()>=capacity.staff_limit() else "聘用還差 %d 元。"%(staff.ROLES[role].hire-cash)
	draw_buttons()
	refresh()

func dismiss_staff():
	if staff.dismiss(staff_selected):
		staff_selected=clampi(staff_selected,0,maxi(0,staff.workers.size()-1))
		info="已解僱員工。"
		persist()
	else:
		info="獸醫正在診療，請稍後再解僱。" if staff_selected>=0 and staff_selected<staff.workers.size() and staff.workers[staff_selected].node.has_meta("patient") else "無員工或欠薪尚未結清。"
	draw_buttons()
	refresh()

func cycle_staff():
	if not staff.workers.is_empty():
		staff_selected=(staff_selected+1)%staff.workers.size()
		info="已切換員工。"
		refresh()

func build_staff_room(kind: String):
	if staff.build(kind):
		info="員工設施已建造於原園區步道旁。"
		persist()
	else:
		info="資金不足或設施已建造。"
	draw_buttons()
	refresh()

func assign_staff(zone: Variant):
	if staff.workers.is_empty():
		info="請先聘僱飼養員。"
	else:
		var w: Dictionary=staff.workers[staff_selected]
		w.zone=zone
		staff.release(w)
		staff.update_gate_access()
		info="已設定工作區域。"
		persist()
	refresh()

func select_staff_zone(p: Vector3):
	if absf(p.x)<6.0 and absf(p.z)<3.3:
		assign_staff("starter")
		construction_view.highlight_habitat([])
		return
	var c: Vector2i=construction.cell(p)
	var id:=habitats.region_at(c)
	if staff.road(c):
		assign_staff("public")
	elif habitats.usable(id):
		assign_staff(c)
		construction_view.highlight_habitat(habitats.regions[id].cells)
	else:
		info="請點選有效的棲地。"
		refresh()

func staff_details() -> String:
	if staff.workers.is_empty():
		return "員工 0｜聘僱 30，薪資每分鐘 12｜"+info
	var w: Dictionary=staff.workers[staff_selected]
	var zone: String="全園" if w.zone==null else "原棲地" if w.zone is String and w.zone=="starter" else "公共步道" if w.zone is String and w.zone=="public" else "棲地 %d"%(habitats.region_at(w.zone)+1) if habitats.usable(habitats.region_at(w.zone)) else "區域失效"
	var task: String=staff.JOB_LABEL.get(w.job.get("kind",""),"")
	if w.node.has_meta("patient"):task=" · "+crisis.phase(population.index_of(w.node.get_meta("patient")))
	return str(staff.ROLES[w.role].label)+" #%d（%d/%d）｜%s%s｜體力 %d｜%s｜欠薪 %d｜%s"%[w.id,staff_selected+1,staff.workers.size(),STAFF_STATES.get(w.state,"待命"),task,roundi(w.energy),zone,w.debt,info]

func enter_construction():
	if watching:
		set_view(false)
	# Discard an unpurchased legacy feeder preview, not a purchased feeder.
	if site < 0:
		preview = -1
		sync_bowl()
	marker.hide()
	selected = -1
	account = false
	construction_view.show_grid(true)
	select_build_mode("path")

func select_build_mode(mode: String):
	ux.build_more=false
	build_mode = mode
	build_style="legacy"
	build_replace=false
	cancel_construction()

func choose_build_style(style:String):
	build_style=style
	cancel_construction()

func cycle_build_style():
	var keys:Array=(BUILD_CATALOG.ROADS if build_mode=="path" else BUILD_CATALOG.FENCES).keys()
	build_style=keys[(keys.find(build_style)+1)%keys.size()]
	cancel_construction()

func cycle_build_theme():
	var keys:=BUILD_CATALOG.THEMES.keys()
	build_theme=keys[(keys.find(build_theme)+1)%keys.size()]
	cancel_construction()

func toggle_build_replace():
	build_replace=not build_replace
	cancel_construction()

func cancel_construction():
	build_anchored = false
	build_end_selected = false
	build_plan = {}
	construction_view.clear_preview()
	match build_mode:
		"path": info = "%s 每格 %d 元。選擇起點及終點。"%[BUILD_CATALOG.ROADS[build_style][0],BUILD_CATALOG.ROADS[build_style][1]]
		"fence": info = "%s 每段 %d 元。選擇起點及終點。"%[BUILD_CATALOG.FENCES[build_style][0],BUILD_CATALOG.FENCES[build_style][1]]
		"gate": info = "大門 8 元。點選已建好的圍欄，確認改建。"
		"remove": info = "點選要拆除的新步道或圍欄，確認後拆除，不退費。"
	draw_buttons()
	refresh()

func exit_construction():
	build_mode = ""
	build_anchored = false
	build_plan = {}
	construction_view.show_grid(false)
	info = "已返回園區。"
	draw_buttons()
	refresh()

func construction_tap(p: Vector3):
	if build_mode == "remove":
		build_plan = construction.demolition_preview(p)
	elif build_mode == "gate":
		build_plan = construction.gate_preview(p)
	else:
		var point: Vector2i = construction.cell(p) if build_mode == "path" else construction.vertex(p)
		if not build_anchored or build_end_selected:
			build_anchor = point
			build_anchored = true
			build_end_selected = false
		else:
			build_end_selected = true
		build_plan = construction.path_preview(build_anchor,point,build_style,build_theme,build_replace) if build_mode == "path" else construction.fence_preview(build_anchor,point,build_style,build_theme,build_replace)
	if build_plan.get("kind","")=="path" and build_plan.items.any(func(c):return habitat_art.items.has(c) or wetland.props.has(c) or aviary.props.has(c) or aquarium.occupied(c) or guests.facilities.has(c) or welfare.facilities.has(c) or staff.logistics.sites.has(c)):
		build_plan.valid=false
		build_plan.reason="路線有設備或造景，請移開或繞道"
	var anchor: Vector3 = construction.cell_world(build_anchor) if build_mode == "path" else construction.vertex_world(build_anchor)
	var price: int = build_plan.get("price",0)
	construction_view.preview(build_plan,anchor,build_anchored,cash >= price)
	if build_mode == "fence" and not build_end_selected:
		info = "已選起點，請選圍欄終點。"
	elif not build_plan.get("valid",false):
		info = str(build_plan.get("reason","請點圍欄邊緣，避開既有大門" if build_mode=="gate" else "請點要拆的路面或圍欄"))
	elif cash < price:
		info = "資金不足：需要 %d 元。" % price
	elif build_mode == "remove":
		info = "確認拆除 1 個設施，不退費。"
	else:
		info = "預覽 %d 格／段，共 %d 元。確認後扣款。" % [build_plan.items.size(),price]
		if build_mode=="gate":
			var adjacent:=construction.adjacent_cells(build_plan.items[0])
			var outside:Variant=null
			for c in adjacent:
				if habitats.region_at(c)<0 and construction.paths.has(c):outside=c
			var hint:="先圍合棲地，門外鋪步道，門內留空"
			if outside!=null and adjacent.any(func(c):return habitats.region_at(c)>=0):
				if staff.route(staff.SPAWN,outside).is_empty():hint="請將門外步道接回員工區"
				elif not guests.reachable.has(outside):hint="員工可達，遊客步道尚未接入口"
				else:hint="員工可達，遊客可走到門外"
			info="大門 %d 元｜"%price+hint
		elif build_mode=="path" and not build_replace:
			var linked:bool=build_plan.items.any(func(c):return [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT].any(func(d):return guests.reachable.has(c+d)))
			if not linked:info="步道 %d 元｜尚未接上入口路網，遊客無法抵達"%price
	draw_buttons()
	refresh()

func apply_construction():
	if crisis.closed():
		info="緊急閉園期間請先修復大門及捕捉動物。"
		refresh()
		return
	if build_plan.get("kind","")=="path" and build_plan.items.any(func(c):return habitat_art.items.has(c) or wetland.props.has(c) or aviary.props.has(c) or aquarium.occupied(c) or guests.facilities.has(c) or welfare.facilities.has(c)):
		return
	var before := construction.snapshot()
	if not construction.commit(build_plan,cash):
		return
	if construction.special_edges.keys().any(func(a):return construction.special_edges[a].any(func(b):return not construction.valid_special(a,b))):
		construction.restore(before);info="先移除進階道路連接";refresh();return
	habitats.rebuild()
	if construction.modules.keys().any(func(c):return habitats.region_at(c)>=0):
		construction.restore(before);habitats.rebuild();info="請先移除裝飾建築";refresh();return
	var extra_room_cost:int=rainforest.topology_cost()
	if extra_room_cost<0 or cash<build_plan.price+extra_room_cost:
		construction.restore(before);habitats.rebuild();info="先移除展示箱／雨林屋頂或準備擴建資金。";refresh();return
	for c in aquarium.tanks:
		if not habitats.usable(habitats.region_at(c)):
			construction.restore(before);habitats.rebuild();info="請先拆除空水族館或轉移動物。";refresh();return
	for g in visitors:
		if g.has("aquarium_tour"):
			construction.restore(before);habitats.rebuild();info="請等待水下遊客離開。";refresh();return
	for c in construction.wet_cells:
		if not wetland.dry_connected(habitats.region_at(c),construction.wet_cells):
			construction.restore(before);habitats.rebuild();info="請先排水，保留安全岸線。";refresh();return
	for i in animals.size():
		if relocated[i] and not habitats.usable(habitats.region_at(construction.cell(animals[i].position))):
			construction.restore(before)
			habitats.rebuild()
			info = "棲地仍有動物，請先轉移，不能破壞圍欄或出入口。"
			refresh()
			return
	for c in welfare.facilities:
		var id := habitats.region_at(c)
		if habitats.usable(id) and habitats.regions[id].entries.has(c):
			construction.restore(before)
			habitats.rebuild()
			info = "出入口不能占用水槽或休息區，請先移除設施。"
			refresh()
			return
	if not population.eggs_safe():
		construction.restore(before)
		habitats.rebuild()
		info="棲地內有蛋，請等待孵化。"
		refresh()
		return
	if not staff.can_rebuild():
		construction.restore(before)
		habitats.rebuild()
		staff.route_cache.clear()
		info="員工仍需通行，不能切斷工作路線。"
		refresh()
		return
	if not guests.can_rebuild():
		construction.restore(before)
		habitats.rebuild()
		staff.route_cache.clear()
		guests.rebuild_network()
		info="遊客或服務設施仍需步道，不能切斷通路。"
		refresh()
		return
	reconcile_habitats()
	staff.reconcile()
	guests.reconcile()
	var cost: int = build_plan.price+extra_room_cost
	if is_instance_valid(builder) and build_mode in ["path","fence"]:builder.used(build_mode+":"+build_style)
	cash -= cost
	ledger[2] += cost
	construction_view.rebuild()
	if is_instance_valid(advanced_build):advanced_build.rebuild()
	construction_view.show_food(habitat_food,habitat_meat)
	construction_view.show_facilities(welfare.facilities)
	persist()
	cancel_construction()
	info = "已完成施工，支出 %d 元。" % cost if cost > 0 else "設施已拆除。"
	refresh()

func reconcile_habitats():
	if aviary!=null:aviary.reconcile()
	if wetland!=null:wetland.clear_animals();wetland.reconcile();wetland.recover()
	if arboreal!=null:arboreal.clear()
	if aquarium!=null:aquarium.reconcile()
	if ecology!=null: ecology.invalidate()
	if is_instance_valid(habitat_art): habitat_art.reconcile()
	for c in welfare.facilities.keys():
		if not habitats.usable(habitats.region_at(c)) or habitats.regions[habitats.region_at(c)].entries.has(c):
			welfare.facilities.erase(c)
			welfare.facility_sizes.erase(c)
	for supply in [habitat_food,habitat_meat,habitat_eucalyptus]+specialist_food.values():
		for c in supply.keys():
			if not habitats.usable(habitats.region_at(c)):
				supply.erase(c)
	for c in habitat_eucalyptus.keys():
		if habitat_art.items.get(c)!="leaf_rack":habitat_eucalyptus.erase(c)
	for i in animals.size():
		brains[i].reset()
		if not relocated[i] or crisis.escaped(i):
			continue
		var c: Vector2i = construction.cell(animals[i].position)
		if not habitats.usable(habitats.region_at(c)):
			relocated[i] = false
			animals[i].position = starter_birth_slot(i)
			eating[i] = 0.0

func enter_habitat():
	if watching:
		set_view(false)
	if site < 0:
		preview = -1
		sync_bowl()
	marker.hide()
	habitat_mode = true
	habitat_animal = selected if selected >= 0 else 0
	selected = -1
	account = false
	habitat_target = null
	habitat_starter = false
	info = "已辨識 %d 個新棲地。選動物，再點選封閉區域。" % habitats.regions.size()
	draw_buttons()
	refresh()

func open_rainforest():
	if habitat_mode:exit_habitat()
	if not build_mode.is_empty():exit_construction()
	habitat_art.open()
	habitat_art.category=12
	habitat_art.page=0
	habitat_art.update()

func open_aquarium():
	if habitat_mode:exit_habitat()
	if not build_mode.is_empty():exit_construction()
	habitat_art.open()
	habitat_art.category=11
	habitat_art.page=0
	habitat_art.update()

func exit_habitat():
	habitat_mode = false
	pending_facility=""
	facility_mode = false
	habitat_target = null
	habitat_starter = false
	construction_view.highlight_habitat([])
	info = "已返回園區。"
	draw_buttons()
	refresh()

func cycle_habitat_animal(delta: int):
	if not animals.is_empty():
		choose_habitat_animal(posmod(habitat_animal+delta,animals.size()))

func choose_habitat_animal(index: int):
	if index<0 or index>=animals.size():
		return
	habitat_animal = index
	habitat_details()

func select_starter():
	habitat_starter = true
	habitat_target = null
	construction_view.highlight_habitat([])
	habitat_details()

func select_habitat(p: Vector3):
	habitat_target = construction.cell(p)
	habitat_starter = absf(p.x) < 6.0 and absf(p.z) < 3.3
	var id := habitats.region_at(habitat_target)
	construction_view.highlight_habitat(habitats.regions[id].cells if id >= 0 and not habitat_starter else [])
	habitat_details()

func destination_id() -> int:
	return habitats.region_at(habitat_target) if habitat_target is Vector2i else -1

func destination_valid() -> bool:
	return habitat_starter or habitats.usable(destination_id())

func habitat_details():
	var id := destination_id()
	if facility_mode:
		var existing: String = welfare.facilities.get(habitat_target,"")
		var description := "水槽" if existing == "water" else "休息區" if existing == "rest" else "大食槽" if existing=="food" else "空位"
		if not existing.is_empty():
			description += "｜設備狀態 %d"%roundi(staff.condition.get(habitat_target,100.0))
			if existing=="water": description += "｜水量 %d"%roundi(staff.water_stock.get(habitat_target,welfare.water_capacity(habitat_target)))
		var issue:=facility_issue()
		if habitat_target is Vector2i:construction_view.highlight_habitat([habitat_target])
		info=description+"｜"+("選設施預覽，確認後扣款" if issue.is_empty() else issue)
		if not pending_facility.is_empty():
			var label:String={"water":"水槽","large_water":"大水槽","food":"大食槽","rest":"休息區"}[pending_facility]
			info="%s %d 元｜"%[label,facility_cost(pending_facility)]+("點地換位置，確認後扣款" if issue.is_empty() else issue)
		draw_buttons()
		refresh()
		return
	if animals.is_empty():
		info="尚無動物，仍可建造及補給棲地。"
		draw_buttons()
		refresh()
		return
	var home := "新棲地" if relocated[habitat_animal] else "原棲地"
	if habitat_starter:
		info = "原區草料 %d 份，返回後按補料。補草、補肉只供新棲地。清潔 %d"%[stock,roundi(staff.cleanliness_zone("starter"))]
	elif id < 0:
		info = "%s目前住在%s。點選封閉圍欄內部。" % [animal_name(habitat_animal),home]
	else:
		var r: Dictionary = habitats.regions[id]
		var count := 0
		for i in animals.size():
			if relocated[i] and habitats.region_at(construction.cell(animals[i].position)) == id:
				count += 1
		var reason := "可入住"
		if r.conflict:reason="請移除圍欄內的步道"
		elif r.cells.size()<habitats.MIN_CELLS:reason="請擴至 16 平方公尺"
		elif r.entries.is_empty():reason="請設大門，從外側鋪路至入口"
		elif not r.entries.any(func(c):return not staff.route(staff.SPAWN,c).is_empty()):reason="門外步道未接員工區，無法送餐"
		info = "%s｜棲地 %d・%d 平方公尺｜動物 %d・清潔 %d｜選擇 %s" % [reason,id+1,int(r.area),count,roundi(staff.cleanliness_zone(habitat_target)),animal_name(habitat_animal)]
		if habitats.usable(id):
			var bowl:Variant=feed_target(id)
			if bowl!=null:
				info=("大食槽" if welfare.facilities.get(bowl)=="food" else "供餐點")+" 草 %d、肉 %d 份｜"%[habitat_food.get(bowl,0),habitat_meat.get(bowl,0)]+info
		if diet(habitat_animal) in specialist_food:
			for food in food_options(habitat_animal):
				var total:=0
				for c in food_supply(food):
					if habitats.region_at(c)==id:total+=int(food_supply(food)[c])
				info+="｜"+FOOD_LABELS[food]+" "+str(total)
		if diet(habitat_animal)=="eucalyptus":
			var rack:Variant=arboreal.rack(id)
			info+="｜桉葉 %d"%int(habitat_eucalyptus.get(rack,0)) if rack!=null else "｜缺樹棲餵食架"
		if relocated[habitat_animal] and habitats.region_at(construction.cell(animals[habitat_animal].position))==id: info+="｜安全 %d%%"%roundi(crisis.enclosure_safety(habitat_animal))
	draw_buttons()
	refresh()

func transfer_animal():
	if animals.is_empty() or not destination_valid():
		return
	var i := habitat_animal
	if crisis.escaped(i) or (crisis.ill(i) and not (preload("res://ParkSpecies.gd").MARINE.has(population.records[i].species) and aquarium.isolation(destination_id()) and aquarium.members(destination_id()).is_empty())):
		info="患病個體須先處理危機，或轉至合格海洋隔離醫療槽。"
		refresh()
		return
	var species: String=population.records[i].species
	var reason: String=market.rejection(species,-1 if habitat_starter else destination_id(),i,species!="capybara")
	if not reason.is_empty():
		info=reason
		refresh()
		return
	aquarium.release(population.records[i].id)
	aviary.release(population.records[i].id)
	arboreal.release(population.records[i].id)
	wetland.release(population.records[i].id)
	if habitat_starter:
		relocated[i] = false
		animals[i].position = starter_birth_slot(i)
	else:
		var id := destination_id()
		var cells: Array = habitats.regions[id].cells
		var entry: Vector2i = habitats.regions[id].entries[0]
		# Prefer an empty interior cell; no need to walk through a closed gate.
		for candidate: Vector2i in cells:
			if construction.wet_cells.has(candidate):continue
			var occupied := false
			for j in animals.size():
				if j != i and relocated[j] and construction.cell(animals[j].position) == candidate:
					occupied = true
			if not occupied:
				entry = candidate
				break
		relocated[i] = true
		animals[i].position = cell_slot(i,entry)
		if preload("res://ParkSpecies.gd").MARINE.has(species):aquarium.place_animal(i,id)
	eating[i] = 0.0
	ecology.invalidate()
	brains[i].reset()
	actions[i] = "休息"
	animate(i,"idle")
	persist()
	habitat_details()
	info = "%s已轉移至%s。" % [animal_name(i),"原棲地" if habitat_starter else "新棲地"]
	refresh()

func diet(i: int) -> String:
	return population.profile(population.records[i]).diet

func feed_kind(i:int)->String:
	return "plant" if diet(i)=="mixed" else diet(i)

func food_at(i:int,c:Vector2i)->String:
	if diet(i)=="mixed" and int(habitat_meat.get(c,0))>0 and (int(habitat_food.get(c,0))<=0 or population.records[i].get("last_food","plant")=="plant"):return "meat"
	if population.records[i].species=="red_panda" and specialist_food.bamboo.get(c,0)>0 and specialist_food.fruit.get(c,0)>0 and population.records[i].get("last_food","fruit")=="bamboo":return "fruit"
	return feed_kind(i)

func food_options(i:int)->Array:
	if diet(i)=="mixed":return ["plant","meat"]
	if population.records[i].species=="red_panda":return ["bamboo","fruit"]
	return [diet(i)]

func food_supply(kind: String) -> Dictionary:
	if specialist_food.has(kind):return specialist_food[kind]
	return habitat_eucalyptus if kind=="eucalyptus" else habitat_meat if kind=="meat" else habitat_food

func feed_cost(kind: String) -> int:
	return {"plant":12,"meat":18,"eucalyptus":20,"bamboo":19,"fruit":17,"primate":22,"fish":22,"aquatic":20,"seed":15,"insect":20,"algae":14,"seagrass":18,"plankton":24,"rodent":23}.get(kind,12)

func add_habitat_food(c: Vector2i,kind: String):
	var supply:=food_supply(kind)
	supply[c]=int(supply.get(c,0))+3
	construction_view.show_food(habitat_food,habitat_meat)

func feed_target(id:int,kind:String="plant")->Variant:
	if aquarium!=null:
		var marine_feeder:Variant=aquarium.feeder(id)
		if marine_feeder!=null:return marine_feeder
	if kind=="eucalyptus":return arboreal.rack(id)
	if aviary!=null:
		var bird_feeder:Variant=aviary.feeder(id,kind)
		if bird_feeder!=null:return bird_feeder
	if kind in ["fish","aquatic"]:
		var f:Variant=wetland.feeder(id)
		if f!=null:return f
	if kind in specialist_food:
		for i in animals.size():
			if relocated[i] and habitats.region_at(construction.cell(animals[i].position))==id and kind in food_options(i) and arboreal.eligible(i):
				var elevated:Variant=arboreal.rack(id,kind)
				if elevated!=null:return elevated
		for c in habitat_art.items:
			if habitat_art.items[c]=="puzzle_feeder" and habitats.region_at(c)==id and staff.serviceable(c):return c
	for c in welfare.facilities:
		if welfare.facilities[c]=="food" and habitats.region_at(c)==id and staff.serviceable(c): return c
	return habitats.regions[id].entries[0]

func feed_habitat(kind: String="plant"):
	var id := destination_id()
	if habitat_starter or not habitats.usable(id) or cash < feed_cost(kind):
		info = "原區請返回底部按補料。" if habitat_starter else "先點有門、通路的封閉棲地。" if not habitats.usable(id) else "還差 %d 元，可等門票收入。"%(feed_cost(kind)-cash)
		refresh()
		return
	var target:Variant=feed_target(id,kind)
	if target==null:
		info="需要樹棲專用餵食架。";refresh();return
	var c:Vector2i=target
	if (welfare.facilities.get(c)=="food" or kind=="eucalyptus") and int(food_supply(kind).get(c,0))>9:
		info="大型食槽已滿。"
		refresh()
		return
	add_habitat_food(c,kind)
	cash -= feed_cost(kind)
	ledger[3] += feed_cost(kind)
	construction_view.show_food(habitat_food,habitat_meat)
	# Reconsider needs immediately without cancelling an active drink or meal.
	for i in animals.size():
		if relocated[i] and habitats.region_at(construction.cell(animals[i].position)) == id:
			brains[i].reconsider = 0.0
	persist()
	info = "%s已添加 3 份%s。"%["大食槽" if welfare.facilities.get(c)=="food" else "供餐點",FOOD_LABELS.get(kind,kind)]
	refresh()

func preview_facility(kind:String):
	pending_facility=kind
	habitat_details()

func confirm_facility():
	if not facility_valid(pending_facility):
		habitat_details()
		return
	var kind:=pending_facility
	pending_facility=""
	place_facility(kind)

func facility_issue()->String:
	if habitat_starter or destination_id()<0:return "請先點選新圍欄內的格子"
	if not habitats.usable(destination_id()):return "圍滿 16 平方公尺，步道留在門外並接通入口"
	if habitats.regions[destination_id()].entries.has(habitat_target):return "這是出入口，請留給員工通行"
	if not construction.flat_cell(habitat_target):return "請另選平地"
	if not pending_facility.is_empty() and cash<facility_cost(pending_facility):return "還差 %d 元"%(facility_cost(pending_facility)-cash)
	if not facility_valid("rest"):return "不足 20 元" if cash<20 else "這格已有設施或飼料，請換空位"
	return ""

func toggle_facilities():
	pending_facility=""
	facility_mode = not facility_mode
	habitat_details()

func facility_valid(kind: String) -> bool:
	if not habitat_mode or not facility_mode or habitat_starter or not habitats.usable(destination_id()):
		return false
	var c: Vector2i = habitat_target
	return construction.flat_cell(c) and not wetland.props.has(c) and not aviary.props.has(c) and not aquarium.occupied(c) and not habitat_art.items.has(c) and not welfare.facilities.has(c) and not habitats.regions[destination_id()].entries.has(c) and not habitat_food.has(c) and not habitat_meat.has(c) and not habitat_eucalyptus.has(c) and not specialist_food.values().any(func(supply):return supply.get(c,0)>0) and cash >= facility_cost(kind)

func facility_cost(kind:String)->int:
	return {"water":24,"rest":20,"large_water":48,"food":40}.get(kind,999999)

func place_facility(kind: String):
	if kind not in ["water","rest","large_water","food"] or not facility_valid(kind):
		return
	var cost:int=facility_cost(kind)
	welfare.facilities[habitat_target]="water" if kind=="large_water" else kind
	if kind in ["large_water","food"]: welfare.facility_sizes[habitat_target]="large"
	ecology.invalidate()
	for brain in brains:
		brain.reconsider = 0.0
	cash -= cost
	ledger[2] += cost
	construction_view.show_facilities(welfare.facilities)
	persist()
	habitat_details()

func refill_water():
	if not facility_mode or welfare.facilities.get(habitat_target)!="water" or not staff.serviceable(habitat_target): return
	staff.water_stock[habitat_target]=welfare.water_capacity(habitat_target)
	construction_view.show_facilities(welfare.facilities)
	ecology.invalidate()
	for b in brains: b.reconsider=0.0
	persist()
	habitat_details()

func remove_facility():
	if not facility_mode or not welfare.facilities.has(habitat_target):
		return
	welfare.facilities.erase(habitat_target)
	welfare.facility_sizes.erase(habitat_target)
	ecology.invalidate()
	staff.condition.erase(habitat_target)
	staff.water_stock.erase(habitat_target)
	for i in animals.size():
		brains[i].reset()
	construction_view.show_facilities(welfare.facilities)
	persist()
	habitat_details()

func build_tick_index():
	tick_groups.clear();tick_waste.clear();tick_all_safe=true
	for j in animals.size():
		if crisis.escaped(j):tick_all_safe=false;continue
		var id:int=habitats.region_at(construction.cell(animals[j].position)) if relocated[j] else -1
		var key:=Vector2i(1 if relocated[j] else 0,id)
		if not tick_groups.has(key):tick_groups[key]={"need":0.0,"marine":0.0,"species":{},"members":[]}
		var row:Dictionary=tick_groups[key]
		var r:Dictionary=population.records[j]
		row.need+=float(population.profile(r).space)
		row.members.append(j)
		if preload("res://ParkSpecies.gd").MARINE.has(r.species):row.marine+=float(preload("res://ParkSpecies.gd").MARINE[r.species].volume)
		var tally:Vector2i=row.species.get(r.species,Vector2i.ZERO)
		tally.x+=1
		if population.stage(r)!="幼年":tally.y+=1
		row.species[r.species]=tally
	for c:Vector2i in staff.waste:
		var id:int=habitats.region_at(c)
		if id>=0:tick_waste[id]=int(tick_waste.get(id,0))+int(staff.waste[c])
		if staff.starter_inside(c):tick_waste["starter"]=int(tick_waste.get("starter",0))+int(staff.waste[c])

func habitat_needs(i: int) -> Vector2:
	var id := habitats.region_at(construction.cell(animals[i].position)) if relocated[i] else -1
	var need:=0.0
	var count:=0
	var adults:=0
	var profile: Dictionary=population.profile(population.records[i])
	if tick_grouping:
		var row:Dictionary=tick_groups.get(Vector2i(1 if relocated[i] else 0,id),{})
		if not crisis.escaped(i) and not row.is_empty():
			need=row.need
			var tally:Vector2i=row.species.get(population.records[i].species,Vector2i.ZERO)
			count=tally.x;adults=tally.y
	else:
		for j in animals.size():
			if same_habitat(i,j):
				need+=population.profile(population.records[j]).space
				if population.records[i].species==population.records[j].species:
					count+=1
					if population.stage(population.records[j])!="幼年": adults+=1
	var area := float(habitats.regions[id].area) if id >= 0 else (79.2 if not relocated[i] else 0.0)
	if aquarium!=null and preload("res://ParkSpecies.gd").MARINE.has(population.records[i].species):
		var report:float=aquarium.capacity_score(i)
		return Vector2(report,ecology.social_score(i,count,report,adults))
	return Vector2(clampf(area/maxf(need,1)*100,0,100),ecology.social_score(i,count,clampf(area/maxf(need,1)*100,0,100),adults) if ecology!=null else (100.0 if count>=profile.social else 35.0))

func welfare_scores(i: int) -> Array[float]:
	var needs := habitat_needs(i)
	return welfare.scores(i,hunger[i],needs.x,needs.y)

func individual_state(i:int)->String:
	var r:Dictionary=population.records[i]
	if not r.pregnancy.is_empty():
		var stage:="懷孕" if population.profile(r).mode=="live" else "待產蛋"
		return "%s %d 秒・遺傳生育 %d"%[stage,ceili(maxf(0,r.pregnancy.remaining)),roundi(r.genes.fertility*100)]
	return "求偶中" if r.court>0 else ""

func care_advice(i:int)->String:
	if crisis.escaped(i):return "已逃脫，請從危機修門並捕捉"
	if crisis.ill(i):
		var uid:int=crisis.id_at(i)
		var illness:Dictionary=crisis.sick[uid]
		if illness.treatment>0:return crisis.phase(i)+"・%d 秒"%ceili(illness.treatment)
		var risk:="受傷" if illness.get("kind","infection")=="injury" else "患病，%d 秒後有傳染風險"%maxi(0,crisis.spread_delay(i)-floori(illness.time))
		return risk+"｜"+staff.service_note({"kind":"vet","target":staff.vet_target(i),"uid":uid})
	var scores:=welfare_scores(i)
	if scores[1]<55 and find_facility(i,"water")==null:
		var c:Variant=find_facility(i,"water",true)
		if c==null:return "缺水槽｜建造 → 棲地 → 設施"
		if not staff.serviceable(c):return "水槽故障｜"+staff.service_note({"kind":"repair","target":c})
		return "水槽空了｜"+staff.service_note({"kind":"water","target":c})
	if scores[0]<65 and food_source(i)==null and arboreal.source(i,true)==null:
		return ("缺"+str(FOOD_LABELS.get(feed_kind(i),"飼料")) if relocated[i] else "原區按補料")+"｜"+staff.feed_note(i)
	if staff.cleanliness(i)<45:return "髒污有染病風險｜員工 → 派工管理"
	if scores[2]<50 and find_facility(i,"rest")==null:return "缺可用休息區｜建造 → 棲地 → 設施"
	if scores[3]<65:return "健康偏低，先查飲食和清潔｜動物 → 獸醫"
	if scores[4]<60 or scores[5]<50 or scores[6]<50:return ecology.advice(i)
	return "適合度 %d%%｜點百科看個體與血統"%roundi(ecology.report(i).score)

func operations_summary()->String:
	var d:Dictionary=economy.daily()
	var alert:="" if park_alert.text=="照護" else park_alert.text
	if economy.wage_debt()>0:alert="欠薪 %d"%economy.wage_debt()
	elif economy.arrears()>0:alert="貸款逾期"
	elif economy.upkeep_debt>0:alert="欠款 %d"%economy.upkeep_debt
	elif alert.is_empty():alert="門票 %d"%d.tickets
	return "現金 %d｜營收 %d・支出 %d・盈虧 %+d\n最大成本 %s｜%s"%[cash,d.operating_income,d.operating_expense,d.operating_profit,economy.leading_cost(d),alert]

func update_welfare_ui():
	var warnings := 0
	var at_risk:=false
	for i in animals.size():
		if welfare.individuals[i].health<90 and staff.cleanliness(i)<45:at_risk=true
		if welfare_scores(i).min() < 40.0:
			warnings += 1
	park_alert.text = "緊急閉園" if crisis.closed() else ("患病 %d"%crisis.sick.size() if not crisis.sick.is_empty() else ("暴風雨" if crisis.storm_left>0 else ("福利警告 %d" % warnings if warnings > 0 else "")))
	if at_risk and crisis.sick.is_empty() and not crisis.closed() and crisis.storm_left<=0 and not guide.first.active():park_alert.text="髒污易病"
	if guide.care:
		park_alert.text=guide.care.top(park_alert.text)
	park_alert.visible=not park_alert.text.is_empty()
	if is_instance_valid(crisis_button):
		crisis_button.text="危機 !" if crisis.closed() or not crisis.sick.is_empty() else "危機"
	welfare_panel.visible = (not watching or inspecting) and selected >= 0 and selected < animals.size() and not staff_mode and not guest_mode and not habitat_mode and build_mode.is_empty() and not account
	if not welfare_panel.visible:
		return
	var values := welfare_scores(selected)
	welfare_name.text = "%s  %d%%" % [animal_name(selected),roundi(welfare.overall(values))]
	var weak := []
	for i in values.size():
		welfare_labels[i].text = "%s %d" % [WELFARE_LABELS[i],roundi(values[i])]
		welfare_bars[i].value = values[i]
		var fill: StyleBoxTexture = welfare_bars[i].get_theme_stylebox("fill")
		fill.texture = preload("res://ParkTheme.gd").tex("progress_red_border" if values[i]<40 else "progress_white_border" if values[i]<70 else "progress_green_border")
		fill.modulate_color = Color("e0bc73") if values[i]>=40 and values[i]<70 else Color.WHITE
		if values[i]<40:
			weak.append(WELFARE_LABELS[i])
	welfare_warning.text = "需改善："+"、".join(weak) if not weak.is_empty() else "福利穩定"
	if relocated[selected] and (values[1]<55 or values[2]<50):
		if values[1]<55 and find_facility(selected,"water") == null:
			var source:Variant=find_facility(selected,"water",true)
			welfare_warning.text += "｜缺水槽" if source==null else "｜水槽故障" if not staff.serviceable(source) else "｜水槽缺水"
		if values[2]<50 and find_facility(selected,"rest") == null:
			welfare_warning.text += "｜休息區故障" if find_facility(selected,"rest",true)!=null else "｜缺休息區"
	if staff.cleanliness(selected)<70:
		welfare_warning.text += "｜清潔 %d"%roundi(staff.cleanliness(selected))
	welfare_name.tooltip_text=ecology.advice(selected)
	if welfare_warning.text=="福利穩定": welfare_warning.text="適合度 %d%%｜百科查看改善"%roundi(ecology.report(selected).score)

func find_facility(i: int,kind: String,allow_broken:=false) -> Variant:
	if not relocated[i]:
		return pool+Vector3(-1.7,0,0) if kind == "water" else Vector3(-3.2,0,-0.8)
	var c: Vector2i = construction.cell(animals[i].position)
	var id := habitats.region_at(c)
	var closest: Variant = null
	var shortest := 999999
	for f in welfare.facilities:
		if welfare.facilities[f] == kind and (allow_broken or (staff.serviceable(f) and (kind!="water" or staff.water_available(f)))) and habitats.region_at(f) == id and id >= 0:
			var distance: int = absi(f.x-c.x)+absi(f.y-c.y)
			if distance < shortest:
				shortest = distance
				closest = f
	if kind=="rest" and climate!=null and climate.active():
		for f:Vector2i in habitat_art.items:
			if habitat_art.items[f]!="climate_rest" or habitats.region_at(f)!=id or float(climate.conditions.get(f,100.0))<20:continue
			var distance:int=absi(f.x-c.x)+absi(f.y-c.y)
			if distance<shortest:shortest=distance;closest=f
	if kind=="water" and population.records[i].species in preload("res://ParkSpecies.gd").BIRDS_244:
		for f in aviary.props:
			if aviary.props[f]!="bird_bath" or habitats.region_at(f)!=id or not staff.serviceable(f):continue
			var distance:int=absi(f.x-c.x)+absi(f.y-c.y)
			if distance<shortest:shortest=distance;closest=f
	return closest

func choose(index: int):
	if index >= 0 and watching:
		set_view(false)
	preview = index
	account = false
	selected = -1
	marker.visible = index >= 0
	info = "確認建造需 60 元，亮色區為觀景範圍。" if index >= 0 else "已取消，可重新選址。"
	sync_bowl()
	draw_buttons()
	refresh()

func build():
	if site >= 0 or preview < 0 or cash < 60:
		info = "無法建造，請檢查餘額及位置。"
	else:
		site = preview
		preview = -1
		cash -= 60
		ledger[2] += 60
		info = "食槽已建好。補料後觀察水豚。"
		persist()
	sync_bowl()
	draw_buttons()
	refresh()

func feed():
	selected = -1
	account = false
	if site >= 0 and cash >= 12:
		cash -= 12
		ledger[3] += 12
		stock += 3
		for brain in brains:
			brain.reconsider = 0.0
		info = "已補 3 份草料。上方飼料是全園合計。"
		persist()
	else:
		info = "原區還沒有食槽，先選近側或遠側。" if site<0 else "補料還差 %d 元，可等門票收入或查經營 → 財務管理。"%(12-cash)
	sync_bowl()
	refresh()

func sync_bowl():
	var index := site if site >= 0 else preview
	bowl.visible = index >= 0
	if bowl.visible:
		bowl.position = SITES[index]
	meal.visible = stock > 0
	meal.position.y=.265+.04*minf(3.,stock)

func show_view():
	marker.visible = not marker.visible
	selected = -1
	account = false
	info = "步道旁的亮色區內，遊客能看見水豚。" if marker.visible else "已收起觀景範圍。"
	refresh()

func show_book():
	account = not account
	if account and guide.first.active() and guide.step==12 and ledger[0]>0:guide.first.d.visitors=true
	selected = -1
	report_index=0
	draw_buttons()
	refresh()

func select_price(kind: String):
	price_kind=kind
	report_index=0
	draw_buttons()
	refresh()

func adjust_price(delta: int):
	if economy.change(price_kind,delta):
		persist()
	draw_buttons()
	refresh()

func cycle_report():
	if account and guide.step==16: guide.tutorial.ledger_viewed=true
	report_index=(report_index+1)%(economy.history.size()+1)
	refresh()

func economy_details() -> String:
	var row: Dictionary=economy.daily() if report_index==0 or report_index>economy.history.size() else economy.history[report_index-1]
	var header: String="第 %d 日%s｜收入 %d 支出 %d 淨利 %+d｜營運欠款 %d" % [row.day,"（當日）" if row.day==economy.day else "（結算）",row.income,row.expense,row.net,economy.upkeep_debt if row.day==economy.day else row.get("debt",0)]
	if row.day==economy.day:
		header+="｜結算 %d 秒" % ceili(economy.DAY_SECONDS-economy.day_time)
	var income: String="門票 %d 捐款 %d 商店 %d 動物交易 %d｜拒絕入園 %d/%d" % [row.get("tickets",0),row.get("donations",0),row.get("shops",0),row.get("animal_sales",0),row.get("refused",0),row.get("attempts",0)]
	if row.get("grants",0)>0: income+=" 補助 %d"%row.grants
	if guide.tutorial.subsidy: income+="｜累計教學補助 600"
	var expense: String="建造 %d 飼料 %d 員工 %d 維護 %d 商品 %d 營運 %d 引入 %d" % [row.get("construction",0),row.get("feed",0),row.get("wages",0),row.get("repairs",0),row.get("goods",0),row.get("upkeep",0),row.get("acquisitions",0)]
	return header+"\n"+income+"\n"+expense+" 研究 %d 危機 %d"%[row.get("research",0),row.get("crisis",0)]


func refresh():
	construction_view.facility_preview(pending_facility,habitat_target,habitat_target is Vector2i and not pending_facility.is_empty() and facility_valid(pending_facility))
	var total_stock := stock
	for amount in habitat_food.values()+habitat_meat.values()+habitat_eucalyptus.values()+specialist_food.values().reduce(func(a,b):return a+b.values(),[]):
		total_stock += int(amount)
	var headline := ("沙盒｜" if sandbox else "")+"現金 %d  ·  飼料 %d  ·  遊客 %d  ·  動物 %d" % [cash, total_stock, visitors.size(), animals.size()]
	if summary.text != headline:
		summary.text = headline
	var seconds := floori(elapsed)
	var time_text := "%02d:%02d  %s" % [seconds / 60, seconds % 60, "暫停" if clock.speed == 0 else str(clock.speed) + "x"]
	if guide.first and guide.first.active() and not guide.first.running() and clock.speed>0:time_text="%02d:%02d 守護暫停"%[seconds/60,seconds%60]
	if stats.text != time_text:
		stats.text = time_text
	for i in hud_values.size():
		hud_values[i].text="%s %d"%[["現金","飼料","遊客","動物"][i],[cash,total_stock,visitors.size(),animals.size()][i]]
	var detail := "原區草料 %d 份｜"%stock+info if site>=0 and not habitat_mode and not ux.active_mode() else info
	if habitat_art.active:
		detail=habitat_art.details()
	elif crisis.active:
		detail=crisis.details()
	elif research.active:
		research.refresh_display()
		detail=research.details()
	elif market.active:
		detail=market.details()
	elif guest_mode:
		detail = guest_details()
	elif staff_mode:
		detail = staff_details()
	elif account:
		detail = economy_details()
	elif selected >= 0:
		var home:="棲地 %d"%(habitats.region_at(staff.animal_cell(selected))+1) if relocated[selected] else "原區"
		var state:=individual_state(selected)
		detail="%s・%s・%s｜%s"%[animal_name(selected),brains[selected].personality,home,actions[selected]]
		if not state.is_empty():detail+="｜"+state
		detail+="\n"+care_advice(selected)
	elif not habitat_mode and build_mode.is_empty():
		if not population.last_event.is_empty():
			detail += "｜"+population.last_event
		if not population.eggs.is_empty():
			var soon: float=INF
			for egg in population.eggs:
				soon=minf(soon,egg.remaining)
			detail+="｜蛋 %d，最近孵化 %d 秒"%[population.eggs.size(),ceili(soon)]
	if selected>=0 and selected<animals.size() and diet(selected) in specialist_food and hunger[selected]<65 and food_source(selected)==null and arboreal.source(selected,true)==null: detail+="｜缺少"+FOOD_LABELS[diet(selected)]
	if selected>=0 and selected<animals.size() and diet(selected)=="eucalyptus" and hunger[selected]<65 and arboreal.source(selected,true)==null and not arboreal.states.has(population.records[selected].id):detail+="｜桉葉不足或沒有可達餵食架"
	if is_instance_valid(confirm_build):
		confirm_build.disabled = not build_plan.get("valid",false) or cash < build_plan.get("price",0)
	update_welfare_ui()
	if is_instance_valid(guide) and is_instance_valid(guide.help_button):
		guide.observe()
		detail=guide.live_text(detail)
	if not ux.active_mode() and not guide.assistant_row.visible:
		if ux.category=="manage":detail=operations_summary()
		elif ux.category=="projects":detail="道路圍欄可設大門｜棲地可放置食槽、水槽與休息區"
		elif ux.category=="animal" and selected<0:detail="點動物看近況｜血統與配對請看繁殖"
	if climate.enabled and selected<0 and ux.category.is_empty() and not ux.active_mode() and not guide.care.showing and not (guide.step>=0 and guide.assistant_row.visible and guide.main_relevant()):detail=climate.summary()+"｜"+detail
	if challenge.is_story():
		detail="生涯｜"+challenge.CAREER.STORIES[challenge.id].name+"｜"+challenge.CAREER.MEDALS[challenge.medal]+"｜"+challenge.career.hud()+"｜"+detail
	elif not challenge.id.is_empty():
		detail="挑戰｜"+challenge.SCENARIOS[challenge.id].name+"｜"+("已完成" if challenge.status=="won" else "時間到" if challenge.status=="lost" else "剩餘 %d 秒"%ceili(challenge.SCENARIOS[challenge.id].limit-challenge.seconds))+"｜"+detail
	if selected<0 and ux.category=="" and not guide.first.active() and not guide.care.showing and is_instance_valid(progress) and elapsed<progress.event_until and not ux.active_mode() and guide.modal.is_empty():detail=progress.event_text+"｜"+detail
	var message := "儲存失敗，請確認瀏覽器空間。" if save_error else detail
	# Keep actionable messages. The navigation hint returns in the tool drawer.
	banner.visible=ux.category in ["manage","projects","animal"] or save_error or ux.settings_open or ux.active_mode() or selected>=0 or not info.begins_with("拖曳") or not challenge.id.is_empty() or guide.assistant_row.visible or elapsed<progress.event_until
	if watching and not inspecting and not save_error and not ux.settings_open and not ux.active_mode() and not guide.assistant_row.visible and subject<animals.size():
		var v:=welfare_scores(subject)
		message="%s・%s｜健%d 飽%d 水%d 眠%d 舒%d\n%s"%[animal_name(subject),actions[subject],roundi(v[3]),roundi(v[0]),roundi(v[1]),roundi(v[2]),roundi(v[4]),care_advice(subject)]
		banner.visible=true
	if banner.text != message:
		banner.text = message
	if debug_stats.visible:
		debug_stats.text = "FPS %d | Nodes %d | Draw %d" % [Engine.get_frames_per_second(), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)]

func set_speed(value: int):
	clock.set_speed(value)
	if is_instance_valid(ux) and ux.pause_key.is_inside_tree():ux.sync_clock()
	for i in speed_buttons.size():
		speed_buttons[i].set_pressed_no_signal(i == clock.speed)
	for i in players.size():
		players[i].speed_scale = 0.0 if clock.suspended else float(clock.speed)*float(animals[i].get_meta("motion_rate",1.0))
	refresh()

func simulate(dt: float):
	if guide.first and not guide.first.running():return
	elapsed += dt
	climate.step(dt)
	wetland.step(dt)
	aquarium.step(dt)
	rainforest.step(dt)
	ecology.step(dt)
	tick_grouping=animals.size()>12
	if tick_grouping:build_tick_index()
	for i in animals.size():
		step_animal(i, dt)
	tick_grouping=false
	population.step(dt)
	market.tick_candidate()
	tick_grouping=animals.size()>12
	if tick_grouping:build_tick_index()
	step_visitors(dt)
	transport.step(dt)
	tick_grouping=false
	staff.step(dt)
	crisis.step(dt)
	research.step(dt)
	economy.step(dt)
	progress.step(dt)
	guide.tutorial.tick(dt)
	challenge.step(dt)

func _process(delta: float):
	if clock.suspended:
		return
	clock.advance(delta, simulate)
	animation_budgeter.update(self,delta)
	climate.visuals(delta)
	if watching:
		track_subject(delta)
	if clock.speed > 0:
		autosave += delta
		if autosave >= 3:
			autosave = 0
			persist()
	refresh_timer += delta
	if refresh_timer >= 0.15:
		refresh_timer = 0.0
		refresh()
		if is_instance_valid(management) and management.heat_on:
			management.refresh_heat()

func same_habitat(i: int,j: int) -> bool:
	return i>=0 and j>=0 and i<animals.size() and j<animals.size() and not crisis.escaped(i) and not crisis.escaped(j) and relocated[i] == relocated[j] and (not relocated[i] or habitats.region_at(construction.cell(animals[i].position)) == habitats.region_at(construction.cell(animals[j].position)))

func cell_slot(i: int,c: Vector2i) -> Vector3:
	var offset := -0.38 if i % 2 == 0 else 0.38
	return construction.grounded(construction.cell_world(c)+Vector3(offset,0,offset))

func care_slot(i:int,c:Vector2i)->Vector3:
	var center:Vector3=construction.cell_world(c)
	var best:=cell_slot(i,c)
	var best_score:=INF
	for n in 8:
		var angle:=TAU*float(posmod(n+i,8))/8.0
		var point:=construction.grounded(center+Vector3(cos(angle)*.83,0,sin(angle)*.83))
		var score:float=animals[i].position.distance_squared_to(point)
		for j in local_animal_indices(i):
			if j==i or not same_habitat(i,j):continue
			if animals[j].position.distance_to(point)<.65:score+=1000.0
			var other=brains[j]
			if other.intent in ["food","water","rest"] and other.resource==c and not other.waypoints.is_empty() and other.goal.distance_to(point)<.65:score+=1000.0
		if score<best_score:best_score=score;best=point
	return best

func reached_care_waypoint(i:int,point:Vector3,final:bool)->bool:
	# A movement waypoint is a cell, not an exact collision-locked point.
	# Only the real resource cell can start a care interaction.
	if not relocated[i] or brains[i].intent not in ["food","water","rest"]:return false
	var here:Vector2i=construction.cell(animals[i].position)
	if here!=construction.cell(point):return false
	if not final:return animals[i].position.distance_to(point)<=.75
	if here!=brains[i].resource:return false
	return animals[i].position.distance_to(construction.grounded(construction.cell_world(here)))<=.92

func starter_slot(i: int,p: Vector3) -> Vector3:
	return Vector3(clampf(p.x,-5.25,5.25),0,clampf(p.z+(-0.4 if i%2==0 else 0.4),-2.75,2.75))

func food_source(i: int) -> Variant:
	if diet(i)=="eucalyptus":return null # arboreal controller consumes only reserved elevated rack
	if not relocated[i]:
		return SITES[site]+Vector3(-0.64,0,0) if site >= 0 and stock > 0 and diet(i)=="plant" else null
	var c: Vector2i = construction.cell(animals[i].position)
	var id := habitats.region_at(c)
	var best: Variant = null
	var dist := 999999
	var supply:=food_supply(feed_kind(i)).duplicate() if diet(i)=="mixed" else food_supply(diet(i))
	if diet(i)=="mixed":
		for f in habitat_meat: supply[f]=int(supply.get(f,0))+int(habitat_meat[f])
	for f in supply:
		if supply[f] > 0 and staff.serviceable(f) and habitats.region_at(f) == id and id >= 0 and habitat_art.items.get(f)!="hanging_feeder" and (not aviary.props.has(f) or float(aviary.PROPS[aviary.props[f]][2])<.65 or not aviary.eligible(i)):
			var d: int = absi(c.x-f.x)+absi(c.y-f.y)
			if d < dist:
				dist = d
				best = f
	return best

func valid_goal(i: int) -> bool:
	var b = brains[i]
	match b.intent:
		"enrich":
			return habitat_art.valid_goal(i,b.resource)
		"food":
			if relocated[i]:
				return staff.serviceable(b.resource) and food_supply(food_at(i,b.resource)).get(b.resource,0)>0 and habitats.region_at(b.resource)==habitats.region_at(construction.cell(animals[i].position))
			return stock>0 and site>=0 and diet(i)=="plant"
		"water","rest":
			if b.intent=="water" and population.records[i].species in preload("res://ParkSpecies.gd").BIRDS_244 and aviary.props.get(b.resource)=="bird_bath":
				return staff.serviceable(b.resource) and habitats.region_at(b.resource)==habitats.region_at(construction.cell(animals[i].position))
			if b.intent=="rest" and climate.active() and habitat_art.items.get(b.resource)=="climate_rest":return float(climate.conditions.get(b.resource,100.0))>=20 and habitats.region_at(b.resource)==habitats.region_at(construction.cell(animals[i].position))
			return not relocated[i] or (habitats.region_at(b.resource)==habitats.region_at(construction.cell(animals[i].position)) and welfare.facilities.get(b.resource,"")==b.intent and staff.serviceable(b.resource) and (b.intent!="water" or staff.water_available(b.resource)))
		"social","herd":
			return b.companion>=0 and same_habitat(i,b.companion) and population.records[i].species==population.records[b.companion].species
	return true

func plan_goal(i: int,kind: String,target: Variant,companion := -1):
	var b = brains[i]
	b.reset()
	b.intent = kind
	b.companion = companion
	b.resource = target
	b.state = "travel"
	b.reconsider = 0.45
	if relocated[i]:
		var c: Vector2i = construction.cell(animals[i].position)
		var path: Array[Vector2i] = habitats.route(c,target)
		if path.is_empty():
			b.reset()
			return
		for cell in path:
			b.waypoints.append(cell_slot(i,cell))
		# Several animals can share a resource cell without converging on
		# the same two exact parity slots. Reserve a free physical approach.
		if kind in ["food","water","rest"]:
			b.waypoints[-1]=care_slot(i,target)
		b.goal = b.waypoints[-1]
	else:
		b.goal = starter_slot(i,target)
		b.waypoints.append(b.goal)

func available_needs(i: int, values: Dictionary={}) -> Dictionary:
	# Use the brain's exact thresholds before searching supplies and facilities.
	# valid_goal still checks ongoing care independently, even above these levels.
	var sources: Dictionary={}
	for kind in preload("res://ParkAnimalBrain.gd").THRESHOLDS:
		if values.has(kind) and values[kind]>=preload("res://ParkAnimalBrain.gd").THRESHOLDS[kind]:continue
		sources[kind]=food_source(i) if kind=="food" else find_facility(i,kind)
	return sources

func decide_animal(i: int):
	var b = brains[i]
	var a: Dictionary = welfare.individuals[i]
	var values := {"food":hunger[i],"water":a.water,"rest":a.energy}
	var sources := available_needs(i,values)
	var available := {}
	for k in sources:
		available[k] = sources[k]!=null
	var next: String = b.choose_need(values,available)
	if b.intent in ["food","water","rest"] and valid_goal(i):
		# Continue until satisfied; a severe competing need can interrupt travel or care.
		var current: float = values[b.intent]
		var finished: bool = (b.intent == "water" or b.intent == "rest") and current >= 94
		var interrupt: bool = not next.is_empty() and next != b.intent and values[next] < 25 and b.need_priority(next,values[next]) > b.need_priority(b.intent,current)+12
		if not finished and not interrupt:
			return
		b.reset()
	if not next.is_empty():
		plan_goal(i,next,sources[next])
		return
	if ecology.essential(i) and (b.intent in ["herd","avoid","social","enrich"] or b.activity in ["group_rest","group_forage","threat"]): b.reset()
	if not b.intent.is_empty() and valid_goal(i):
		return
	if population.parental_goal(i): return
	if rainforest.leisure(i):return
	if population.records[i].species in preload("res://ParkSpecies.gd").PHASE242 and population.dependency(i)>0:
		var parent:int=population.parent_index(i)
		if parent>=0 and same_habitat(i,parent):
			plan_goal(i,"herd",ecology.target(i,animals[parent].position),parent)
			if brains[i].intent=="herd":
				brains[i].activity="parent";brains[i].remaining=4.0;return
	if b.enrichment_cooldown<=0 and population.records[i].species in ["hippo","tapir"]:
		var pool:Variant=habitat_art.source(i,true)
		if pool!=null:
			plan_goal(i,"enrich",pool)
			b.remaining=4.0
			return
	if ecology.group_goal(i): return
	if b.enrichment_cooldown<=0 and (a.stress>=12 or population.records[i].species in ["hippo","tapir"] or population.records[i].species in preload("res://ParkSpecies.gd").PHASE242):
		var source: Variant=habitat_art.source(i)
		if source!=null:
			plan_goal(i,"enrich",source)
			b.remaining=4.0
			return
	var companion := -1
	var nearest := INF
	for j in local_animal_indices(i):
		if i != j and same_habitat(i,j) and population.records[i].species==population.records[j].species:
			var distance := animals[i].position.distance_squared_to(animals[j].position)
			if distance < nearest:
				nearest = distance
				companion = j
	var eco: Dictionary=ecology.profile(i)
	var leisure: String = b.leisure(companion>=0 and eco.group)
	if leisure=="explore" and eco.activity<.45 and b.rng.randf()<.25: leisure="idle"
	if leisure == "social":
		if relocated[i]:
			plan_goal(i,"social",construction.cell(animals[companion].position),companion)
		else:
			var toward := (animals[i].position-animals[companion].position).normalized()
			if toward.length_squared()<0.1:
				toward = Vector3.RIGHT
			plan_goal(i,"social",animals[companion].position+toward*0.9,companion)
		b.remaining = 10.0
	elif leisure == "explore":
		var species: String=population.records[i].species
		var kind: String="patrol" if diet(i)=="meat" or eco.territory>=.55 else "browse"
		# Healthy, relatively agile animals occasionally trot during free exploration.
		# Needs, illness, enclosure paths and the normal collision guard still take priority.
		var can_run: bool=species!="capybara" and b.speed>=1.25 and a.energy>=75 and a.water>=70 and hunger[i]>=70 and not crisis.ill(i)
		if relocated[i]:
			var id := habitats.region_at(construction.cell(animals[i].position))
			if habitats.usable(id):
				var cells: Array = habitats.regions[id].cells
				var target: Vector2i=cells[b.rng.randi_range(0,cells.size()-1)]
				if kind=="patrol":
					var border: Array=habitats.regions[id].border
					if not border.is_empty(): target=border[b.rng.randi_range(0,border.size()-1)]
				plan_goal(i,"explore",target)
				if b.intent=="explore":
					b.activity="run" if can_run and b.waypoints.size()>=3 and b.rng.randf()<(.25+eco.activity*.30) else kind
		else:
			plan_goal(i,"explore",Vector3(b.rng.randf_range(-4.5,4.5),0,b.rng.randf_range(-2.2,2.2)))
			b.activity=kind
	else:
		b.intent = "idle"
		b.state = "active"
		b.remaining = b.rng.randf_range(1.0,3.0)
		b.activity = "alert" if diet(i)=="meat" else "relax"

func safe_step(i: int, from: Vector3,to: Vector3) -> bool:
	if not relocated[i]:
		return absf(to.x)<=5.55 and absf(to.z)<=2.95
	var a: Vector2i = construction.cell(from)
	var b: Vector2i = construction.cell(to)
	if construction.wet_cells.has(b):return false
	if a==b:
		return habitats.usable(habitats.region_at(a))
	# Never cut a corner or cross a fenced edge, even during avoidance.
	return habitats.region_at(a)==habitats.region_at(b) and habitats.neighbors(a).has(b)

func local_animal_indices(i:int)->Array:
	if tick_grouping:
		var id:int=habitats.region_at(construction.cell(animals[i].position)) if relocated[i] else -1
		return tick_groups.get(Vector2i(1 if relocated[i] else 0,id),{}).get("members",[])
	return range(animals.size())

func move_animal(i: int,target: Vector3,dt: float) -> bool:
	var visual_dt:=dt
	if climate.active() and brains[i].intent in ["explore","idle","herd","social"]:dt*=float(climate.animal(i).activity)
	var animal := animals[i]
	var diff := target-animal.position
	diff.y=0.0
	animal.position=construction.grounded(animal.position)
	if diff.length()<=0.09:
		return true
	var dir := diff.normalized()
	var running: bool=brains[i].intent=="explore" and brains[i].activity=="run"
	var step := minf(diff.length(),dt*brains[i].speed*(1.55 if running else 1.0))
	var start := animal.position
	var preferred := start+dir*step
	var best := start
	var best_score := -INF
	# While near another animal, choose a small deterministic lateral deflection.
	# A clean route keeps its exact direction; all alternatives obey enclosure edges.
	for angle in [0.0,0.85,-0.85,1.57,-1.57,2.25,-2.25]:
		var candidate := start+dir.rotated(Vector3.UP,angle)*step
		if angle==0.0:
			candidate = preferred
		if not safe_step(i,start,candidate):
			continue
		var acceptable := true
		var penalty := 0.0
		for j in local_animal_indices(i):
			if i==j or not same_habitat(i,j):
				continue
			var old := start.distance_to(animals[j].position)
			var distance := candidate.distance_to(animals[j].position)
			if not crisis.visits.is_empty() and crisis.treating(j):
				var visit:Dictionary=crisis.visits[crisis.id_at(j)]
				var spot:Vector3=visit.get("endpoint",animals[j].position)
				if (distance<1.65 and distance<old-.0001) or (candidate.distance_to(spot)<1.2 and candidate.distance_to(spot)<start.distance_to(spot)-.0001):
					acceptable=false
					break
			if distance < 0.62 and distance < old-0.0001:
				acceptable = false
				break
			if distance < 0.80:
				penalty += (0.80-distance)*0.35
		if not acceptable:
			continue
		var score := dir.dot((candidate-start).normalized())-penalty
		if score > best_score:
			best_score = score
			best = candidate
		if angle==0.0 and penalty<=0.0:
			break
	if best != start:
		var actual := best-start
		animal.rotation.y = rotate_toward(animal.rotation.y,atan2(-actual.z,actual.x),dt*5)
		animal.position = construction.grounded(best)
		preload("res://ParkAnimalMotion.gd").align_shadow(animal,construction)
		animate(i,"run" if running else "walk",actual.length()/maxf(.001,visual_dt))
	else:
		animate(i,"idle")
	return false

func near_companion(i: int,j: int) -> bool:
	if j<0 or not same_habitat(i,j) or animals[i].position.distance_to(animals[j].position)>1.45:
		return false
	if preload("res://ParkSpecies.gd").MARINE.has(population.records[i].species):
		var c:Vector2i=construction.cell(animals[i].position)
		var d:Vector2i=construction.cell(animals[j].position)
		var cells:Dictionary=aquarium.space(habitats.region_at(c),population.records[i].species).cells
		return cells.has(c) and cells.has(d) and (c==d or Vector2(c-d).length()==1)
	return safe_step(i,animals[i].position,animals[j].position)

func use_food(i: int):
	var b = brains[i]
	if not valid_goal(i):
		b.reset()
		return
	if relocated[i]:
		var kind:=food_at(i,b.resource)
		food_supply(kind)[b.resource] -= 1
		if diet(i)=="mixed" or population.records[i].species=="red_panda":population.records[i]["last_food"]=kind
		if habitat_art.items.get(b.resource)=="puzzle_feeder":
			welfare.individuals[i].stress=maxf(0.0,welfare.individuals[i].stress-6.0)
			habitat_art.uses+=1
		construction_view.show_food(habitat_food,habitat_meat)
	else:
		stock -= 1
		sync_bowl()
	guide.tutorial.animal_event(i,"food")
	hunger[i] = minf(100,hunger[i]+38)
	eating[i] = 3.0
	b.intent = "food"
	b.state = "active"
	b.waypoints.clear()
	actions[i] = "低頭進食"
	animate(i,"eat")
	persist()

func behavior_tick(i: int,dt: float) -> String:
	var b = brains[i]
	b.social_cooldown = maxf(0,b.social_cooldown-dt)
	b.enrichment_cooldown=maxf(0,b.enrichment_cooldown-dt)
	if eating[i]>0:
		eating[i] = maxf(0,eating[i]-dt)
		b.state = "active"
		b.intent = "food"
		actions[i] = "低頭進食"
		animate(i,"eat")
		if eating[i]<=0:
			b.reset()
		return ""
	if not valid_goal(i):
		b.reset()
	b.reconsider -= dt
	if b.reconsider<=0:
		b.reconsider = 0.45
		decide_animal(i)
	if b.intent.is_empty():
		actions[i] = "休息"
		animate(i,"idle")
		return ""
	if b.intent == "social":
		b.remaining -= dt
		if b.remaining <= 0:
			b.social_cooldown = 5.0
			b.reset()
			return ""
		if near_companion(i,b.companion):
			b.state = "active"
			var diff := animals[b.companion].position-animals[i].position
			animals[i].rotation.y = rotate_toward(animals[i].rotation.y,atan2(-diff.z,diff.x),dt*5)
			actions[i] = "同伴理毛" if population.records[i].species in preload("res://ParkSpecies.gd").PRIMATES else "同伴互動"
			animate(i,"social")
			return "social"
		# Companion moves: at most one new route after completing the current one.
		if b.waypoints.is_empty():
			var time: float = b.remaining
			var j: int = b.companion
			var target: Variant = construction.cell(animals[j].position) if relocated[i] else animals[j].position
			plan_goal(i,"social",target,j)
			b.remaining = time
	if b.intent in ["herd","avoid"]:
		b.remaining-=dt
		if b.remaining<=0:
			b.social_cooldown=7.0
			b.reset()
			return ""
		if b.intent=="herd" and near_companion(i,b.companion):
			b.waypoints.clear()
			b.state="active"
			actions[i]={"parent":"靠近親代","parent_care":"照護幼獸","gather":"重新聚集","group_rest":"集體休息","group_forage":"群體覓食","follow":"結伴移動"}.get(b.activity,"跟隨同類")
			animate(i,"rest" if b.activity=="group_rest" else "forage" if b.activity=="group_forage" else "social")
			return "social"
		if b.intent=="herd" and b.waypoints.is_empty():
			var time: float=b.remaining
			var activity: String=b.activity
			var j: int=b.companion
			plan_goal(i,"herd",ecology.target(i,animals[j].position),j)
			b.remaining=time
			b.activity=activity
	if not b.waypoints.is_empty():
		b.state = "travel"
		actions[i] = {"food":"前往食物","water":"前往水槽","rest":"前往休息區","explore":"探索棲地","social":"接近同伴","enrich":"接近豐容設施","herd":"結伴移動","avoid":"迴避衝突"}.get(b.intent,"四處走動")
		if b.intent=="explore":
			if b.activity=="run" and (welfare.individuals[i].energy<55 or crisis.ill(i)):
				b.activity="patrol" if diet(i)=="meat" else "browse"
			actions[i]={"patrol":"巡視領域","browse":"探索棲地","run":"短距離奔跑"}.get(b.activity,"探索棲地")
		if reached_care_waypoint(i,b.waypoints[0],b.waypoints.size()==1) or move_animal(i,b.waypoints[0],dt):
			b.waypoints.pop_front()
		else:
			return ""
		if not b.waypoints.is_empty():
			return ""
	b.state = "active"
	match b.intent:
		"herd":
			actions[i]="跟隨同類"
			animate(i,"social")
		"avoid":
			actions[i]="迴避衝突"
			animate(i,"alert")
		"enrich":
			var bathing:bool=habitat_art.items.get(b.resource)=="wallow"
			actions[i]="浸水休息" if bathing else "探索豐容設施"
			animate(i,"rest" if bathing else "forage")
			habitat_art.interaction(i,b.resource,dt)
			b.remaining-=dt
			if b.remaining<=0:
				b.enrichment_cooldown=22.0
				habitat_art.uses+=1
				b.reset()
			return "enrich"
		"food":
			use_food(i)
		"water":
			actions[i] = "飲水"
			animate(i,"drink")
			return "water"
		"rest":
			actions[i] = "休息"
			animate(i,"rest")
			return "rest"
		"explore","idle":
			if b.intent == "explore":
				b.intent = "idle"
				b.remaining = b.rng.randf_range(1.0,2.8)
				b.activity="forage" if diet(i)=="plant" else "alert"
			b.remaining -= dt
			if b.activity=="threat" and b.companion>=0 and same_habitat(i,b.companion):
				var d:Vector3=animals[b.companion].position-animals[i].position
				animals[i].rotation.y=rotate_toward(animals[i].rotation.y,atan2(-d.z,d.x),dt*3.0)
			actions[i] = "尋找食物：食槽已空" if hunger[i]<58 and food_source(i)==null else {"forage":"嗅聞地面","alert":"觀察周圍","relax":"短暫休息","group_rest":"集體休息","group_forage":"群體覓食","threat":"領域對峙"}.get(b.activity,"休息")
			animate(i,{"forage":"forage","alert":"alert","relax":"rest","group_rest":"rest","group_forage":"forage","threat":"alert"}.get(b.activity,"idle"))
			if b.remaining<=0:
				if b.activity in ["group_rest","group_forage"]: b.social_cooldown=7.0
				b.reset()
	return ""

func step_animal(i: int,dt: float):
	if crisis.escaped(i):
		aviary.release(population.records[i].id)
		arboreal.release(population.records[i].id)
		wetland.release(population.records[i].id)
		crisis.move_escaped(i,dt)
		return
	var pace:=.85 if challenge.id.is_empty() and not sandbox else 1.0
	hunger[i] = maxf(0,hunger[i]-dt*pace*population.profile(population.records[i]).rate)
	var needs := habitat_needs(i)
	var care:bool=crisis.treating(i)
	var marine:Variant="medical" if care else aquarium.step_animal(i,dt)
	var flying:Variant=aviary.step_animal(i,dt) if marine==null else null
	var aquatic:Variant=wetland.step_animal(i,dt) if marine==null and flying==null else null
	var tree:Variant=arboreal.step(i,dt) if marine==null and aquatic==null and flying==null else null
	var active:String=str(marine) if marine!=null else str(flying) if flying!=null else str(aquatic) if aquatic!=null else behavior_tick(i,dt) if tree==null else str(tree)
	var record:Dictionary=population.records[i]
	if care:
		actions[i]=crisis.phase(i)
		animate(i,"idle")
	elif flying==null and record.species in preload("res://ParkSpecies.gd").PHASE244:
		if aviary.use_bath(i,dt):active="water"
		var night:bool=economy.day_time>economy.DAY_SECONDS*.65
		if record.species=="indian_peafowl" and record.sex=="M" and population.records.any(func(r):return r.mate==record.id and r.court>0):animate(i,"court")
		elif active=="rest" and record.species in ["barn_owl","north_island_kiwi"] and not night:animate(i,"rest")
		elif not record.pregnancy.is_empty() and active=="rest":animate(i,"nest")
	var visual:Node3D=animals[i].get_meta("motion_model")
	var bathing:bool=active=="enrich" and habitat_art.items.get(brains[i].resource)=="wallow"
	var hop:float=absf(sin(float(elapsed)*7.0))*.19 if population.records[i].species=="red_kangaroo" and players[i].current_animation in ["walk","run"] else 0.0
	var deck:=0.0
	if animals[i].has_meta("deck_offset"):
		deck=animals[i].get_meta("deck_offset")
		animals[i].remove_meta("deck_offset")
	visual.position.y=move_toward(visual.position.y,float(visual.get_meta("base_y",0.0))+deck-(.20 if bathing else 0.0)+hop+rainforest.pose(i,active,dt),dt*2.5)
	var weather:Dictionary=climate.animal(i) if climate.active() else {}
	welfare.advance(i,dt,hunger[i],needs.x,needs.y,active=="water",active in ["rest","tree_rest"],active in ["social","enrich","tree_rest","wet_activity","flight"],staff.cleanliness(i),ecology.report(i).score,float(population.records[i].genes.get("adaptation",.5)),population.care_stress(i),float(population.profile(population.records[i]).get("water_rate",1.0))*float(weather.get("water",1.0))*pace,float(weather.get("energy",1.0))*pace,float(weather.get("damage",0.0)))
	if brains[i].intent=="explore" and players[i].current_animation=="run":
		welfare.individuals[i].energy=maxf(0.0,welfare.individuals[i].energy-dt*.28)
	if not relocated[i] and active in ["water","rest"] and not guide.tutorial.opening.is_empty():guide.tutorial.animal_event(i,active)
	if relocated[i] and active in ["water","rest"] and brains[i].resource is Vector2i:
		staff.wear(brains[i].resource,dt)
		if active=="water": staff.use_water(brains[i].resource,dt)
		guide.tutorial.animal_event(i,active)

func animate(i: int, clip: String, actual_speed:float=-1.0):
	if rainforest!=null:clip=rainforest.motion_clip(i,clip)
	var semantic:=clip
	clip=preload("res://ParkAnimalExpression.gd").choose(self,i,clip)
	var player:AnimationPlayer=players[i]
	if not player.has_animation(clip):return
	var previous:=player.current_animation
	var previous_semantic:String=animals[i].get_meta("motion_semantic",previous)
	if previous!=clip:
		var phase:=0.0
		var sync_gait:bool=previous in ["walk","run"] and clip in ["walk","run"]
		if sync_gait:phase=fposmod(player.current_animation_position,maxf(.01,player.current_animation_length))/maxf(.01,player.current_animation_length)
		var blend:float=.12 if clip in ["eat","drink"] else .24 if sync_gait else .30
		player.play(clip,blend)
		if sync_gait:player.seek(phase*player.get_animation(clip).length,false)
	var rate:float=preload("res://ParkAnimalMotion.gd").playback_rate(semantic)
	if actual_speed>=0 and semantic in ["walk","run"]:
		var nominal:float=float(population.profile(population.records[i]).speed)*(1.55 if semantic=="run" else 1.0)
		if population.records[i].species=="capybara":nominal=1.2
		if animals[i].has_meta("gait_cycle_m") and clip==semantic:
			# Advance one cycle per stride. This changes pose timing only.
			var stride:Vector2=animals[i].get_meta("gait_cycle_m")
			var rig_model:Node3D=animals[i].get_meta("motion_model")
			var metres:float=(stride.y if clip=="run" else stride.x)*animals[i].scale.x*rig_model.scale.z
			rate=actual_speed*player.current_animation_length/maxf(.01,metres)
		else:
			rate*=clampf(actual_speed/maxf(.1,nominal)/maxf(.45,animals[i].scale.x),.25,2.2)
		if previous_semantic==semantic:rate=lerpf(float(animals[i].get_meta("motion_rate",rate)),rate,.22)
	animals[i].set_meta("motion_semantic",semantic)
	animals[i].set_meta("motion_rate",rate)
	player.speed_scale=0.0 if clock.suspended else float(clock.speed)*rate
	var partner:int=-1
	if semantic=="social" and near_companion(i,brains[i].companion):partner=population.records[brains[i].companion].id
	if previous!=clip or animals[i].get_meta("last_action","")!=actions[i]:
		preload("res://ParkAnimalExpression.gd").record(animals[i],elapsed,actions[i],clip,partner)
		animals[i].set_meta("last_action",actions[i])

func toggle_view():
	set_view(not watching)
	draw_buttons()
	refresh()

func set_view(close: bool):
	close=close and not animals.is_empty()
	inspecting=false
	if close:camera_control.fitted_distance=0.
	if close and selected >= 0:
		subject = selected
	camera_control.set_view(close, animals[subject] if not animals.is_empty() else null)
	if close: frame_subject()
	elif aquarium!=null:aquarium.clear_sightline()
	if ux:ux.sync_view()
	info = "拖曳環繞動物，雙指縮放與旋轉。" if close else "拖曳園區，雙指縮放與旋轉。點選動物可查看飽足與行為。"

func reset_observation():
	if not watching:return
	gesture.reset()
	frame_subject()

func inspect_subject():
	inspecting=not inspecting
	selected=subject
	refresh()

func next_subject():
	if not animals.is_empty():select_animal((subject+1)%animals.size())

func frame_subject():
	camera_control.manual_orbit=false
	camera_control.orbit=-.55
	camera_control.eye_height=.25
	if subject<0 or subject>=animals.size(): return
	var length: float=population.profile(population.records[subject]).length*animals[subject].scale.x
	var height: float=float(animals[subject].get_meta("focus_height",.48))*animals[subject].scale.x
	camera_control.eye_distance=clampf(maxf(length*1.95,height*3.2),.12 if rainforest.S.EXHIBIT.has(population.records[subject].species) else 2.6,11.5)
	camera_control.close_max=12.0
	if animals[subject].has_meta("small_swimmer"):
		# Start the camera inside the connected tank, away from its corner posts.
		var size_px:=get_viewport().get_visible_rect().size
		var distance:=length*1.9/minf(1.,size_px.x/size_px.y)
		camera_control.eye_distance=distance
		camera_control.eye_height=.08
		var best:=-INF
		var origin:Vector3=animals[subject].position
		for j in 16:
			var angle:=j*TAU/16.
			var direction:=Vector3(cos(angle),0,sin(angle))
			var score:=absf(cos(angle+animals[subject].rotation.y))
			for step in range(1,9):
				var cell:Vector2i=construction.cell(origin+direction*distance*step/8.)
				if not aquarium.tanks.has(cell) or aquarium.bottom(cell)>origin.y or aquarium.ceiling(cell)<origin.y+height:break
				score+=1.
			if score>best:
				best=score
				camera_control.orbit=angle
	if animals[subject].has_meta("gait_cycle_m"):
		# Leave vertical room for both mobile HUD strips and the near limbs.
		var screen:=get_viewport().get_visible_rect().size
		var aspect:=screen.x/screen.y
		var distance:=maxf(height*(7.65 if aspect>1 else 5.55),length*1.64/minf(1.,aspect))
		if animals[subject].has_meta("wing_span"):
			distance=maxf(distance,2.2)
			animals[subject].set_meta("ground_distance",distance)
		camera_control.eye_distance=distance
		camera_control.close_max=maxf(12.,distance*1.35)
		# Prefer an unobstructed view from inside the enclosure on initial
		# selection. Manual orbit remains free after framing.
		var origin:Vector3=animals[subject].position
		var home:int=habitats.region_at(construction.cell(origin))
		if home>=0:
			var best_score:=-INF
			var best_angle:float=camera_control.orbit
			for j in 16:
				var angle:float=camera_control.orbit+j*TAU/16.
				var direction:=Vector3(cos(angle),0,sin(angle))
				var score:float=.4*absf(sin(angle+animals[subject].rotation.y))+.2*cos(angle-camera_control.orbit)
				for step in range(1,9):
					if habitats.region_at(construction.cell(origin+direction*float(step)*.5))!=home:break
					score+=1.
				if score>best_score:
					best_score=score
					best_angle=angle
			camera_control.orbit=best_angle
	camera_control.fitted_distance=camera_control.eye_distance
	track_subject(-1.,true)

func track_subject(delta:float=-1.0,initial:=false):
	if subject>=0 and subject<animals.size():
		if animals[subject].has_meta("swimmer_span") and aquarium.visiting==null:
			camera_control.avoid_swimmers(animals[subject],animals,delta,initial)
		camera_control.track(animals[subject],delta)
		if aquarium!=null:aquarium.clear_sightline(animals[subject])

func zoom(factor: float):
	camera_control.zoom(factor)
	guide.camera_action("zoom")
	if watching:
		track_subject()

func toggle_shadows():
	sun.shadow_enabled=not sun.shadow_enabled
	shadow_button.text="陰影 開" if sun.shadow_enabled else "陰影 關"

func locate_entrance():
	if entrance==null:return
	camera_control.center=construction.cell_world(entrance.start)+Vector3(3,0,0)
	camera_control.overview_size=21.0
	camera_control.heading=2.2
	set_view(false)
	refresh()

func retry_entrance():
	if not visitors.is_empty():
		info="請先等遊客離園再遷移入口。"
		refresh()
		return
	if entrance.migrate():
		landscape.rebuild_entry()
		construction_view.rebuild()
		info="入口已免費遷移至園區邊界。"
		persist()
	else:info="原入口保留；請清理西側通道後重試。"
	refresh()

func fit_park():
	guide.camera_action("overview")
	var area:=AABB(Vector3(-12,0,-4),Vector3(24,0,10))
	for c in construction.paths.keys()+construction.entrance_cells.keys():
		area=area.expand(construction.cell_world(c))
	for c in construction.decks:
		area=area.expand(construction.walk_world(c))
	for c in construction.modules.keys()+construction.painted.keys():
		area=area.expand(construction.cell_world(c))
	for e in construction.fences:
		area=area.expand(construction.edge_center(e))
	camera_control.center=area.get_center()
	var span:=0.0
	for x in [area.position.x,area.end.x]:
		for z in [area.position.z,area.end.z]:
			var d: Vector3=Vector3(x,0,z)-camera_control.center
			span=maxf(span,absf(d.dot(Vector3(cos(camera_control.heading),0,sin(camera_control.heading))))*.64)
			span=maxf(span,absf(d.dot(Vector3(-sin(camera_control.heading),0,cos(camera_control.heading))))*.55)
	camera_control.overview_size=clampf(span*2+8,14,60.0 if construction.size_index==0 else camera_control.bounds.size.x*1.4)
	set_view(false)
	draw_buttons()
	refresh()

func rotate_camera():
	camera_control.rotate_view()
	guide.camera_action("rotate")
	if watching:
		track_subject()

func visible_animal() -> bool:
	for i in animals.size():
		if relocated[i]:
			continue
		var animal := animals[i]
		if absf(animal.position.x-VIEW.x) <= 1.3 and animal.position.z >= 0.9:
			return true
	return false

func step_visitors(dt: float):
	guests.step(dt)

func persist():
	if challenge.is_story() and (challenge.career.seeding or not challenge.career.ready):return
	if preview_session or (is_instance_valid(performance_mode) and is_instance_valid(performance_mode.benchmark)):return
	progress.evaluate()
	var file := ConfigFile.new()
	for key in ["cash","ledger","stock","site","hunger","elapsed","arrival","eating"]:
		file.set_value("park",key,get(key))
	file.set_value("park","construction",construction.snapshot())
	file.set_value("park","capacity",capacity.snapshot())
	if entrance!=null:file.set_value("park","entrance_route",entrance.route_cells)
	file.set_value("park","welfare",welfare.snapshot())
	file.set_value("park","staff",staff.snapshot())
	file.set_value("park","animal_rng",brains.map(func(b): return b.rng.state))
	file.set_value("park","relocated",relocated)
	file.set_value("park","habitat_food",habitat_food)
	file.set_value("park","habitat_meat",habitat_meat)
	file.set_value("park","habitat_eucalyptus",habitat_eucalyptus)
	file.set_value("park","specialist_food",specialist_food)
	file.set_value("park","positions", animals.map(func(a):return a.position))
	file.set_value("park","population",population.snapshot())
	file.set_value("park","guest_sim",guests.snapshot())
	file.set_value("park","transport",transport.snapshot())
	file.set_value("park","economy",economy.snapshot())
	file.set_value("park","research",research.snapshot())
	file.set_value("park","crisis",crisis.snapshot())
	file.set_value("park","ecology",ecology.snapshot())
	file.set_value("park","habitat_art",habitat_art.snapshot())
	file.set_value("park","wetland",wetland.snapshot())
	file.set_value("park","aviary",aviary.snapshot())
	file.set_value("park","aquarium",aquarium.snapshot())
	file.set_value("park","rainforest",rainforest.snapshot())
	file.set_value("park","climate",climate.snapshot())
	file.set_value("park","tutorial_step",guide.step)
	file.set_value("park","tutorial_v2",guide.tutorial.snapshot())
	file.set_value("park","progress",progress.snapshot())
	if not challenge.id.is_empty():file.set_value("park","challenge",challenge.snapshot())
	if not slot_mode.is_empty():
		SAVE_SLOTS.stamp(file,slot_mode,slot_name)
		save_error=not SAVE_SLOTS.atomic(file,save_path)
	else:
		save_error = file.save(save_path) != OK

func restore():
	var file := ConfigFile.new()
	if file.load(save_path)!=OK:
		return
	var saved_construction:Variant=file.get_value("park","construction",{})
	if not challenge.id.is_empty() and saved_construction is Dictionary:saved_construction["size_index"]=0
	construction.restore(saved_construction)
	capacity.restore(file.get_value("park","capacity",{}))
	guide.tutorial.restore(file.get_value("park","tutorial_v2",{}))
	if population.restore(file.get_value("park","population",{})):
		for a in animals:
			a.queue_free()
		animals.clear()
		players.clear()
		brains.clear()
		hunger.clear()
		eating.clear()
		actions.clear()
		relocated.clear()
		welfare.individuals.clear()
		for r in population.records:
			append_individual(r,Vector3.ZERO,false)
	for key in ["cash","ledger","stock","site","elapsed","arrival"]:
		set(key,file.get_value("park",key,get(key)))
	for key in ["hunger","eating"]:
		var values: Variant=file.get_value("park",key,get(key))
		if values is Array and values.size()==animals.size() and values.all(func(v):return v is float or v is int):
			set(key,values)
	entrance_saved=file.get_value("park","entrance_route",[])
	welfare.restore(file.get_value("park","welfare",{}))
	habitats.rebuild()
	var saved_relocated = file.get_value("park","relocated",[])
	if saved_relocated is Array and saved_relocated.size() == animals.size():
		for i in animals.size():
			relocated[i] = saved_relocated[i] == true
	var saved_food = file.get_value("park","habitat_food",{})
	if saved_food is Dictionary:
		for c in saved_food:
			if c is Vector2i and saved_food[c] is int and saved_food[c] > 0:
				habitat_food[c] = saved_food[c]
	var saved_meat = file.get_value("park","habitat_meat",{})
	if saved_meat is Dictionary:
		for c in saved_meat:
			if c is Vector2i and saved_meat[c] is int and saved_meat[c]>0:
				habitat_meat[c]=saved_meat[c]
	var saved_leaves:Variant=file.get_value("park","habitat_eucalyptus",{})
	if saved_leaves is Dictionary:
		for c in saved_leaves:
			if c is Vector2i and saved_leaves[c] is int and saved_leaves[c]>0:
				habitat_eucalyptus[c]=saved_leaves[c]
	var saved_special:Variant=file.get_value("park","specialist_food",{})
	if saved_special is Dictionary:
		for kind in specialist_food:
			var supply:Variant=saved_special.get(kind,{})
			if supply is Dictionary:
				for c in supply:
					if c is Vector2i and supply[c] is int and supply[c]>0:specialist_food[kind][c]=supply[c]
	var positions: Variant=file.get_value("park","positions",animals.map(func(a):return a.position))
	for i in animals.size():
		animals[i].position=positions[i] if positions is Array and i<positions.size() and positions[i] is Vector3 else starter_birth_slot(i)
		animals[i].position=construction.grounded(animals[i].position)
		preload("res://ParkAnimalMotion.gd").align_shadow(animals[i],construction)
		population.apply_traits(i)
	for egg in population.eggs:
		if egg.relocated and not habitats.usable(habitats.region_at(construction.cell(egg.position))):
			egg.relocated=false
			egg.position=starter_birth_slot(egg.child.id)
		population.draw_egg(egg)
	crisis.restore(file.get_value("park","crisis") if file.has_section_key("park","crisis") else null)
	habitat_art.restore(file.get_value("park","habitat_art") if file.has_section_key("park","habitat_art") else null)
	reconcile_habitats()
	# Reconstruct already-saved civic routes before restoring users of those roads.
	if entrance_saved is Array and not entrance_saved.is_empty():
		var gs:Variant=file.get_value("park","guest_sim",{})
		if gs is Dictionary:
			for key in ["facilities","platforms"]:
				if gs.get(key) is Dictionary:
					for c in gs[key]:entrance.additional_blocked[c]=true
		var local_staff:Variant=file.get_value("park","staff",{})
		if local_staff is Dictionary and local_staff.get("logistics") is Dictionary:
			for c in local_staff.logistics:entrance.additional_blocked[c]=true
		entrance.migrate(entrance_saved)
		entrance.additional_blocked.clear()
	if saved_construction is Dictionary:construction.restore_advanced(saved_construction.get("advanced",{}));staff.route_cache.clear();guests.rebuild_network()
	staff.restore(file.get_value("park","staff",{}))
	crisis.restore_visits()
	var saved_rng = file.get_value("park","animal_rng",[])
	if saved_rng is Array and saved_rng.size()==brains.size():
		for i in brains.size():
			if saved_rng[i] is int:
				brains[i].rng.state = saved_rng[i]
	guests.restore(file.get_value("park","guest_sim") if file.has_section_key("park","guest_sim") else null,file.get_value("park","guests",[]))
	wetland.restore(file.get_value("park","wetland",{}))
	wetland.reconcile()
	wetland.recover()
	aviary.restore(file.get_value("park","aviary",{}))
	aviary.reconcile()
	aquarium.restore(file.get_value("park","aquarium",{}))
	staff.reconcile_aquatic_waste()
	rainforest.restore(file.get_value("park","rainforest",{}))
	for i in animals.size():
		if population.records[i].species in preload("res://ParkSpecies.gd").PHASE244 and relocated[i] and construction.wet_cells.has(construction.cell(animals[i].position)):aviary.ground(i)
	population.reconcile_nests()
	guests.refresh_views()
	economy.restore(file.get_value("park","economy",{}))
	climate.restore(file.get_value("park","climate",{}))
	transport.restore(file.get_value("park","transport",{}))
	research.restore(file.get_value("park","research") if file.has_section_key("park","research") else null)
	progress.restore(file.get_value("park","progress",{}))
	ecology.restore(file.get_value("park","ecology",{}))
	challenge.restore(file.get_value("park","challenge",{}))

func _notification(what):
	if not is_node_ready() or loading_cover or camera_control == null:
		return
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		clock.suspended = true
		ui_touches.clear()
		gesture.reset()
		set_speed(clock.speed)
		persist()
	elif what in [NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_RESUMED]:
		clock.suspended = false
		set_speed(clock.speed)

func tap(p: Vector2):
	if is_instance_valid(guide):p=guide.marker_tap(p)
	if is_instance_valid(transport) and transport.active:
		transport.tap(camera_control.project_ground(p));return
	if is_instance_valid(advanced_build) and advanced_build.active:
		advanced_build.tap(camera_control.project_ground(p));return
	if habitat_art.active:
		habitat_art.tap(camera_control.project_ground(p))
		return
	if crisis.active:
		return
	if research.active:
		research.tap(camera_control.project_ground(p))
		return
	if market.active:
		market.tap(camera_control.project_ground(p))
		return
	if account:
		return
	if guest_mode:
		if guest_build.is_empty():guest_tap(p)
		else:preview_guest(p)
		return
	if staff_mode:
		select_staff_zone(camera_control.project_ground(p))
		return
	if habitat_mode:
		select_habitat(camera_control.project_ground(p))
		return
	if not build_mode.is_empty():
		construction_tap(camera_control.project_ground(p))
		return
	var hit := -1
	var best := 1.0
	for i in animals.size():
		var focus:=animal_focus_point(i)
		if camera.is_position_behind(focus):
			continue
		var center:=camera.unproject_position(focus)
		var length: float=population.profile(population.records[i]).length*animals[i].scale.x
		var side:=camera.unproject_position(focus+camera.global_transform.basis.x*length*.44)
		var radius:=clampf(side.distance_to(center),35.0,90.0)
		var distance := center.distance_to(p)/radius
		if distance<best:
			hit = i
			best = distance
	if hit >= 0:
		select_animal(hit)
		if not watching:
			set_view(true)
			draw_buttons()
	elif not watching and camera_control.project_ground(p).distance_to(VIEW)<1.2:
		show_view()
	refresh()

func animal_focus_point(i: int) -> Vector3:
	return animals[i].global_position+Vector3.UP*maxf(.25,float(animals[i].get_meta("focus_height",.48))*animals[i].scale.y)

func pan(delta: Vector2):
	camera_control.pan(delta)
	if delta.length()>1: guide.camera_action("pan")
	if watching:
		track_subject(0.)

func transform_pair(factor:float, turn:float):
	camera_control.transform_pair(factor,turn)
	if watching:track_subject(0.)
	if guide.step==0:
		if absf(factor-1.)>.001:guide.camera_action("zoom")
		if absf(turn)>.002:guide.camera_action("rotate")

func _input(e: InputEvent):
	if not is_instance_valid(guide):return
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		if e is InputEventScreenTouch and (not e.pressed or e.canceled):
			ui_touches.erase(e.index)
		if guide.modal not in ["","advanced_build","transport"]:
			gesture.reset()
			return
		if e is InputEventScreenTouch and e.pressed and gesture.touches.is_empty():
			if not ui_touches.is_empty() or ui_has_point(e.position):
				ui_touches[e.index]=true
				return
		elif not gesture.touches.has(e.index) and not (e is InputEventScreenTouch and e.pressed):
			return
		# The first scene contact owns the sequence, even over buttons.
		gesture.handle(e,scene_tap,pan,zoom,transform_pair)
		get_viewport().set_input_as_handled()
	elif e is InputEventMouse and e.device!=InputEvent.DEVICE_ID_EMULATION and gesture.mouse_down and ui_has_point(e.position):
		gesture.reset()

func scene_tap(pos:Vector2):
	if not photo_mode and not ui_has_point(pos):tap(pos)

func ui_has_point(p: Vector2) -> bool:
	for child in ui.get_children():
		if child is Control and child.is_visible_in_tree() and child.mouse_filter!=Control.MOUSE_FILTER_IGNORE and child.get_global_rect().has_point(p):
			return true
	return false

func _unhandled_input(e: InputEvent):
	if is_instance_valid(guide) and not guide.modal.is_empty() and guide.modal not in ["advanced_build","transport"]: return
	if e is InputEventScreenTouch or e is InputEventScreenDrag:return
	if e is InputEventMouseButton or e is InputEventMouseMotion:
		if ui_has_point(e.position):
			return
	if photo_mode:
		gesture.handle(e, func(_p):pass, pan, zoom)
	else:
		gesture.handle(e, tap, pan, zoom)

func change_challenge(key:String)->bool:
	if not slot_mode.is_empty():
		return return_home()
	if save_path not in [SAVE,SANDBOX_SAVE,challenge.path(challenge.id)]:
		return false
	if not key.is_empty() and not challenge.SCENARIOS.has(key):return false
	persist()
	if save_error:return false
	session_sandbox=false
	session_challenge=key
	get_tree().reload_current_scene.call_deferred()
	return true

func switch_mode():
	if not slot_mode.is_empty():
		return_home()
		return
	if save_path not in [SAVE,SANDBOX_SAVE,challenge.path(challenge.id)]:
		return
	persist()
	if save_error:
		return
	session_challenge=""
	session_sandbox=not sandbox
	get_tree().reload_current_scene.call_deferred()

func apply_park_bounds():
	var extension:float=(construction.upper()-construction.MAX)*construction.CELL
	camera_control.bounds=Rect2(PARK_BOUNDS.position,PARK_BOUNDS.size+Vector2.ONE*extension)
	ground.position.x=extension*.5
	ground.position.z=extension*.5
	ground.scale.x=260+extension
	ground.scale.z=260+extension

func expand_park(index:int)->bool:
	if not capacity.can_expand(index):return false
	var price:int=capacity.land_price(index)
	if not sandbox and cash<price:return false
	if not construction.expand(index):return false
	if not sandbox:
		cash-=price
		ledger[2]+=price
	apply_park_bounds()
	habitats.rebuild()
	staff.route_cache.clear()
	guests.rebuild_network()
	ecology.invalidate()
	terrain_editor.rebuild()
	construction_view.refresh_grid()
	construction_view.rebuild()
	if is_instance_valid(landscape):landscape.free()
	landscape=preload("res://ParkLandscape.gd").new(self)
	add_child(landscape)
	persist()
	refresh()
	return true

func return_home()->bool:
	if not preview_session:
		persist()
		if save_error:
			info="存檔失敗，保留目前園區，請再試一次。"
			refresh()
			return false
	session_slot.clear()
	session_sandbox=false
	session_challenge=""
	get_tree().change_scene_to_file.call_deferred("res://ParkTitle.tscn")
	return true

func install_photo():
	var home:=Button.new()
	home.text="主選單"
	home.custom_minimum_size=Vector2(88,44)
	ux.settings_row.add_child(home)
	home.pressed.connect(return_home)
	var photo:=Button.new()
	photo.text="攝影觀賞"
	photo.custom_minimum_size=Vector2(100,44)
	ux.settings_row.add_child(photo)
	photo.pressed.connect(toggle_photo)
	var layer:=CanvasLayer.new()
	layer.layer=4
	add_child(layer)
	photo_exit=Button.new()
	photo_exit.theme=ui.theme
	photo_exit.text="返回園區"
	photo_exit.custom_minimum_size=Vector2(110,48)
	layer.add_child(photo_exit)
	photo_exit.position=Vector2(12+ux.safe.x,12+ux.safe.y)
	photo_exit.pressed.connect(toggle_photo)
	photo_exit.hide()

func toggle_photo():
	if not photo_mode and (not guide.modal.is_empty() or ux.active_mode() or is_instance_valid(performance_mode.benchmark)):
		info="請先關閉目前視窗或施工工具。"
		refresh()
		return
	photo_mode=not photo_mode
	gesture.reset()
	ui.visible=not photo_mode
	photo_exit.visible=photo_mode
