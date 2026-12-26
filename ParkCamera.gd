extends RefCounted
## Camera stays interactive independently of the simulation clock.
var camera: Camera3D
var terrain: RefCounted
var bounds: Rect2
var watching := true
var subject := 0
var manual_orbit:=false
var orbit := -0.55
var eye_distance := 3.8
var close_min:=2.2
var close_max:=12.0
var eye_height := 0.25
var center := Vector3(0, 0, 0.3)
var heading := atan2(17.0, 4.0)
var overview_size := 16.0
var filtered_focus:=Vector3.ZERO
var tracked_id:=0
var default_near:float
var fitted_distance:=0.0
var wing_distance:=1.

func _init(cam: Camera3D, park_bounds: Rect2):
	camera = cam
	default_near=cam.near
	bounds = park_bounds

func set_view(close: bool, animal: Node3D):
	watching = close
	if close:
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.fov = 44
		track(animal)
	else:
		camera.near=default_near
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		apply_overview()

func track(animal: Node3D,delta:float=-1.0):
	var exhibit:bool=animal.get_meta("exhibit_animal",false)
	var small:=exhibit or animal.has_meta("small_swimmer")
	# Keep large specimens inside the portrait frame without moving the
	# camera through the tank wall. Preserve user zoom and orbit on rotation.
	var span:float=animal.get_meta("swimmer_span",0.)*animal.scale.x
	var fov:=44.
	if span>0 and not small:
		var pixels:=camera.get_viewport().get_visible_rect().size
		var aspect:=pixels.x/maxf(1.,pixels.y)
		var fit:=clampf(span*1.95,2.6,11.5)
		fov=clampf(rad_to_deg(2.*atan(.66*span/(fit*aspect))),44.,90.)
	if not is_equal_approx(camera.fov,fov):camera.fov=fov
	close_min=.07 if small else 2.2
	var motion:Node3D=animal.get_meta("motion_model")
	var lift:float=motion.position.y-float(motion.get_meta("base_y",0)) if exhibit and motion!=null else 0.0
	var focus := animal.global_position + Vector3.UP * (lift+maxf(.012 if small else .25,float(animal.get_meta("focus_height",0.48))*animal.scale.y))
	var id:int=animal.get_instance_id()
	var distance:=eye_distance
	var key:String=animal.get_meta("species_key","")
	var box:AABB=preload("res://ParkCatalogBounds.gd").BOX.get(key,AABB())
	var extent:=box.size*animal.scale
	var radius:=extent.length()*.5
	if span==0 and not small and radius>0:
		# Preserve relative zoom when the phone rotates. Leave room for both HUD edges.
		var screen:=camera.get_viewport().get_visible_rect().size
		var aspect:=screen.x/maxf(1.,screen.y)
		var fit:=maxf(maxf(extent.x,extent.z)*maxf(2.1,1.95/minf(aspect,1.)),extent.y*3.8)
		distance=maxf(distance,fit*eye_distance/maxf(.01,fitted_distance)) if fitted_distance>0 else distance
		distance=maxf(distance,radius*1.16)
		close_min=maxf(.12,fitted_distance*(.8 if aspect<1. else .73))
	if animal.has_meta("wing_span"):
		var player:AnimationPlayer=animal.get_meta("animation_player")
		var airborne:bool=player.current_animation in ["takeoff","flap","glide","land"]
		var pixels:=camera.get_viewport().get_visible_rect().size
		var aspect:=pixels.x/maxf(1.,pixels.y)
		# Pull out for spread wings relative to the player's chosen zoom.
		var reference:float=animal.get_meta("ground_distance",eye_distance)
		var wings:float=animal.get_meta("wing_span")*animal.scale.x
		var fit:=maxf(1.64,1.57/maxf(.2,aspect))*wings
		var ratio:=maxf(1.,fit/maxf(.01,reference)) if airborne else 1.
		if delta<0 or tracked_id!=id:wing_distance=ratio
		else:wing_distance=lerpf(wing_distance,ratio,1.-exp(-10.*delta))
		distance*=wing_distance
	if delta<0 or tracked_id!=id or filtered_focus.distance_squared_to(focus)>25.0:
		filtered_focus=focus
	else:
		filtered_focus=filtered_focus.lerp(focus,1.0-exp(-12.0*delta))
	tracked_id=id
	focus=filtered_focus
	var direction := Vector3(cos(orbit)*cos(eye_height), sin(eye_height), sin(orbit)*cos(eye_height))
	camera.global_position = focus + direction * distance
	if terrain!=null:
		camera.global_position.y=maxf(camera.global_position.y,terrain.height_at(camera.global_position)+(.035 if small else .7))
		# Raise the eye above intervening ridges, not just the ground at the eye.
		if span==0 and not small:
			var eye:=camera.global_position
			for i in range(1,8):
				var part:=i*.125
				var at:=focus.lerp(eye,part)
				eye.y+=maxf(0.,terrain.height_at(at)+.09-at.y)/part
			# Buildings use a common two-metre local footprint, scaled by each site.
			for block:Node3D in camera.get_tree().get_nodes_in_group("view_obstacles"):
				if not block.is_visible_in_tree() or block.get_world_3d()!=camera.get_world_3d():continue
				if block.global_position.distance_squared_to(focus)>pow(distance+5.,2):continue
				var local:=block.global_transform.affine_inverse()
				var start:Vector3=local*focus
				var finish:Vector3=local*eye
				var hit:Variant=AABB(Vector3(-1.04,0,-1.04),Vector3(2.08,1.95,2.08)).intersects_segment(start,finish)
				if hit!=null:
					var t:=clampf(start.distance_to(hit)/maxf(.01,start.distance_to(finish)),.2,1.)
					var roof:float=block.to_global(Vector3.UP*2.).y
					eye.y=maxf(eye.y,focus.y+(roof-focus.y)/t)
			camera.global_position=eye
	camera.look_at(focus)
	# Keep the lower screen ray above ground at the near plane on narrow phones.
	var depth:=camera.global_position.distance_to(focus)
	var padding:=maxf(radius*1.25,extent.y)+box.get_center().length()*animal.scale.x*.25
	if animal.has_meta("wing_span"):padding=maxf(padding,animal.get_meta("wing_span")*animal.scale.x)
	var plane:=maxf(.01,depth-padding) if radius>0 and not small and span==0 else .01
	if terrain!=null:
		var ground:float=terrain.height_at(camera.global_position)
		var ray:float=camera.basis.z.y+camera.basis.y.y*tan(deg_to_rad(camera.fov*.5))
		plane=minf(plane,maxf(.01,(camera.global_position.y-ground-.08)/maxf(.1,ray)))
	camera.near=plane

