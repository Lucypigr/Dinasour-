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
var suspended := false
var save_error := false
var banner := Label.new()
var summary := Label.new()
var buttons := HBoxContainer.new()
var ui := Control.new()
var info := "選擇食槽位置，讓水豚靠近觀景步道。"
var account := false
var touches := {}
var origin := Vector2.ZERO
var dragged := false
var pinch := 0.0
var mouse_down := false
var watching := true
var subject := 0
var orbit := -0.55
var eye_distance := 3.8
var eye_height := 0.25


func _ready():
	super()
	restore()
	if site >= 0:
		info = "補料後觀察水豚。"
	build_ui()
	set_view(true)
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
	top.position = Vector2(12,8)
	var lines := VBoxContainer.new()
	top.add_child(lines)
	lines.add_child(summary)
	lines.add_child(banner)
	var bottom := PanelContainer.new()
	ui.add_child(bottom)
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	bottom.offset_left = 12
	bottom.offset_top = -59
	bottom.offset_bottom = -8
	bottom.add_child(buttons)

func button(title: String, action: Callable):
	var b := Button.new()
	b.text = title
	b.custom_minimum_size = Vector2(84,46)
	buttons.add_child(b)
	b.pressed.connect(action)

func draw_buttons():
	for child in buttons.get_children():
		buttons.remove_child(child)
		child.queue_free()
	if site < 0:
		if preview < 0:
			button("近側食槽",choose.bind(0))
			button("遠側食槽",choose.bind(1))
		else:
			button("確認 −60",build)
			button("取消",choose.bind(-1))
	else:
		button("補料 −12",feed)
	button("觀景範圍",show_view)
	button("帳本",show_book)
	button("回到全園" if watching else "近看水豚",toggle_view)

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
	summary.text = "  池畔手記   /   現金 %d   ·   飼料 %d   ·   在園 %d  " % [cash,stock,visitors.size()]
	var detail := info
	if account:
		detail = "門票 +%d　捐款 +%d　建造 −%d　飼料 −%d" % ledger
	elif selected >= 0:
		detail = "%s　飽足 %d / 100　%s" % [NAMES[selected],roundi(hunger[selected]),actions[selected]]
	banner.text = "  " + ("儲存失敗，請確認瀏覽器空間。" if save_error else detail) + "  "

func _process(delta: float):
	if suspended:
		return
	var dt := minf(delta,0.1)
	elapsed += dt
	for i in animals.size():
		step_animal(i,dt)
	step_visitors(dt)
	if watching:
		track_subject()
	autosave += dt
	if autosave >= 3:
		autosave = 0
		persist()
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
	watching = close
	if close:
		if selected >= 0:
			subject = selected
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.fov = 44
		track_subject()
		info = "拖曳環繞水豚，雙指縮放。"
	else:
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = 11.8
		camera.position = Vector3(4,13,17)
		camera.look_at(Vector3(0,0,.3))
		info = "點選水豚可查看飽足與行為。"

func track_subject():
	var focus := animals[subject].position + Vector3.UP*.48
	var view_dir := Vector3(cos(orbit)*cos(eye_height),sin(eye_height),sin(orbit)*cos(eye_height))
	camera.position = focus+view_dir*eye_distance
	camera.look_at(focus)

func zoom(factor: float):
	if watching:
		eye_distance = clampf(eye_distance*factor,2.2,6.5)
	else:
		camera.size = clampf(camera.size*factor,4,19)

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
	file.set_value("park","positions", [animals[0].position,animals[1].position])
	var guests := []
	for v in visitors:
		guests.append([v.node.position,v.wait,v.seen,v.paid,v.leave])
	file.set_value("park","guests",guests)
	save_error = file.save(SAVE) != OK

func restore():
	var file := ConfigFile.new()
	if file.load(SAVE)!=OK:
		return
	for key in ["cash","ledger","stock","site","hunger","elapsed","arrival","eating"]:
		set(key,file.get_value("park",key,get(key)))
	var positions: Array = file.get_value("park","positions",[animals[0].position,animals[1].position])
	for i in animals.size():
		animals[i].position = positions[i]
	for g in file.get_value("park","guests",[]):
		var person := visitor()
		person.position = g[0]
		visitors.append({"node":person,"wait":g[1],"seen":g[2],"paid":g[3],"leave":g[4]})

func _notification(what):
	if not is_node_ready():
		return
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		suspended = true
		touches.clear()
		mouse_down = false
		persist()
	elif what in [NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_APPLICATION_RESUMED]:
		suspended = false

func tap(p: Vector2):
	var hit := -1
	var best := 35.0
	for i in animals.size():
		var distance := camera.unproject_position(animals[i].position + Vector3.UP*0.55).distance_to(p)
		if distance<best:
			hit = i
			best = distance
	if hit >= 0:
		selected = hit
		subject = hit
		account = false
	elif focus_point(p).distance_to(VIEW)<1.2:
		show_view()
	refresh()

func pan(delta: Vector2):
	if watching:
		orbit -= delta.x*.009
		eye_height = clampf(eye_height+delta.y*.006,.12,.9)
		return
	var offset := focus_point(Vector2.ZERO)-focus_point(delta)
	camera.position.x = clampf(camera.position.x+offset.x,-3,11)
	camera.position.z = clampf(camera.position.z+offset.z,13,21)

func _unhandled_input(e):
	if (e is InputEventMouseButton or e is InputEventMouseMotion) and e.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			touches[e.index] = e.position
			if touches.size()==1:
				origin = e.position
				dragged = false
			elif touches.size()==2:
				dragged = true
				pinch = touches.values()[0].distance_to(touches.values()[1])
		elif touches.has(e.index):
			if touches.size()==1 and not dragged:
				tap(e.position)
			touches.erase(e.index)
	elif e is InputEventScreenDrag and touches.has(e.index):
		touches[e.index] = e.position
		if touches.size()==2:
			var gap: float = touches.values()[0].distance_to(touches.values()[1])
			if gap>5 and pinch>5:
				zoom(pinch/gap)
			pinch = gap
		elif touches.size()==1 and (dragged or origin.distance_to(e.position)>7):
			dragged = true
			pan(e.relative)
	elif e is InputEventMouseButton:
		if e.button_index==MOUSE_BUTTON_LEFT:
			if e.pressed:
				mouse_down = true
				origin = e.position
				dragged = false
			elif mouse_down:
				mouse_down = false
				if not dragged:
					tap(e.position)
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			zoom(.9 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1.1)
	elif e is InputEventMouseMotion and mouse_down and origin.distance_to(e.position)>7:
		dragged = true
		pan(e.relative)
