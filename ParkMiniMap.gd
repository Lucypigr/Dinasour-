extends Control
## Tiny optional overview; no per-cell nodes, updates only while visible.
var park:Node
var timer:=0.0
const PAD:=8.0
const SCALE:=1.0/52.0

func _init(p:Node):
	park=p
	custom_minimum_size=Vector2(150,150)
	mouse_filter=Control.MOUSE_FILTER_STOP

func _process(dt:float):
	if not is_visible_in_tree():return
	timer+=dt
	if timer>.25:
		timer=0
		queue_redraw()

func xy(c:Vector2i)->Vector2:
	return Vector2(PAD,PAD)+(Vector2(c)+Vector2(26,26))*((minf(size.x,size.y)-PAD*2)*SCALE)

func world(p:Vector3)->Vector2:
	return xy(park.construction.cell(p))

func _draw():
	var span:=minf(size.x,size.y)-PAD*2
	draw_rect(Rect2(Vector2(PAD,PAD),Vector2.ONE*span),Color("536f50"))
	for c in park.construction.entrance_cells:
		draw_rect(Rect2(xy(c),Vector2.ONE*span*SCALE),Color("e0c582"))
	for c in park.construction.paths:
		draw_rect(Rect2(xy(c),Vector2.ONE*span*SCALE),Color("d4cab0"))
	for e in park.construction.fences:
		var c:=Vector2i(e.x,e.y)
		draw_line(xy(c),xy(c+(Vector2i.RIGHT if e.z==0 else Vector2i.DOWN)),Color("2d4135"),1.5)
	for c in park.guests.facilities:
		draw_rect(Rect2(xy(c),Vector2.ONE*3),Color("d3a46b"))
	for a in park.animals:
		draw_circle(world(a.position),2.2,Color("e8eac7"))
	var start:Vector2=xy(park.entrance.start)
	draw_circle(start,4.5,Color("f8c66a"))
	var arrow:Texture2D=preload("res://art/ui/minimap_arrow_a.png")
	draw_texture_rect(arrow,Rect2(start-Vector2(7,7),Vector2(14,14)),false,Color("ffe6a5"))
	var extent:=get_viewport_rect().size
	var points:=PackedVector2Array()
	for corner in [Vector2.ZERO,Vector2(extent.x,0),extent,Vector2(0,extent.y)]:
		var p:Vector3=park.camera_control.project_plane(corner)
		var v:=world(p)
		points.append(v.clamp(Vector2(PAD,PAD),Vector2(PAD+span,PAD+span)))
	points.append(points[0])
	draw_polyline(points,Color("fff3c4"),1.5,true)

func _gui_input(event:InputEvent):
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		var span:=minf(size.x,size.y)-PAD*2
		var v:Vector2=(event.position-Vector2(PAD,PAD))/span*52.0-Vector2(26,26)
		var c:=Vector2i(v.floor())
		if park.construction.within_cell(c):
			park.camera_control.center=park.construction.cell_world(c)
			park.set_view(false)
			queue_redraw()
		accept_event()
