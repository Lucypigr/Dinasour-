extends "res://Habitat.gd"

const SAVE := "user://pond-v1.cfg"
const NAMES = ["栗子","阿栗"]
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
var clock := preload("res://ParkClock.gd").new()
var camera_control: RefCounted
var gesture := preload("res://ParkInput.gd").new()
var refresh_timer := 0.0
var speed_buttons: Array[Button] = []
var stats := Label.new()
var debug_stats := Label.new()
var save_path := SAVE
var save_error := false
var banner := Label.new()
var summary := Label.new()
var buttons := HBoxContainer.new()
var ui := Control.new()
var info := "選擇食槽位置，讓水豚靠近觀景步道。"
var account := false
var construction := preload("res://ParkConstruction.gd").new()
var construction_view: Node3D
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


func _ready():
	super()
	camera_control = preload("res://ParkCamera.gd").new(camera, PARK_BOUNDS)
	construction_view = preload("res://ParkConstructionView.gd").new(construction)
	add_child(construction_view)
	restore()
	construction_view.rebuild()
	if site >= 0:
		info = "補料後觀察水豚。"
	build_ui()
	set_view(false)
	sync_bowl()
	draw_buttons()
	refresh()

func build_ui():
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var theme := Theme.new()
	var font := FontFile.new()
	font.data = Marshalls.base64_to_raw(preload("res://ParkFont.gd").DATA).decompress(preload("res://ParkFont.gd").SIZE, FileAccess.COMPRESSION_DEFLATE)
	theme.default_font = font
	theme.default_font_size = 16
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("22372de6")
	panel.set_corner_radius_all(8)
	panel.content_margin_left = 8
	panel.content_margin_right = 8
	panel.content_margin_top = 4
	panel.content_margin_bottom = 4
	theme.set_stylebox("panel","PanelContainer",panel)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("40584c")
	normal.set_corner_radius_all(5)
	for state in ["normal","hover","pressed"]:
		var style := normal.duplicate() as StyleBoxFlat
		if state != "normal":
			style.bg_color = Color("5a7563")
		theme.set_stylebox(state,"Button",style)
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
	var header := HBoxContainer.new()
	lines.add_child(header)
	summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(summary)
	header.add_child(stats)
	banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lines.add_child(banner)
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
	controls.add_child(tools)
	for i in range(4):
		var b := Button.new()
		b.text = ["暫停", "1x", "2x", "3x"][i]
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(60, 40)
		tools.add_child(b)
		speed_buttons.append(b)
		b.pressed.connect(set_speed.bind(i))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tools.add_child(spacer)
	var rotate := Button.new()
	rotate.text = "旋轉"
	rotate.custom_minimum_size = Vector2(74, 40)
	rotate.pressed.connect(rotate_camera)
	tools.add_child(rotate)
	controls.add_child(buttons)
	buttons.add_theme_constant_override("separation", 4)
	debug_stats.visible = OS.is_debug_build() and OS.get_cmdline_user_args().has("--park-debug")
	lines.add_child(debug_stats)
	set_speed(1)

