extends SceneTree
## Measure actual imported image data including any mipmaps. No GPU residency claim.
func _initialize():
	call_deferred("run")

func run():
	if DisplayServer.get_name()=="headless" or OS.get_cmdline_user_args().is_empty():
		quit(2)
		return
	var paths:Array[String]=["res://art/peahen.png"]
	for k in OS.get_cmdline_user_args():
		paths.append("res://art/species/%s_0.png"%k)
	var total:=0
	for path in paths:
		var tex:=load(path) as Texture2D
		if not tex:
			quit(2)
			return
		var image:=tex.get_image()
		if not image or image.is_empty():
			quit(3)
			return
		print(path," ",image.get_size()," ",image.get_format()," ",image.get_mipmap_count()," ",image.get_data_size())
		total+=image.get_data_size()
	print("IMAGES ",paths.size()," BYTES ",total)
	quit()
