extends "res://tests/marine_suite.gd"
## Catch stale marine previews and platform leaks after switching species.
func run():
	if OS.get_environment("XDG_DATA_HOME").is_empty():quit(2);return
	await fresh("user://water-catalog.cfg")
	p.market.open()
	for key in S.PHASE245+["deer"]:
		p.market.select_species(key)
		check(p.market.preview_key==key and p.market.preview_water.visible==S.MARINE.has(key),key+" market stage")
	p.market.close()
	p.guide.open_encyclopedia("whale_shark")
	for key in S.PHASE245+["deer"]:
		p.guide.select_dino(key)
		var aquatic:=S.MARINE.has(key)
		check(p.guide.species==key and p.guide.gallery_floor.visible!=aquatic and p.guide.gallery_water.visible==aquatic,key+" gallery floor and water")
	p.guide.close_gallery()
	p.cash=1000000
	p.sandbox=true
	var gate:=build_enclosure()
	setup_tank("reef_manta",gate)
	p.market.select_species("reef_manta")
	p.market.target=gate
	check(p.market.buy(),"ray acquired")
	p.selected=p.animals.size()-1
	p.set_view(true)
	var posts:MultiMeshInstance3D=p.aquarium.posts
	check(posts.material_override!=null and posts.material_override.get_shader_parameter("subject_depth")>0.,"foreground post clipping enabled")
	p.set_view(false)
	check(posts.material_override==null,"overview restores posts")
	p.selected=0
	p.set_view(true)
	check(posts.material_override==null,"land species leaves posts intact")
	p.queue_free()
	await process_frame
	quit(int(fails>0))
