extends Control
## Tiny optional overview; no per-cell nodes, updates only while visible.
var park:Node
var timer:=0.0
const PAD:=8.0
var zoom_level:=1.0
var mode:=0
var map_origin:=Vector2(-26,-26)
func map_scale()->float:
	return zoom_level/park.construction.SIZES[park.construction.size_index]

func _init(p:Node):
	park=p
	custom_minimum_size=Vector2(150,150)
	mouse_filter=Control.MOUSE_FILTER_STOP
	clip_contents=true

func _process(dt:float):
	if not is_visible_in_tree():return
	timer+=dt
	if timer>.25:
		timer=0
		queue_redraw()

func xy(c:Vector2i)->Vector2:
	return Vector2(PAD,PAD)+(Vector2(c)-map_origin)*((minf(size.x,size.y)-PAD*2)*map_scale())

func world(p:Vector3)->Vector2:
	return xy(park.construction.cell(p))

func zoom_map():
	zoom_level=2.0 if zoom_level==1.0 else 1.0
	var d:RefCounted=park.construction
	var span:float=d.SIZES[d.size_index]/zoom_level
	map_origin=(Vector2(d.cell(park.camera_control.center))-Vector2.ONE*span*.5).clamp(Vector2.ONE*d.MIN,Vector2.ONE*(d.upper()-span))
	queue_redraw()
func next_mode():
	mode=(mode+1)%3
	queue_redraw()
func _draw():
	var span:=minf(size.x,size.y)-PAD*2
	draw_rect(Rect2(Vector2(PAD,PAD),Vector2.ONE*span),Color("536f50"))
	var welfare_by_region:Dictionary={}
	if mode==2:
		for i in park.animals.size():
			var id:int=park.habitats.region_at(park.construction.cell(park.animals[i].position))
			if id<0:continue
			var row:Vector2=welfare_by_region.get(id,Vector2.ZERO)
			row.x+=park.welfare.overall(park.welfare_scores(i));row.y+=1
			welfare_by_region[id]=row
	for id in park.habitats.regions.size():
		var color:=Color("6f9360")
		if welfare_by_region.has(id):
			var score:float=welfare_by_region[id].x/maxf(1,welfare_by_region[id].y)
			color=Color("a8493e") if score<40 else Color("bba74e") if score<65 else Color("83bd75")
		for c in park.habitats.regions[id].cells:
			draw_rect(Rect2(xy(c),Vector2.ONE*span*map_scale()),color)
	for c in park.construction.entrance_cells:
		draw_rect(Rect2(xy(c),Vector2.ONE*span*map_scale()),Color("e0c582"))
	for c in park.construction.paths:
		draw_rect(Rect2(xy(c),Vector2.ONE*span*map_scale()),Color("d4cab0"))
	for e in park.construction.fences:
		var c:=Vector2i(e.x,e.y)
		draw_line(xy(c),xy(c+(Vector2i.RIGHT if e.z==0 else Vector2i.DOWN)),Color("2d4135"),1.5)
	for c in park.construction.wet_cells:
		draw_rect(Rect2(xy(c),Vector2.ONE*span*map_scale()),Color("459eaa"))
	for c in park.aquarium.tanks:
		draw_rect(Rect2(xy(c),Vector2.ONE*span*map_scale()),Color("386d9e"))
	for c in park.guests.facilities:
		draw_rect(Rect2(xy(c),Vector2.ONE*3),Color("d3a46b"))
	for c in park.habitat_art.items:
		draw_circle(xy(c),1.4,Color("659463"))
	if mode==1:
		for c in park.guests.occupancy:
			var n:int=park.guests.occupancy[c]
			draw_rect(Rect2(xy(c),Vector2.ONE*span*map_scale()),Color("d76a50") if n>=4 else Color("e0be58"))
	for i in park.animals.size():
		var color:=Color("e8eac7")
		if mode==2:
			var score:float=park.welfare.overall(park.welfare_scores(i))
			color=Color("d76a50") if score<40 else Color("e0be58") if score<65 else Color("83bd75")
		draw_circle(world(park.animals[i].position),2.8 if mode==2 else 2.2,color)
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
		var v:Vector2=(event.position-Vector2(PAD,PAD))/span/map_scale()+map_origin
		var c:=Vector2i(v.floor())
		if park.construction.within_cell(c):
			park.camera_control.center=park.construction.cell_world(c)
			park.set_view(false)
			queue_redraw()
		accept_event()
