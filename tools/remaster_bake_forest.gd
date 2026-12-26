extends SceneTree
## Orthographic tree cutouts, light baked into leaf clusters. No external inputs.
const Canopy=preload("res://ParkCanopy.gd")
const Keys=preload("res://ParkLandscape.gd").TREES
func _initialize():
	call_deferred("run")
func run():
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	root.transparent_bg=true
	root.size=Vector2i(256,256)
	var stage:=SubViewport.new()
	stage.transparent_bg=true
	stage.size=Vector2i(256,256)
	stage.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	stage.own_world_3d=true
	root.add_child(stage)
	var camera:=Camera3D.new()
	stage.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	var light:=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-58,-24,0)
	light.light_energy=.72
	stage.add_child(light)
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color.TRANSPARENT
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color.WHITE
	env.ambient_light_energy=.66
	camera.environment=env
	var tree:=MeshInstance3D.new()
	stage.add_child(tree)
	var atlas:=Image.create(1024,1024,false,Image.FORMAT_RGBA8)
	for i in Keys.size():
		tree.mesh=Canopy.mesh(Keys[i])
		var a:=tree.get_aabb()
		camera.size=maxf(a.size.x,a.size.y)*1.16
		camera.position=a.get_center()+Vector3(0,13,17)
		camera.look_at(a.get_center())
		for j in 3:
			await RenderingServer.frame_post_draw
		var img:=stage.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		img.fix_alpha_edges()
		atlas.blit_rect(img,Rect2i(0,0,256,256),Vector2i(i%4,i/4)*256)
	if atlas.save_png("res://art/forest_lod.png")!=OK:
		quit(1)
		return
	quit()
