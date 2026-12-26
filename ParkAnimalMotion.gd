extends RefCounted
## Canonical animation vocabulary. Existing licensed source clips stay intact.
## Derived clips use small additive rotations on existing head/neck tracks.
const CLIPS=["idle","walk","eat","run","drink","rest","alert","social","forage"]
const FLIGHT_CLIPS=["takeoff","flap","glide","land","perch","court","nest"]
const MARINE_CLIPS=["swim","swim_fast","dive","surface","water_forage","bottom_walk","bask","drift"]
const WATER_CLIPS=["swim","dive","wade","bask","water_forage","bottom_walk"]
static var cache: Dictionary={}
static var shadow_material: ShaderMaterial
static var shadow_mesh: PlaneMesh

static func native_clip(clips: PackedStringArray, names: Array) -> String:
	for alias in names:
		for candidate in clips:
			var key:=candidate.to_lower()
			if key==alias or key.ends_with("|"+alias) or key.ends_with("_"+alias):
				return candidate
	return ""

static func install(model: Node3D, player: AnimationPlayer, species: String):
	var original:=player.get_animation_list()
	if not player.has_animation_library(""):
		player.add_animation_library("",AnimationLibrary.new())
	var lib:=player.get_animation_library("")
	var sources: Dictionary={}
	for key in CLIPS:
		# Exact matches first; never use an attack/death/jump as a fallback.
		var aliases: Array={
			"idle":["idle"],"walk":["walk"],"run":["run","gallop"],
			"eat":["eat","eating"],"drink":["drink","drinking"],
			"rest":["sleep","rest"],"alert":["alert","idle_2"],
			"social":["social"],"forage":["forage","idle_headlow","idle_2_headlow"]
		}[key]
		var source:=native_clip(original,aliases)
		var token: String=species+":"+key
		if species=="rockhopper" and key=="drink" and player.has_animation("drink"):
			lib.remove_animation("drink")
			source=""
		if player.has_animation(key):
			sources[key]=cache[token].source if cache.has(token) else "procedural" if model.get_meta("procedural",false) else "native"
			player.get_animation(key).loop_mode=Animation.LOOP_LINEAR
			continue
		if cache.has(token):
			lib.add_animation(key,cache[token].animation)
			sources[key]=cache[token].source
			continue
		var animation: Animation
		var provenance: String
		if not source.is_empty():
			animation=player.get_animation(source).duplicate()
			provenance="native"
		elif key=="run":
			animation=player.get_animation("walk").duplicate()
			provenance="walk_variant"
		else:
			# Imported rigs share the same local bone paths across instances.
			animation=derive(model,player.get_animation("idle"),key)
			provenance="derived"
		animation.loop_mode=Animation.LOOP_LINEAR
		cache[token]={"animation":animation,"source":provenance}
		lib.add_animation(key,animation)
		sources[key]=provenance
	if species in preload("res://ParkSpecies.gd").PHASE243 or species in ["capybara","hippo","tapir","great_white_pelican","white_stork"]:
		for key in WATER_CLIPS:
			if player.has_animation(key):
				player.get_animation(key).loop_mode=Animation.LOOP_LINEAR
				sources[key]="native"
				continue
			var token:String=species+":"+key
			if cache.has(token):
				lib.add_animation(key,cache[token].animation)
				sources[key]=cache[token].source
				continue
			var base:Animation=player.get_animation("rest" if key=="bask" else "forage" if key=="water_forage" else "walk")
			var derived:Animation=base.duplicate()
			# Imported rig: retain authored joint paths; alter gait timing and amplitudes.
			# No attack/death clips are used as aquatic actions.
			var duration:=maxf(base.length,.10)
			for t in base.get_track_count():
				if base.track_get_type(t)!=Animation.TYPE_ROTATION_3D:continue
				var rest:Quaternion=base.rotation_track_interpolate(t,0)
				for n in range(derived.track_get_key_count(t)-1,-1,-1):derived.track_remove_key(t,n)
				for n in range(13):
					var phase:=TAU*n/12.0
					var q:Quaternion=base.rotation_track_interpolate(t,minf(duration-.00001,duration*n/12.0))
					var amplitude:float={"swim":1.4,"dive":1.65,"wade":.62,"bask":.18,"water_forage":.72,"bottom_walk":.85}[key]
					var offset:=Quaternion(Vector3.FORWARD,.09*sin(phase+t*.7)) if key in ["swim","dive"] else Quaternion.IDENTITY
					derived.rotation_track_insert_key(t,duration*n/12.0,(rest.slerp(q,amplitude)*offset).normalized())
			derived.loop_mode=Animation.LOOP_LINEAR
			lib.add_animation(key,derived)
			cache[token]={"animation":derived,"source":"derived"}
			sources[key]="derived"
	if species in preload("res://ParkSpecies.gd").PHASE244:
		for key in FLIGHT_CLIPS:
			if player.has_animation(key):
				player.get_animation(key).loop_mode=Animation.LOOP_LINEAR
				sources[key]="authored"
	if preload("res://ParkSpecies.gd").MARINE.has(species):
		for key in MARINE_CLIPS:
			if player.has_animation(key):
				player.get_animation(key).loop_mode=Animation.LOOP_LINEAR
				sources[key]="authored/native"
				continue
			var token:String=species+":"+key
			if cache.has(token):
				lib.add_animation(key,cache[token].animation);sources[key]=cache[token].source;continue
			var source:String="swim" if player.has_animation("swim") else "walk"
			var base:Animation=player.get_animation(source)
			if key=="bask":base=player.get_animation("rest")
			elif key=="water_forage":base=player.get_animation("eat")
			var derived:Animation=base.duplicate()
			var duration:float=maxf(.10,base.length)
			for t in derived.get_track_count():
				if derived.track_get_type(t)!=Animation.TYPE_ROTATION_3D:continue
				var path:NodePath=derived.track_get_path(t)
				var name:String=str(path.get_subname(0)).to_lower() if path.get_subname_count()>0 else ""
				var rest:Quaternion=base.rotation_track_interpolate(t,0)
				for n in range(derived.track_get_key_count(t)-1,-1,-1):derived.track_remove_key(t,n)
				for n in range(13):
					var phase:float=TAU*n/12.0
					var q:Quaternion=base.rotation_track_interpolate(t,minf(duration-.00001,duration*n/12.0))
					var amplitude:float={"swim":1.0,"swim_fast":1.5,"dive":.85,"surface":.8,"water_forage":.8,"bottom_walk":.55,"bask":.1,"drift":.4}[key]
					var offset:=Quaternion.IDENTITY
					if species=="green_sea_turtle" and name.begins_with("leg") and key!="bask":
						offset=Quaternion(Vector3.FORWARD,.45*sin(phase)*(-1 if name.ends_with("_l") else 1))
					elif name in ["body","head"] and key in ["dive","surface"]:offset=Quaternion(Vector3.RIGHT,(-.13 if key=="surface" else .13)+.05*sin(phase))
					derived.rotation_track_insert_key(t,duration*n/12.0,(rest.slerp(q,amplitude)*offset).normalized())
			derived.loop_mode=Animation.LOOP_LINEAR
			lib.add_animation(key,derived);cache[token]={"animation":derived,"source":"derived native skeletal track"};sources[key]="derived native skeletal track"
	if species in preload("res://ParkSpecies.gd").REPTILES_11:
		for key in ["climb","hop","slither","bask","hide"]:
			if player.has_animation(key):
				player.get_animation(key).loop_mode=Animation.LOOP_LINEAR
				sources[key]="native"
				continue
			var base:String={"climb":"walk","hop":"run","slither":"walk","bask":"rest","hide":"rest"}[key]
			var token:String=species+":"+key
			if cache.has(token):lib.add_animation(key,cache[token].animation)
			else:
				var anim:Animation=player.get_animation(base).duplicate()
				anim.loop_mode=Animation.LOOP_LINEAR
				lib.add_animation(key,anim)
				cache[token]={"animation":anim,"source":"native gait variant"}
			sources[key]="native gait variant"
	preload("res://ParkRestMotion.gd").install(model,player,species,sources)
	preload("res://ParkAnimalExpression.gd").install(model,player,species,sources)
	model.set_meta("motion_sources",sources)

