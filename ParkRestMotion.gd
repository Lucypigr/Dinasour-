extends RefCounted
## Rigs with a single visible pose across all 12 samples in the V1.6 audit.
## Keep the source animation intact and work on shared copies of each pose.
const REST = ["tufted_capuchin","cheetah","cape_buffalo","tree_kangaroo","eurasian_lynx",
	"cassowary","thomson_gazelle","hippo","capybara","jaguar",
	"tapir","moose","wildebeest","impala","warthog","leopard","ostrich",
	"green_iguana","amazon_milk_frog","white_lipped_tree_frog"]
const FISH = ["blacktip_reef_shark","scalloped_hammerhead"]
const Fit=preload("res://ParkRestFit.gd")
static var loops := {}
# Measured at 24 phases in the Compatibility renderer, divided by model scale.
# Only lift penetrations during gallop to preserve the aerial phase.
const CONTACT = {
	"idle":[-0.0058, -0.0068, -0.00833, -0.00973, -0.01087, -0.01147, -0.0112, -0.01087, -0.0106, -0.01033, -0.0094, -0.00787, -0.0062, -0.00453, -0.00293, -0.00153, -0.00053, -0.0002, -0.00053, -0.0008, -0.00107, -0.0014, -0.0026, -0.00413],
	"walk":[-0.0058, -0.0052, -0.00293, 0.00033, 7e-05, -0.00187, -0.00367, -0.0038, -0.0028, -0.00067, 0.00053, -0.00093, -0.0044, -0.00447, -0.00087, 0.00053, -0.0008, -0.00287, -0.00387, -0.0036, -0.00187, 0.00013, 0.00027, -0.00307],
	"eat":[0.01967, 0.01967, 0.01967, 0.01967, 0.01967, 0.01967, 0.01967, 0.01967, 0.01967, 0.01967, 0.01967, 0.01967, 0.01967, 0.01967, 0.01967, 0.01967, 0.01967, 0.01967, 0.01967, 0.01967, 0.01967, 0.01967, 0.01967, 0.01967],
	"rest":[-0.0064, -0.0064, -0.0064, -0.0064, -0.0064, -0.0064, -0.0064, -0.0064, -0.0064, -0.0064, -0.0064, -0.0064, -0.0064, -0.0064, -0.0064, -0.0064, -0.0064, -0.0064, -0.0064, -0.0064, -0.0064, -0.0064, -0.0064, -0.0064],
	"run":[0.0, 0.0, 0.00547, 0.0146, 0.00967, 0.00493, 0.00107, 0.0, 0.001, 0.00447, 0.00807, 0.01467, 0.00647, 0.0, 0.00507, 0.0048, 0.0, 0.0, 0.0, 0.0, 0.0, 0.00013, 0.0058, 0.00333],
}
static var grounded := {}

static func install(model:Node3D, player:AnimationPlayer, species:String, sources:Dictionary):
	var aquatic:bool = species in FISH and sources.get("water_forage","")!="authored/native"
	if not aquatic and species not in REST and not Fit.Y.has(species):
		return
	var clip := "water_forage" if aquatic else "rest"
	var lib := player.get_animation_library("")
	if not lib.has_animation(clip):
		return
	var base := lib.get_animation(clip)
	if species=="capybara" and base==grounded.get("rest"):
		sources[clip]="derived resting gesture"
		return
	if loops.get(species) != base:
		if not loops.has(species):
			var skeletons := model.find_children("*","Skeleton3D",true,false)
			if skeletons.is_empty():
				return
			var rig:Skeleton3D = skeletons[0]
			var pose := capybara_pose(rig,player,base) if species=="capybara" else base
			var loop:Animation=make_loop(rig,player,pose,aquatic,species) if aquatic or species in REST else pose.duplicate()
			if Fit.Y.has(species):
				align_rest(model,rig,player,loop,Fit.Y[species])
			loops[species]=loop
		lib.remove_animation(clip)
		lib.add_animation(clip,loops[species])
	if aquatic or species in REST:
		sources[clip] = "derived foraging stroke" if aquatic else "derived resting gesture"
	if species=="capybara":
		ground_caps(player,lib,model)


