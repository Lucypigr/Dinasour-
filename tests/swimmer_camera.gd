extends "res://tests/marine_suite.gd"
func run():
	if OS.get_environment("XDG_DATA_HOME").is_empty():quit(2);return
	seed(470)
	await fresh("user://tank-camera.cfg")
	p.sandbox=true
	p.set_view(false)
	var gate:=build_enclosure()
	setup_tank("whale_shark",gate)
	for key in ["whale_shark","reef_manta"]:
		p.market.select_species(key)
		p.market.target=gate
		check(p.market.buy(),key+" tank admission")
	p.selected=p.animals.size()-1
	p.set_view(true)
	p.set_speed(1)
	var cam:RefCounted=p.camera_control
	var smooth:=true
	var initial:Vector3=p.animals[p.selected].position
	for i in 70:
		var prev:float=cam.orbit
		p.simulate(1./30.)
		p.track_subject(1./30.)
		if absf(cam.orbit-prev)>1.34/30.:smooth=false
	check(smooth,"bounded automatic angular speed")
	check(p.animals[p.selected].position.distance_to(initial)>1.,"ray continues to swim")
	# The previous view put the nearby shark across the tracked silhouette.
	var ray:Node3D=p.animals[p.selected]
	var shark:Node3D=p.animals[p.selected-1]
	var angle:float=cam.orbit
	var axis:=Vector3(cos(angle),0,sin(angle))
	check((shark.position-ray.position).dot(axis)<1.15,"shark center remains behind viewing corridor")
	# Recreate a crossing after the initial shot. An automatic response
	# must be gradual even when the new blocker sits directly on the ray.
	var delta:Vector3=shark.position-ray.position
	cam.orbit=atan2(delta.z,delta.x)
	var crossed:float=cam.orbit
	p.track_subject(1./30.)
	var change:=absf(float(cam.orbit)-crossed)
	check(change>0. and change<.045,"late crossing produces a gradual turn")
	cam.pan(Vector2(-90,5))
	var manual:float=cam.orbit
	for i in 12:p.track_subject(.1)
	check(is_equal_approx(cam.orbit,manual) and cam.manual_orbit,"drag retains manual orbit")
	p.frame_subject()
	check(not cam.manual_orbit,"new framing restores obstruction checks")
	cam.rotate_view()
	manual=cam.orbit
	p.track_subject(.1)
	check(is_equal_approx(cam.orbit,manual) and cam.manual_orbit,"rotate button takes control")
	p.set_view(false)
	check(not p.watching and p.aquarium.posts.material_override==null,"exit releases tracking effects")
	p.queue_free()
	await process_frame
	quit(int(fails>0))
