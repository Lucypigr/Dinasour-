extends RefCounted
## Tracks only gestures that began outside HUD. A pinch never becomes a tap.
var touches := {}
var origin := Vector2.ZERO
var dragged := false
var mouse_down := false
var interrupted:=false

func reset():
	interrupted=false
	touches.clear()
	mouse_down = false
	dragged = false

# Keep ownership through rotation so a remaining finger cannot activate the HUD.
# Positions from the old viewport must never be subtracted from new positions.
func resize():
	mouse_down=false
	interrupted=not touches.is_empty()

func handle(e: InputEvent, tap: Callable, pan: Callable, zoom: Callable, transform:=Callable()):
	if (e is InputEventMouseButton or e is InputEventMouseMotion) and e.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if e is InputEventScreenTouch:
		if interrupted:
			if e.pressed and not e.canceled:
				if not touches.has(e.index):
					touches[e.index]=e.position
					return
				# A reused ID implies the OS silently ended the old contacts.
				reset()
			else:
				touches.erase(e.index)
				if touches.is_empty():reset()
				return
		if e.pressed and not e.canceled:
			if touches.has(e.index):
				dragged=true
			elif touches.is_empty():
				origin=e.position
				dragged=false
			else:
				dragged=true
			touches[e.index]=e.position
		elif touches.has(e.index):
			var is_tap:bool=touches.size()==1 and not dragged and not e.canceled and origin.distance_to(e.position)<=7.
			touches.erase(e.index)
			if is_tap:tap.call(e.position)
	elif e is InputEventScreenDrag and not interrupted and touches.has(e.index):
		var old:Vector2=touches[e.index]
		touches[e.index]=e.position
		if touches.size()==2:
			# Use the same peer for both vectors, regardless of event/ID order.
			var ids:=touches.keys()
			var peer:Vector2=touches[ids[1] if ids[0]==e.index else ids[0]]
			var before:=old-peer
			var after:Vector2=e.position-peer
			# Direction is undefined when fingertips meet or cross.
			if Geometry2D.get_closest_point_to_segment(Vector2.ZERO,before,after).length_squared()<144.:return
			var ratio:=before.length()/after.length()
			if transform.is_valid():transform.call(ratio,before.angle_to(after))
			else:zoom.call(ratio)
		elif touches.size()==1 and (dragged or origin.distance_to(e.position)>7.):
			dragged=true
			pan.call(e.position-old)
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
