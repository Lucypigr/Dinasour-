extends Node3D

# One mesh per material group keeps the planted banks cheap to render on mobile.
func _ready():
	var rng := RandomNumberGenerator.new()
	rng.seed = 91736
	var grass := SurfaceTool.new()
	grass.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tuft in 2250:
		var p := Vector3(rng.randf_range(-10,10),0,rng.randf_range(-8,3.15))
		var shore := Vector2((p.x-2.8)/2.05,(p.z+1.7)/1.15).length()
		if shore < 1.0:
			continue
		var reeds := shore<1.2
		var h := rng.randf_range(.07,.22) if not reeds else rng.randf_range(.33,.68)
		var hue := rng.randf_range(.19,.25)
		var col := Color.from_hsv(hue,rng.randf_range(.33,.58),rng.randf_range(.35,.62))
		for blade in 4:
			var angle := rng.randf_range(0,TAU)
			var dir := Vector3(cos(angle),0,sin(angle))
			var side := Vector3(-dir.z,0,dir.x)*h*.10
			var foot := p+dir*.045
			grass.set_color(col.darkened(.25))
			grass.add_vertex(foot-side)
			grass.add_vertex(foot+side)
			grass.set_color(col.lightened(.18))
			grass.add_vertex(foot+Vector3.UP*h+dir*h*.32)
	grass.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.mesh = grass.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material_override = mat
	add_child(mesh)
