extends RefCounted
## Rigs with a single visible pose across all 12 samples in the V1.6 audit.
## Preserve the imported stance and root. Animate the head and ears in local space.
const REST = ["tufted_capuchin","cheetah","cape_buffalo","tree_kangaroo","eurasian_lynx",
	"cassowary","thomson_gazelle","hippo","capybara","lion","giraffe","zebra","jaguar",
	"tapir","moose","wildebeest","impala","warthog","leopard","hyena","ostrich",
	"green_iguana","amazon_milk_frog","white_lipped_tree_frog"]
const FISH = ["blacktip_reef_shark","scalloped_hammerhead","blue_tang","lionfish","threadfin_butterflyfish"]
static var loops := {}

static func install(model:Node3D, player:AnimationPlayer, species:String, sources:Dictionary):
	var aquatic := species in FISH
	if not aquatic and species not in REST:
		return
	var clip := "water_forage" if aquatic else "rest"
	var lib := player.get_animation_library("")
	if not lib.has_animation(clip):
		return
	var base := lib.get_animation(clip)
	if loops.get(species) != base:
		if not loops.has(species):
			var skeletons := model.find_children("*","Skeleton3D",true,false)
			if skeletons.is_empty():
				return
			var rig:Skeleton3D = skeletons[0]
			loops[species] = make_loop(rig,player,base,aquatic)
		lib.remove_animation(clip)
		lib.add_animation(clip,loops[species])
	sources[clip] = "derived foraging stroke" if aquatic else "derived resting gesture"

static func make_loop(rig:Skeleton3D, player:AnimationPlayer, base:Animation, aquatic:bool)->Animation:
	var anim:Animation = base.duplicate()
	var path := str(player.get_node(player.root_node).get_path_to(rig))
	var bones := ["body","tail_1","tail_2","tail_3"] if aquatic else ["head","ear_l","ear_r"]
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
			if bone=="body":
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
