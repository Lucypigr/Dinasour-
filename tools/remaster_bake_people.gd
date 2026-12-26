extends SceneTree
## Recreate the shared garment, equipment and distance meshes before Web export.
const People=preload("res://ParkPeople.gd")
func _initialize():
	People.baking=true
	var meshes:=Resource.new()
	for t in 10:
		var person:=Node3D.new()
		People.dress(person,t)
		People.proxy(t)
		person.free()
	meshes.set_meta("pieces",People.library)
	print(People.library.size()," shared meshes")
	quit(ResourceSaver.save(meshes,"res://art/wardrobe.res",ResourceSaver.FLAG_COMPRESS))
