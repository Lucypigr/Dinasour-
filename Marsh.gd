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
		if shore < 1.15:
			continue
		var reeds := shore<1.28
		var h := rng.randf_range(.07,.22) if not reeds else rng.randf_range(.17,.32)
		var hue := rng.randf_range(.19,.25)
		var col := Color.from_hsv(hue,rng.randf_range(.33,.58),rng.randf_range(.35,.62))
		for blade in 4:
			var angle := rng.randf_range(0,TAU)
			var dir := Vector3(cos(angle),0,sin(angle))
			var side := Vector3(-dir.z,0,dir.x)*h*(.043 if reeds else .10)
			var foot := p+dir*.045
			grass.set_uv(Vector2.ZERO)
			grass.set_color(col.darkened(.12))
			grass.add_vertex(foot-side)
			grass.add_vertex(foot+side)
			grass.set_uv(Vector2.ONE)
			grass.set_color(col.lightened(.22))
			grass.add_vertex(foot+Vector3.UP*h+dir*h*.32)
	grass.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.mesh = grass.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://art/marsh.gdshader")
	mesh.material_override = mat
	add_child(mesh)
