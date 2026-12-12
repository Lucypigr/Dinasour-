extends RefCounted
## Tracks only gestures that began outside HUD. A pinch never becomes a tap.
var touches := {}
var origin := Vector2.ZERO
var dragged := false
var pinch := 0.0
var mouse_down := false

func reset():
	touches.clear()
	mouse_down = false
	dragged = false
	pinch = 0.0

func handle(e: InputEvent, tap: Callable, pan: Callable, zoom: Callable):
	if (e is InputEventMouseButton or e is InputEventMouseMotion) and e.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			touches[e.index] = e.position
			if touches.size() == 1:
				origin = e.position
				dragged = false
			elif touches.size() == 2:
				dragged = true
				pinch = touches.values()[0].distance_to(touches.values()[1])
			else:
				dragged = true
		elif touches.has(e.index):
			var is_tap: bool = touches.size() == 1 and not dragged and not e.canceled
			touches.erase(e.index)
			if is_tap:
				tap.call(e.position)
			elif touches.size() == 2:
				pinch = touches.values()[0].distance_to(touches.values()[1])
	elif e is InputEventScreenDrag and touches.has(e.index):
		touches[e.index] = e.position
		if touches.size() == 2:
			var gap: float = touches.values()[0].distance_to(touches.values()[1])
			if gap > 5 and pinch > 5:
				zoom.call(pinch/gap)
			pinch = gap
		elif touches.size() == 1 and (dragged or origin.distance_to(e.position) > 7):
			dragged = true
			pan.call(e.relative)
	elif e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				mouse_down = true
				origin = e.position
				dragged = false
			elif mouse_down:
				mouse_down = false
				if not dragged:
					tap.call(e.position)
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			zoom.call(0.9 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.1)
	elif e is InputEventMouseMotion and mouse_down and origin.distance_to(e.position) > 7:
		dragged = true
		pan.call(e.relative)
