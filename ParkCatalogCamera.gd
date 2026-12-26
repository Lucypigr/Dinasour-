extends RefCounted
## Frame the same skinned dimensions at any preview aspect. Do not rescale the animal.
const BOX=preload("res://ParkCatalogBounds.gd").BOX

static func frame(camera:Camera3D,key:String,clip:String,direction:Vector3,zoom:float=1.) -> void:
	var suffix:="/air" if clip in ["takeoff","land","flap","glide"] else "/court" if clip=="court" else ""
	var box:AABB=BOX.get(key+suffix,BOX[key])
	var center:=box.get_center()
	camera.position=center+direction.normalized()*maxf(8.5,box.size.length()*1.3)
	camera.look_at(center)
	var screen:=camera.get_viewport().get_visible_rect().size
	var aspect:=maxf(1.,screen.x)/maxf(1.,screen.y)
	# Absolute camera axes project the three full edge lengths onto screen X/Y.
	var width:=camera.basis.x.abs().dot(box.size)
	var height:=camera.basis.y.abs().dot(box.size)
	camera.size=maxf(width/aspect,height)*1.07/zoom