static func derive(model: Node3D, base: Animation, key: String) -> Animation:
	var result: Animation=base.duplicate()
	var duration:=maxf(base.length,.1)
	var pitch: float={"eat":.28,"drink":.40,"rest":.13,"alert":-.12,"social":.04,"forage":.22}.get(key,.08)
	var sway: float={"eat":.07,"drink":.04,"rest":.02,"alert":.30,"social":.18,"forage":.19}.get(key,.06)
	var rigs:=model.find_children("*","Skeleton3D",true,false)
	if rigs.is_empty(): return result
	var skeleton: Skeleton3D=rigs[0]
	var frame: Basis=skeleton.global_transform.basis.orthonormalized().inverse()*model.global_transform.basis.orthonormalized()
	for i in base.get_track_count():
		if base.track_get_type(i)!=Animation.TYPE_ROTATION_3D: continue
		var path:=base.track_get_path(i)
		if path.get_subname_count()==0: continue
		var bone_name:=str(path.get_subname(0))
		var lower:=bone_name.to_lower()
		if lower not in ["neck","neck1","head","tb85ka","xeafbn","body"]: continue
		if lower=="body" and skeleton.find_bone("tail_1")<0:continue
		var index:=skeleton.find_bone(bone_name)
		if index<0: continue
		var inverse:=skeleton.get_bone_global_rest(index).basis.orthonormalized().inverse()
		var pitch_axis: Vector3=(inverse*frame*Vector3.RIGHT).normalized()
		var yaw_axis: Vector3=(inverse*frame*Vector3.UP).normalized()
		var ratio:=.70 if lower.begins_with("neck") else .85
		# Resample native idle with bounded, loop-safe movement.
		for k in range(result.track_get_key_count(i)-1,-1,-1):
			result.track_remove_key(i,k)
		for k in range(13):
			var t:=duration*float(k)/12.0
			var phase:=TAU*float(k)/12.0
			var original: Quaternion=base.rotation_track_interpolate(i,minf(t,duration-.00001))
			var dip:=pitch*(.82+.18*cos(phase*2.0))*ratio
			var turn:=sway*sin(phase)*ratio
			result.rotation_track_insert_key(i,t,(original*Quaternion(pitch_axis,dip)*Quaternion(yaw_axis,turn)).normalized())
	return result