func button(title: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = title
	b.custom_minimum_size = Vector2(64, 40)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(b)
	b.pressed.connect(action)
	return b

func draw_buttons():
	for child in buttons.get_children():
		buttons.remove_child(child)
		child.queue_free()
	confirm_build = null
	if not build_mode.is_empty():
		button("步道", select_build_mode.bind("path")).disabled = build_mode == "path"
		button("圍欄", select_build_mode.bind("fence")).disabled = build_mode == "fence"
		button("拆除", select_build_mode.bind("remove")).disabled = build_mode == "remove"
		confirm_build = button("確認 %d" % int(build_plan.get("price",0)), apply_construction)
		confirm_build.disabled = not build_plan.get("valid",false) or cash < build_plan.get("price",0)
		button("取消", cancel_construction)
		button("返回", exit_construction)
		return
	if site < 0:
		if preview < 0:
			button("近側食槽",choose.bind(0))
			button("遠側食槽",choose.bind(1))
		else:
			button("確認 −60",build)
			button("取消",choose.bind(-1))
	else:
		button("補料 −12",feed)
	button("自由建造",enter_construction)
	button("觀景範圍",show_view)
	button("帳本",show_book)
	button("回到全園" if watching else "近看水豚",toggle_view)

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
	build_mode = mode
	cancel_construction()

func cancel_construction():
	build_anchored = false
	build_end_selected = false
	build_plan = {}
	construction_view.clear_preview()
	match build_mode:
		"path": info = "步道每格 4 元。點選起點，再選終點；確認建造。"
		"fence": info = "圍欄每段 6 元。點選兩個格線交點；確認建造。"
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
	else:
		var point: Vector2i = construction.cell(p) if build_mode == "path" else construction.vertex(p)
		if not build_anchored or build_end_selected:
			build_anchor = point
			build_anchored = true
			build_end_selected = false
		else:
			build_end_selected = true
		build_plan = construction.path_preview(build_anchor,point) if build_mode == "path" else construction.fence_preview(build_anchor,point)
	var anchor: Vector3 = construction.cell_world(build_anchor) if build_mode == "path" else construction.vertex_world(build_anchor)
	var price: int = build_plan.get("price",0)
	construction_view.preview(build_plan,anchor,build_anchored,cash >= price)
	if build_mode == "fence" and not build_end_selected:
		info = "已選起點，請選圍欄終點。"
	elif not build_plan.get("valid",false):
		info = "此處不可建造或拆除（保護區、重疊或超出範圍）。"
	elif cash < price:
		info = "資金不足：需要 %d 元。" % price
	elif build_mode == "remove":
		info = "確認拆除 1 個設施，不退費。"
	else:
		info = "預覽 %d 格／段，共 %d 元。確認後扣款。" % [build_plan.items.size(),price]
	draw_buttons()
	refresh()

func apply_construction():
	if not construction.commit(build_plan,cash):
		return
	var cost: int = build_plan.price
	cash -= cost
	ledger[2] += cost
	construction_view.rebuild()
	persist()
	cancel_construction()
	info = "已完成施工，支出 %d 元。" % cost if cost > 0 else "設施已拆除。"
	refresh()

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
		info = "已添加 3 份飼料。"
		persist()
	else:
		info = "資金不足或尚未建造食槽。"
	sync_bowl()
	refresh()

func sync_bowl():
	var index := site if site >= 0 else preview
	bowl.visible = index >= 0
	if bowl.visible:
		bowl.position = SITES[index]
	meal.visible = stock > 0

func show_view():
	marker.visible = not marker.visible
	selected = -1
	account = false
	info = "步道旁的亮色區內，遊客能看見水豚。" if marker.visible else "已收起觀景範圍。"
	refresh()

func show_book():
	account = not account
	selected = -1
	refresh()

func refresh():
	var headline := "現金 %d   ·   飼料 %d   ·   遊客 %d   ·   動物 %d" % [cash, stock, visitors.size(), animals.size()]
	if summary.text != headline:
		summary.text = headline
	var seconds := floori(elapsed)
	var time_text := "%02d:%02d  %s" % [seconds / 60, seconds % 60, "暫停" if clock.speed == 0 else str(clock.speed) + "x"]
	if stats.text != time_text:
		stats.text = time_text
	var detail := info
	if account:
		detail = "門票 +%d　捐款 +%d　建造 −%d　飼料 −%d" % ledger
	elif selected >= 0:
		detail = "%s　飽足 %d / 100　%s" % [NAMES[selected],roundi(hunger[selected]),actions[selected]]
	if is_instance_valid(confirm_build):
		confirm_build.disabled = not build_plan.get("valid",false) or cash < build_plan.get("price",0)
	var message := "儲存失敗，請確認瀏覽器空間。" if save_error else detail
	if banner.text != message:
		banner.text = message
	if debug_stats.visible:
		debug_stats.text = "FPS %d | Nodes %d | Draw %d" % [Engine.get_frames_per_second(), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)]

