extends SceneTree
## Compare transformed rear-foot travel during stance to actual body travel.
## A passing clip must offset forward movement at two animal sizes.
var failures:=0
func _initialize():
	call_deferred("run")

func run():
	var park:Node=load("res://Park.tscn").instantiate()
	park.save_path="user://gait-test.cfg"
	root.add_child(park)
	park.set_process(false)
	park.set_speed(1)
	for specimen in [["lion","F"],["lion","M"],["giraffe","F"],["zebra","F"],["tiger","F"],["jaguar","F"],["leopard","F"],["cheetah","F"],["eurasian_lynx","F"],["snow_leopard","F"],["wolf","F"],["fox","F"],["dingo","F"],["hyena","F"]]:
		var key:String=specimen[0]
		var record:Dictionary=park.population.founder(200+park.animals.size(),key,specimen[1],6,.5,key)
		park.population.records.append(record)
		park.append_individual(record,Vector3.ZERO,false)
		var i:int=park.animals.size()-1
		var body:Node3D=park.animals[i]
		if key=="lion":
			var mane:=body.find_child("Mane",true,false) as MeshInstance3D
			if not mane or mane.visible!=(specimen[1]=="M"):
				print("FAIL mane ",specimen[1])
				failures+=1
			else:print("PASS mane ",specimen[1])
		var player:AnimationPlayer=park.players[i]
		player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		var rig:Skeleton3D=body.find_children("*","Skeleton3D",true,false)[0]
		var foot:=rig.find_bone("leg_b_r_paw")
		if foot<0:
			push_error("missing paw")
			quit(2)
			return
		for clip in ["walk","run"]:
			var speed:float=park.population.profile(record).speed*(1.55 if clip=="run" else 1.)
			for size in [1.,.78]:
				body.scale=Vector3.ONE*size
				player.stop()
				body.remove_meta("motion_semantic")
				park.animate(i,clip,speed)
				var points:=[]
				# Smaller walkers need a longer contact sample to cover 10 cm.
				# Retain the original drift check and also test the longer span.
				var spans:=[.22]
				if key in ["fox","dingo"] and clip=="walk":spans.append(.35)
				for fraction in [.10,.32,.45] if spans.size()==2 else [.10,.32]:
					player.seek(player.current_animation_length*fraction,true)
					points.append((rig.global_transform*rig.get_bone_global_pose(foot)).origin.x)
				var distance:float=speed*spans.back()*player.current_animation_length/player.speed_scale
				var drift:float=0.
				for j in spans.size():
					var travel:float=speed*spans[j]*player.current_animation_length/player.speed_scale
					drift=maxf(drift,absf(travel+points[j+1]-points[0]))
				var ok:bool=drift<.01 and distance>.1
				print("PASS " if ok else "FAIL ",key," ",specimen[1]," ",clip," ",size," travel=",distance," slip=",drift)
				if not ok:failures+=1
	park.queue_free()
	await process_frame
	quit(1 if failures else 0)