# A few axial samples approximate the bulk of nearby swimmers. Score only
# points between the camera and subject, ignoring fish in the background.
func swimmer_obstruction(samples:Array[Vector4],angle:float)->float:
	var dir:=Vector3(cos(angle)*cos(eye_height),sin(eye_height),sin(angle)*cos(eye_height))
	var occlusion:=0.
	for point in samples:
		var offset:=Vector3(point.x,point.y,point.z)
		var depth:=offset.dot(dir)
		if depth<=0 or depth>eye_distance+point.w:continue
		var d2:=offset.length_squared()-depth*depth
		occlusion=maxf(occlusion,1.-d2/(point.w*point.w))
	return occlusion

func avoid_swimmers(animal:Node3D,animals:Array,dt:float,initial:bool):
	if manual_orbit or dt==0:return
	var focus:=animal.global_position+Vector3.UP*float(animal.get_meta("focus_height"))*animal.scale.y
	var padding:=minf(.8,.21*float(animal.get_meta("swimmer_span"))*animal.scale.x)
	var samples:Array[Vector4]=[]
	var away:=Vector2.ZERO
	for other:Node3D in animals:
		if other==animal or not other.has_meta("swimmer_span"):continue
		var span:float=other.get_meta("swimmer_span")*other.scale.x
		if other.global_position.distance_squared_to(focus)>pow(eye_distance+span,2):continue
		var height:=float(other.get_meta("focus_height"))*other.scale.y
		var center:=other.global_position+Vector3.UP*height-focus
		# Initially look from the outside of a close group. This leaves
		# room for a turn before a larger animal crosses the sightline.
		if initial and center.length()<span*.8+padding:
			away-=Vector2(center.x,center.z).normalized()*span/maxf(center.length(),.1)
		var axis:=other.global_basis.z.normalized()*span
		for j in range(-2,3):
			var offset:=center+axis*j*.18
			var radius:=padding+maxf(.09*span,.81*height)*(1.-.13*absf(j))
			samples.append(Vector4(offset.x,offset.y,offset.z,radius))
	if samples.is_empty():return
	if initial and away.length_squared()>.25 and swimmer_obstruction(samples,away.angle())<.075:
		orbit=away.angle()
		return
	var best:=swimmer_obstruction(samples,orbit)
	if best<.075:return
	var turn:=0.
	for i in range(1,9):
		for sign in [-1.,1.]:
			var step:float=sign*i*PI/12.
			var score:=swimmer_obstruction(samples,orbit+step)+.018*i
			if score<best:
				best=score
				turn=step
		if best<=.018*i:break
	orbit+=turn if initial else clampf(turn,-maxf(dt,0.)*1.33,maxf(dt,0.)*1.33)

