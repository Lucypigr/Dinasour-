extends RefCounted
## Camera stays interactive independently of the simulation clock.
var camera: Camera3D
var bounds: Rect2
var watching := true
var subject := 0
var orbit := -0.55
var eye_distance := 3.8
var eye_height := 0.25
var center := Vector3(0, 0, 0.3)
var heading := atan2(17.0, 4.0)
var overview_size := 11.8

func _init(cam: Camera3D, park_bounds: Rect2):
	camera = cam
	bounds = park_bounds

func set_view(close: bool, animal: Node3D):
	watching = close
	if close:
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.fov = 44
		track(animal)
	else:
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		apply_overview()

func track(animal: Node3D):
	var focus := animal.global_position + Vector3.UP * maxf(0.48,float(animal.get_meta("focus_height",0.48)))
	var direction := Vector3(cos(orbit)*cos(eye_height), sin(eye_height), sin(orbit)*cos(eye_height))
	camera.global_position = focus + direction * eye_distance
	camera.look_at(focus)

func apply_overview():
	camera.size = overview_size
	camera.global_position = center + Vector3(cos(heading)*17.0, 13.0, sin(heading)*17.0)
	camera.look_at(center)

func project_ground(p: Vector2) -> Vector3:
	var ray := camera.project_ray_normal(p)
	var origin := camera.project_ray_origin(p)
	if absf(ray.y) < 0.0001:
		return center
	return origin - ray * (origin.y / ray.y)

func pan(delta: Vector2):
	if watching:
		orbit -= delta.x * 0.009
		eye_height = clampf(eye_height + delta.y * 0.006, 0.12, 0.9)
	else:
		var offset := project_ground(Vector2.ZERO) - project_ground(delta)
		center.x = clampf(center.x + offset.x, bounds.position.x, bounds.end.x)
		center.z = clampf(center.z + offset.z, bounds.position.y, bounds.end.y)
		apply_overview()

func zoom(factor: float):
	if watching:
		eye_distance = clampf(eye_distance * factor, 2.2, 12.0)
	else:
		overview_size = clampf(overview_size * factor, 4.0, 42.0)
		apply_overview()

func rotate_view():
	if watching:
		orbit += PI / 4.0
	else:
		heading += PI / 4.0
		apply_overview()
