extends SceneTree
## Run from the project root after import. Derive catalog tiles from native
## skinned idle poses and write only the corresponding THUMB_KEYS regions.
const Species=preload("res://ParkSpecies.gd")
const FRAMES={"lion":Vector2(.89,3.45),"giraffe":Vector2(2.3,5.05),"zebra":Vector2(1.04,2.96)}

func _initialize():
	call_deferred("run")

func run():
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	root.size=Vector2i(384,384)
	root.transparent_bg=true
	var stage:=Node3D.new()
	root.add_child(stage)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-43,22,0)
	stage.add_child(sun)
	var cam:=Camera3D.new()
	stage.add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	var factory:=preload("res://Habitat.gd").new()
	var tiles:={}
	var large:bool="--pelagic" in OS.get_cmdline_user_args()
	var mammals:bool="--mammals" in OS.get_cmdline_user_args()
	var turtles:bool="--turtles" in OS.get_cmdline_user_args()
	var deep:bool="--deep" in OS.get_cmdline_user_args()
	var waders:bool="--waders" in OS.get_cmdline_user_args()
	var plumage:bool="--plumage" in OS.get_cmdline_user_args()
	var pterosaur:bool="--pterosaurs" in OS.get_cmdline_user_args()
	var dogs:bool="--canids" in OS.get_cmdline_user_args()
	var hyena:bool="--hyena" in OS.get_cmdline_user_args()
	var cats:bool=dogs or hyena or "--cats" in OS.get_cmdline_user_args()
	var forest:bool=cats or "--forest" in OS.get_cmdline_user_args()
	var flood:bool="--flood" in OS.get_cmdline_user_args()
	var crocs:bool="--crocs" in OS.get_cmdline_user_args()
	var river:bool="--river" in OS.get_cmdline_user_args()
	var marsh:bool="--marsh" in OS.get_cmdline_user_args()
	var canopy:bool=forest or flood or crocs or river or marsh or pterosaur or waders or plumage or "--canopy" in OS.get_cmdline_user_args()
	var reef:bool=canopy or deep or turtles or mammals or "--reef" in OS.get_cmdline_user_args() or large
	var keys:Array=["blue_tang","ocellaris_clownfish","threadfin_butterflyfish","lionfish"] if reef else FRAMES.keys()
	if large:keys=["whale_shark","blacktip_reef_shark","scalloped_hammerhead","reef_manta"]
	if mammals:keys=["bottlenose_dolphin","dugong","california_sea_lion","ringed_seal","sea_otter"]
	if turtles:keys=["green_sea_turtle","hawksbill"]
	if deep:keys=["giant_pacific_octopus","moon_jelly","mosasaurus","plesiosaurus","ichthyosaurus"]
	if canopy:keys=Species.PHASE244.slice(5,9) if plumage else Species.PHASE244.slice(0,5)
	if marsh:keys=["rockhopper","flamingo"]
	if forest:keys=["giant_panda","sun_bear","red_panda"]
	if cats:keys=["tiger","jaguar","leopard","snow_leopard","cheetah","eurasian_lynx"]
	if dogs:keys=["wolf","fox","dingo"]
	if hyena:keys=["hyena"]
	if flood:keys=["green_anaconda","red_ear_slider","polar_bear"]
	if crocs:keys=["nile_crocodile","american_alligator"]
	if river:keys=["eurasian_otter","beaver","platypus"]
	if pterosaur:keys=Species.PTEROSAURS
	if waders:keys=Species.PHASE244.slice(9,12)
	for key in keys:
		var body:=factory.create_animal_visual(stage,1,key)
		var player:AnimationPlayer=body.get_meta("animation_player")
		player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		player.play("idle",0)
		player.advance(0)
		var focus:Vector3=Vector3.UP*float(body.get_meta("focus_height")) if reef else Vector3.UP*FRAMES[key].x
		cam.position=focus+(Vector3(7,1,2) if reef else Vector3(4,2,7))
		if large:cam.position=focus+(Vector3(2,7,3) if key=="reef_manta" else Vector3(6,4,3))*2.
		if deep:cam.position=focus+(Vector3(1,4,6) if key=="giant_pacific_octopus" else Vector3(7,2,2))*2.
		if canopy:cam.position=focus+Vector3(2,1,7)
		if turtles:cam.position=focus+Vector3(4,6,6)
		cam.look_at(focus)
		cam.size=Species.DATA[key].length*1.14 if reef else FRAMES[key].y
		if canopy:cam.size=Species.DATA[key].length*1.31
		if cats:
			cam.position=focus+Vector3(5,1,6)
			cam.look_at(focus)
			cam.size=Species.DATA[key].length*1.16
		if crocs:cam.size=Species.DATA[key].length*1.12
		if marsh:cam.size=1.88 if key=="flamingo" else .81
		await RenderingServer.frame_post_draw
		var tile:=root.get_texture().get_image()
		var bounds:=tile.get_used_rect()
		if bounds.get_area()==0 or not Rect2i(1,1,382,382).encloses(bounds):
			push_error(str(key," framing ",bounds))
			quit(3)
			return
		tile.resize(64,64,Image.INTERPOLATE_LANCZOS)
		tile.fix_alpha_edges()
		tiles[Species.THUMB_KEYS.find(key)]=tile
		body.free()
	var sheets:Array=["marine","reptile"] if reef and not forest else ["species","wetland","bird","marine","reptile"]
	if canopy and not forest:sheets=["bird","marine","reptile"]
	if marsh or river or crocs or flood:sheets.append("wetland")
	for name in sheets:
		var path:=ProjectSettings.globalize_path("res://art/"+name+"_atlas.png")
		var atlas:=Image.load_from_file(path)
		atlas.convert(Image.FORMAT_RGBA8)
		for i in tiles:
			atlas.blit_rect(tiles[i],Rect2i(0,0,64,64),Vector2i(i%8,i/8)*64)
		if atlas.save_png(path)!=OK:
			quit(4)
			return
	for child in [factory.camera,factory.sun,factory.bowl,factory.starter_gate]:
		child.free()
	factory.free()
	quit()