static func playback_rate(clip: String) -> float:
	return {"swim_fast":1.45,"drift":.65,"run":1.12,"rest":.62,"alert":.85,"social":.90,"forage":.80,"drink":.90}.get(clip,1.0)

static func add_shadow(body: Node3D,length: float):
	if shadow_mesh==null:
		shadow_mesh=PlaneMesh.new()
		shadow_mesh.size=Vector2.ONE
	if shadow_material==null:
		shadow_material=ShaderMaterial.new()
		shadow_material.shader=preload("res://art/animal_shadow.gdshader")
	var shadow:=MeshInstance3D.new()
	shadow.mesh=shadow_mesh
	shadow.material_override=shadow_material
	shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.position.y=.035
	shadow.scale=Vector3(length*1.13,1.0,length*.68)
	body.add_child(shadow)
	body.set_meta("contact_shadow",shadow)
	body.set_meta("shadow_length",length)

static func align_shadow(body: Node3D,terrain: RefCounted):
	var shadow: MeshInstance3D=body.get_meta("contact_shadow")
	# No allocation or slope sampling on flat parks.
	var n:=Vector3.UP
	if not terrain.elevations.is_empty():
		var p:=body.global_position
		var dx: float=terrain.height_at(p+Vector3.RIGHT*.10)-terrain.height_at(p-Vector3.RIGHT*.10)
		var dz: float=terrain.height_at(p+Vector3.BACK*.10)-terrain.height_at(p-Vector3.BACK*.10)
		n=(body.global_transform.basis.orthonormalized().inverse()*Vector3(-dx,.2,-dz)).normalized()
	var x:=Vector3.RIGHT.slide(n).normalized()
	var z:=x.cross(n).normalized()
	var length: float=body.get_meta("shadow_length")
	shadow.basis=Basis(x*length*1.13,n,z*length*.68)