func apply_overview():
	camera.size = overview_size
	var distance_scale:=maxf(1.0,overview_size/20.0)
	camera.global_position = center + Vector3(cos(heading)*17.0, 13.0, sin(heading)*17.0)*distance_scale
	camera.look_at(center)

func project_ground(p: Vector2) -> Vector3:
	var flat:=project_plane(p)
	if terrain==null or terrain.elevations.is_empty(): return flat
	var ray:=camera.project_ray_normal(p)
	if ray.y>=-0.001: return flat
	var origin:=camera.project_ray_origin(p)
	var top:=maxf(0.0,(2.01-origin.y)/ray.y)
	var bottom:=maxf(top,(-2.01-origin.y)/ray.y)
	# Search the first crossing (steep viewing rays may intersect more than once).
	var previous:=top
	for i in range(1,33):
		var t:=lerpf(top,bottom,float(i)/32)
		var hit:=origin+ray*t
		if hit.y<=terrain.height_at(hit):
			for j in 12:
				var mid:=(previous+t)*.5
				var probe:=origin+ray*mid
				if probe.y>terrain.height_at(probe): previous=mid
				else: t=mid
			return terrain.grounded(origin+ray*t)
		previous=t
	return flat

func project_plane(p: Vector2) -> Vector3:
	var ray := camera.project_ray_normal(p)
	var origin := camera.project_ray_origin(p)
	if absf(ray.y) < 0.0001:
		return center
	return origin - ray * (origin.y / ray.y)

func pan(delta: Vector2):
	if watching:
		manual_orbit=true
		orbit = wrapf(orbit-delta.x*.009,-PI,PI)
		eye_height = clampf(eye_height + delta.y * 0.006, 0.045, 1.4)
	else:
		var offset := project_plane(Vector2.ZERO) - project_plane(delta)
		center.x = clampf(center.x + offset.x, bounds.position.x, bounds.end.x)
		center.z = clampf(center.z + offset.z, bounds.position.y, bounds.end.y)
		apply_overview()

func zoom(factor: float):
	if watching:
		eye_distance = clampf(eye_distance * factor, close_min, close_max)
	else:
		overview_size = clampf(overview_size * factor, 4.0, 60.0 if bounds.size.x<=110.0 else bounds.size.x*1.2)
		apply_overview()

func transform_pair(factor:float, turn:float):
	# A clockwise finger twist moves the world clockwise around its existing focus.
	if watching:
		manual_orbit=true
		orbit=wrapf(orbit-turn,-PI,PI)
	else:
		heading=wrapf(heading-turn,-PI,PI)
	zoom(factor)

func rotate_view():
	if watching:
		manual_orbit=true
		orbit += PI / 4.0
	else:
		heading += PI / 4.0
		apply_overview()