func set_speed(value: int):
	clock.set_speed(value)
	for i in speed_buttons.size():
		speed_buttons[i].set_pressed_no_signal(i == clock.speed)
	for player in players:
		player.speed_scale = 0.0 if clock.suspended else float(clock.speed)
	refresh()

func simulate(dt: float):
	elapsed += dt
	for i in animals.size():
		step_animal(i, dt)
	step_visitors(dt)

func _process(delta: float):
	if clock.suspended:
		return
	clock.advance(delta, simulate)
	if watching:
		track_subject()
	if clock.speed > 0:
		autosave += delta
		if autosave >= 3:
			autosave = 0
			persist()
	refresh_timer += delta
	if refresh_timer >= 0.15:
		refresh_timer = 0.0
		refresh()

func step_animal(i: int, dt: float):
	var animal := animals[i]
	hunger[i] = maxf(0,hunger[i]-dt*0.52)
	var target := Vector3.ZERO
	if eating[i] > 0:
		eating[i] -= dt
		animate(i,"eat")
		actions[i] = "低頭進食"
		return
	if hunger[i] < 58 and stock > 0 and site >= 0:
		target = SITES[site] + Vector3(-0.64,0,0.24*i)
		actions[i] = "前往食槽"
		if animal.position.distance_to(target) < 0.18:
			animal.rotation.y = atan2(-(SITES[site].z-animal.position.z), SITES[site].x-animal.position.x)
			animate(i,"eat")
			stock -= 1
			hunger[i] = minf(100,hunger[i]+38)
			eating[i] = 3.0
			sync_bowl()
			persist()
			return
	else:
		var cycle := floori(elapsed/8)+i
		target = [Vector3(-2,0,-1),pool+Vector3(-1.5,0,0),Vector3(0.6,0,1),Vector3(-3,0,1.5)][cycle%4]
		actions[i] = "四處走動" if animal.position.distance_to(target)>0.2 else "休息"
		if hunger[i]<58:
			actions[i] = "尋找食物：食槽已空"
	var diff := target-animal.position
	diff.y = 0
	if diff.length()>0.12:
		animate(i,"walk")
		animal.rotation.y = rotate_toward(animal.rotation.y,atan2(-diff.z,diff.x),dt*5.0)
		animal.position = animal.position.move_toward(target,dt*1.2)
		animal.position.y = 0
	else:
		animate(i,"idle")
		animal.position.y = 0

func animate(i: int, clip: String):
	if players[i].current_animation != clip:
		players[i].play(clip,0.18)

func toggle_view():
	set_view(not watching)
	draw_buttons()
	refresh()

func set_view(close: bool):
	if close and selected >= 0:
		subject = selected
	camera_control.set_view(close, animals[subject])
	info = "拖曳環繞水豚，雙指縮放。" if close else "拖曳園區，雙指縮放。點選水豚可查看飽足與行為。"

func track_subject():
	camera_control.track(animals[subject])

func zoom(factor: float):
	camera_control.zoom(factor)
	if watching:
		track_subject()

func rotate_camera():
	camera_control.rotate_view()
	if watching:
		track_subject()

func visible_animal() -> bool:
	for animal in animals:
		if absf(animal.position.x-VIEW.x) <= 1.3 and animal.position.z >= 0.9:
			return true
	return false