static func make_loop(rig:Skeleton3D, player:AnimationPlayer, base:Animation, aquatic:bool,species:String="")->Animation:
	var anim:Animation = base.duplicate()
	var path := str(player.get_node(player.root_node).get_path_to(rig))
	var bones := ["body","tail_1","tail_2","tail_3"] if aquatic else ["head","ear_l","ear_r"]
	if species in ["ostrich","cassowary"]:bones.append("neck")
	for bone in bones:
		var index := rig.find_bone(bone)
		if index<0:
			continue
		var target := NodePath(path+":"+bone)
		var track := anim.find_track(target,Animation.TYPE_ROTATION_3D)
		if track<0:
			track = anim.add_track(Animation.TYPE_ROTATION_3D)
			anim.track_set_path(track,target)
		else:
			for i in range(anim.track_get_key_count(track)-1,-1,-1):
				anim.track_remove_key(track,i)
		var original := base.find_track(target,Animation.TYPE_ROTATION_3D)
		var inv := rig.get_bone_global_rest(index).basis.orthonormalized().inverse()
		for i in 25:
			var phase := TAU*i/24.0
			var time := base.length*i/24.0
			var q := rig.get_bone_rest(index).basis.get_rotation_quaternion()
			if original>=0:
				q = base.rotation_track_interpolate(original,minf(time,base.length-.00001))
			var axis := Vector3.RIGHT
			var angle := .021*sin(phase)+.006*sin(phase*2)
			if bone=="neck":
				angle=.105*(1.-cos(phase))
			elif bone=="head" and species in ["ostrich","cassowary","tufted_capuchin","tree_kangaroo"]:
				angle=.11*sin(phase)+.028*sin(phase*2)
			elif bone=="body":
				angle = .085*(1.0-cos(phase))
			elif bone.begins_with("tail"):
				axis = Vector3.UP
				var order := int(bone.right(1))
				angle = (.075+.026*order)*sin(phase-.72*order)
			elif bone.begins_with("ear"):
				axis = Vector3.FORWARD
				angle = .14*pow(maxf(0,sin(phase+(.36 if bone=="ear_r" else 0))),10)
			anim.rotation_track_insert_key(track,time,(q*Quaternion((inv*axis).normalized(),angle)).normalized())
	anim.loop_mode = Animation.LOOP_LINEAR
	return anim

# The old sleeping root sank 23 cm, deeper than the new belly clearance.
# Keep the folded legs, but limit the turn so the jaw clears the shoulder.
static func capybara_pose(rig:Skeleton3D,player:AnimationPlayer,base:Animation)->Animation:
	var pose:Animation = base.duplicate()
	var upright := player.get_animation("idle")
	var path := str(player.get_node(player.root_node).get_path_to(rig))
	for bone in ["root","head","leg_f_l","leg_f_r","leg_b_l","leg_b_r"]:
		var target := NodePath(path+":"+bone)
		var kind := Animation.TYPE_POSITION_3D if bone=="root" else Animation.TYPE_ROTATION_3D
		var t := pose.find_track(target,kind)
		var ref := upright.find_track(target,kind)
		if t<0 or ref<0:
			continue
		for i in pose.track_get_key_count(t):
			if bone=="root":
				var origin:Vector3 = pose.track_get_key_value(t,i)
				origin.y = -.098
				pose.track_set_key_value(t,i,origin)
			else:
				var rest:Quaternion = pose.track_get_key_value(t,i)
				var neutral := upright.rotation_track_interpolate(ref,0.0)
				var blend := .23 if bone=="head" else .80 if bone.begins_with("leg_f") else .84
				pose.track_set_key_value(t,i,neutral.slerp(rest,blend))
	return pose

static func ground_caps(player:AnimationPlayer,lib:AnimationLibrary,model:Node3D):
	var rig:Skeleton3D = model.find_children("*","Skeleton3D",true,false)[0]
	var target := NodePath(str(player.get_node(player.root_node).get_path_to(rig))+":root")
	for clip in CONTACT:
		var source := lib.get_animation(clip)
		if source == grounded.get(clip):
			continue
		if not grounded.has(clip):
			var t := source.find_track(target,Animation.TYPE_POSITION_3D)
			if t<0:
				continue
			var anim:Animation = source.duplicate()
			for i in range(anim.track_get_key_count(t)-1,-1,-1):
				anim.track_remove_key(t,i)
			var offsets:Array = CONTACT[clip]
			for i in offsets.size()+1:
				var time := source.length*i/offsets.size()
				var v := source.position_track_interpolate(t,time if i<offsets.size() else 0.0)
				v.y += offsets[i%offsets.size()]
				anim.position_track_insert_key(t,time,v)
			grounded[clip] = anim
		lib.remove_animation(clip)
		lib.add_animation(clip,grounded[clip])

# The motion model is also used for climbing, swimming and age scaling. Only
# change the root translation on the rest clip, in the rig's own coordinates.
static func align_rest(model:Node3D,rig:Skeleton3D,player:AnimationPlayer,anim:Animation,lift:float):
	var roots:=rig.get_parentless_bones()
	if roots.size()!=1:return
	var bone:=roots[0]
	var path:=NodePath(str(player.get_node(player.root_node).get_path_to(rig))+":"+rig.get_bone_name(bone))
	var t:=anim.find_track(path,Animation.TYPE_POSITION_3D)
	if t<0:
		t=anim.add_track(Animation.TYPE_POSITION_3D)
		anim.track_set_path(t,path)
		anim.position_track_insert_key(t,0,rig.get_bone_rest(bone).origin)
	var basis:=Basis.IDENTITY
	var node:Node=rig
	while node!=model.get_parent():
		if node is Node3D:basis=node.transform.basis*basis
		node=node.get_parent()
	var offset:=basis.inverse()*(Vector3.UP*lift)
	for i in anim.track_get_key_count(t):
		var pos:Vector3=anim.track_get_key_value(t,i)
		anim.track_set_key_value(t,i,pos+offset)
