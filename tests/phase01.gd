extends SceneTree

var failures := 0
var park: Node
var taps := 0
var pans := 0
var zooms := 0

func _initialize():
	call_deferred("run")

func check(condition: bool, label: String):
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		failures += 1

func run():
	var path := "user://phase01-test.cfg"
	var legacy := ConfigFile.new()
	legacy.set_value("park", "cash", 160)
	legacy.set_value("park", "hunger", [28.0, 72.0])
	legacy.set_value("park", "positions", [Vector3(-2,0,0), Vector3(0,0,0)])
	legacy.save(path)
	park = load("res://Park.tscn").instantiate()
	park.save_path = path
	root.add_child(park)
	park.set_process(false)
	root.size = Vector2i(820, 400)
	await process_frame
	await process_frame
	var top: Control = park.ui.get_child(0)
	var bottom: Control = park.ui.get_child(1)
	check(top.get_global_rect().end.x <= 820 and bottom.get_global_rect().end.x <= 820 and top.get_global_rect().end.y < bottom.get_global_rect().position.y, "landscape HUD fits 820x400")
	check(park.cash == 160 and park.animals.size() == 2 and park.hunger[0] == 28.0, "legacy save loaded")
	park.choose(0)
	park.build()
	park.feed()
	check(park.cash == 88 and park.stock == 3 and park.site == 0, "build and feed charge once")
	park.set_speed(0)
	var initial := float(park.elapsed)
	var pos: Vector3 = park.animals[0].position
	var cash: int = park.cash
	park.clock.advance(0.1, park.simulate)
	check(park.elapsed == initial and park.animals[0].position == pos and park.cash == cash and park.players[0].speed_scale == 0, "paused simulation and animation")
	var previous: Vector3 = park.camera.position
	park.rotate_camera()
	check(park.camera.position != previous, "overview rotation during pause")
	for speed in [1,2,3]:
		park.set_speed(speed)
		initial = park.elapsed
		for i in 10:
			park.clock.advance(0.1, park.simulate)
		check(absf(park.elapsed-initial-float(speed)) < 0.001, "speed %d" % speed)
	check(park.ledger[0] == 8, "no duplicated ticket transaction")
	check(park.stock < 3 and park.hunger[0] > 28.0, "animal reaches feeder and eats")
	park.set_view(true)
	check(park.camera.projection == Camera3D.PROJECTION_PERSPECTIVE, "close camera")
	park.set_view(false)
	check(park.camera.projection == Camera3D.PROJECTION_ORTHOGONAL, "overview camera")
	park.zoom(100.0)
	check(park.camera.size == 60.0, "zoom clamped")
	park.camera_control.pan(Vector2(100000,100000))
	var c: Vector3 = park.camera_control.center
	check(c.x >= -55 and c.x <= 55 and c.z >= -55 and c.z <= 55, "camera pan bounded")
	park.clock.suspended = true
	initial = park.elapsed
	park.clock.advance(1000, park.simulate)
	check(park.elapsed == initial, "background simulation stops")
	park.clock.suspended = false
	park.persist()
	var restored := ConfigFile.new()
	check(restored.load(path) == OK and restored.get_value("park","cash") == park.cash and restored.get_value("park","site") == 0, "compatible save persisted")
	var g := preload("res://ParkInput.gd").new()
	var tap := func(_p): taps += 1
	var pan := func(_p): pans += 1
	var zoom := func(_p): zooms += 1
	for i in [0,1]:
		var down := InputEventScreenTouch.new()
		down.index = i
		down.position = Vector2(50+i*100,50)
		down.pressed = true
		g.handle(down, tap, pan, zoom)
	var drag := InputEventScreenDrag.new()
	drag.index = 1
	drag.position = Vector2(200,50)
	g.handle(drag, tap, pan, zoom)
	for i in [1,0]:
		var up := InputEventScreenTouch.new()
		up.index = i
		up.pressed = false
		g.handle(up, tap, pan, zoom)
	check(taps == 0 and zooms == 1, "pinch cannot trigger a tap")
	park.queue_free()
	await process_frame
	DirAccess.remove_absolute(path)
	print("Phase 01: %d failures" % failures)
	quit(0 if failures == 0 else 1)