func step_visitors(dt: float):
	arrival -= dt
	if arrival <= 0 and visitors.size()<12:
		arrival = 5
		var person := visitor()
		person.position = Vector3(-7,0,4.1)
		visitors.append({"node":person,"wait":0.0,"seen":0.0,"paid":false,"leave":false})
		cash += 4
		ledger[0] += 4
	for j in range(visitors.size()-1,-1,-1):
		var v: Dictionary = visitors[j]
		var person: Node3D = v.node
		var target := Vector3(8,0,4.1) if v.leave else VIEW
		person.position = person.position.move_toward(target,dt*1.5)
		if person.position.distance_to(target)>0.05:
			continue
		if v.leave:
			person.queue_free()
			visitors.remove_at(j)
			continue
		v.wait += dt
		v.seen = v.seen + dt if visible_animal() else 0.0
		if v.seen >= 1.2 and not v.paid:
			v.paid = true
			cash += 9
			ledger[1] += 9
		if v.wait >= 6:
			v.leave = true

func persist():
	var file := ConfigFile.new()
	for key in ["cash","ledger","stock","site","hunger","elapsed","arrival","eating"]:
		file.set_value("park",key,get(key))
	file.set_value("park","construction",construction.snapshot())
	file.set_value("park","positions", [animals[0].position,animals[1].position])
	var guests := []
	for v in visitors:
		guests.append([v.node.position,v.wait,v.seen,v.paid,v.leave])
	file.set_value("park","guests",guests)
	save_error = file.save(save_path) != OK

func restore():
	var file := ConfigFile.new()
	if file.load(save_path)!=OK:
		return
	for key in ["cash","ledger","stock","site","hunger","elapsed","arrival","eating"]:
		set(key,file.get_value("park",key,get(key)))
	construction.restore(file.get_value("park","construction",{}))
	var positions: Array = file.get_value("park","positions",[animals[0].position,animals[1].position])
	for i in animals.size():
		animals[i].position = positions[i]
	for g in file.get_value("park","guests",[]):
		var person := visitor()
		person.position = g[0]
		visitors.append({"node":person,"wait":g[1],"seen":g[2],"paid":g[3],"leave":g[4]})

func _notification(what):
	if not is_node_ready() or camera_control == null:
		return
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		clock.suspended = true
		gesture.reset()
		set_speed(clock.speed)
		persist()
	elif what in [NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_RESUMED]:
		clock.suspended = false
		set_speed(clock.speed)

func tap(p: Vector2):
	if not build_mode.is_empty():
		construction_tap(camera_control.project_ground(p))
		return
	var hit := -1
	var best := 35.0
	for i in animals.size():
		if camera.is_position_behind(animals[i].position):
			continue
		var distance := camera.unproject_position(animals[i].position + Vector3.UP*0.55).distance_to(p)
		if distance<best:
			hit = i
			best = distance
	if hit >= 0:
		selected = hit
		subject = hit
		account = false
	elif not watching and camera_control.project_ground(p).distance_to(VIEW)<1.2:
		show_view()
	refresh()

func pan(delta: Vector2):
	camera_control.pan(delta)
	if watching:
		track_subject()

func _input(e: InputEvent):
	# Releases over HUD are consumed by Godot GUI, so clear their gesture state
	# before GUI dispatch. Only scene-started gestures get handled here.
	if e is InputEventScreenTouch and not e.pressed and gesture.touches.has(e.index):
		if ui_has_point(e.position):
			gesture.reset()
	elif e is InputEventMouseButton and not e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		if ui_has_point(e.position):
			gesture.reset()
	if e is InputEventScreenDrag and gesture.touches.has(e.index) and ui_has_point(e.position):
		gesture.reset()
	elif e is InputEventMouseMotion and gesture.mouse_down and ui_has_point(e.position):
		gesture.reset()

func ui_has_point(p: Vector2) -> bool:
	for child in ui.get_children():
		if child is Control and child.visible and child.get_global_rect().has_point(p):
			return true
	return false

func _unhandled_input(e: InputEvent):
	if e is InputEventScreenTouch or e is InputEventScreenDrag or e is InputEventMouseButton or e is InputEventMouseMotion:
		if ui_has_point(e.position):
			return
	gesture.handle(e, tap, pan, zoom)
