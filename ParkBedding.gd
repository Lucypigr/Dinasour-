extends RefCounted
## Shallow woven rush bed. All bundles share one instanced surface.
static func build()->ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed=4073
	# Spiral core, buried skirt, raised rolled edge.
	var last: Array[Vector3]=[]
	for ring in [Vector2(.001,.04),Vector2(.26,.06),Vector2(.37,.19),Vector2(.435,.45),Vector2(.49,.32),Vector2(.49,-.46)]:
		var row: Array[Vector3]=[]
		for i in 40:
			var a:=TAU*i/40.0
			var pos:=Vector3(cos(a)*ring.x,ring.y+.025*sin(7*a),sin(a)*ring.x)
			row.append(pos)
		if not last.is_empty():
			for i in 40:
				var j:=(i+1)%40
				var color:=Color("84623c") if ring.y<0 else Color("ac8353")
				quad(surface,last[i],row[i],row[j],last[j],color.darkened(rng.randf_range(0,.18)))
		last=row
	for i in 290:
		var angle:=rng.randf_range(0,TAU)
		var radius:=sqrt(rng.randf())*.448
		var radial:=Vector3(cos(angle),0,sin(angle))
		var tangent:=Vector3(-radial.z,0,radial.x)
		var center:=radial*radius
		center.y=.1+.39*smoothstep(.26,.43,radius)+rng.randf_range(-.015,.055)
		var axis:=tangent.rotated(Vector3.UP,rng.randf_range(-.18,.18) if radius>.29 else rng.randf_range(0,PI))
		var along:=axis*rng.randf_range(.05,.125)
		var side:=axis.cross(Vector3.UP)*rng.randf_range(.004,.013)
		var tint:=Color("a67940").lerp(Color("e6c789"),rng.randf())
		var start:=center-along-Vector3.UP*.055
		var end:=center+along-Vector3.UP*.055
		quad(surface,start-side,start+side,center+side,center-side,tint)
		quad(surface,center-side,center+side,end+side,end-side,tint.darkened(.085))
	var mat:=StandardMaterial3D.new()
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.roughness=.96
	surface.set_material(mat)
	surface.index()
	return surface.commit()

static func quad(surface:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint:Color):
	var normal:=(c-a).cross(b-a).normalized()
	if normal.y<0:
		normal=-normal
	for p in [a,b,c,a,c,d]:
		surface.set_normal(normal)
		surface.set_color(tint)
		surface.add_vertex(p)
