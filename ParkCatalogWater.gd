extends RefCounted

static func attach(camera:Camera3D)->MeshInstance3D:
	var water:=MeshInstance3D.new()
	var plane:=QuadMesh.new()
	plane.size=Vector2(384,128)
	var pigment:=ShaderMaterial.new()
	pigment.shader=preload("res://art/blue_water.gdshader")
	pigment.render_priority=-100
	plane.material=pigment
	water.mesh=plane
	water.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	camera.add_child(water)
	water.position.z=-60
	water.hide()
	return water

static func angle(key:String)->Vector2:
	if key=="reef_manta":return Vector2(1.32,.75)
	if key=="scalloped_hammerhead":return Vector2(.48,.56)
	return Vector2(.29,.19)
