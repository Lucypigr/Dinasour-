extends SceneTree
## Pay for services on the starter road, advance the real park and reload.
var park:Node
var errors:=0
var out:=OS.get_environment("POND_VISUAL_DIR")
var file:="user://station-check.cfg"

func _initialize():call_deferred("run")

func check(ok:bool,what:String):
	print("PASS " if ok else "FAIL ",what)
	if not ok:errors+=1

func open_park():
	park=load("res://Park.tscn").instantiate()
	park.save_path=file
	root.add_child(park)
	park.set_process(false)
	park.guide.dismiss()
	park.set_speed(0)

func capture(label:String,x:int,size:float,screen:Vector2i):
	if DisplayServer.get_name()=="headless" or out.is_empty():return
	root.size=screen
	park.ui.visible=false
	park.camera_control.center=park.construction.cell_world(Vector2i(x,2))+Vector3.UP*.75
	park.camera_control.heading=-1.325
	park.camera_control.overview_size=size
	park.set_view(false)
	for j in 4:await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	check(img.save_png(out.path_join(label+".png"))==OK,label)
	print("STATS ",label," ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))

func run():
	if OS.get_environment("XDG_DATA_HOME").is_empty():
		quit(2)
		return
	if not out.is_empty():DirAccess.make_dir_recursive_absolute(out)
	root.size=Vector2i(844,390)
	DirAccess.remove_absolute(file)
	open_park()
	park.cash=5000
	var placed:Dictionary={}
	var keys:=["pavilion","education","drink","food","restaurant","souvenir","toilet"]
	for x in range(-5,6):
		var c:=Vector2i(x,2)
		if not park.guests.valid_site(c):continue
		var k:String=keys[placed.size()]
		var budget:int=park.cash
		check(park.guests.build(c,k) and budget-park.cash==park.guests.COST[k],"build "+k)
		placed[c]=k
		if placed.size()==keys.size():break
	print("Placed ",placed)
	check(placed.size()==keys.size(),"seven types")
	park.guests.update_signs()
	await capture("street",-2,17.,Vector2i(1024,542))
	park.set_speed(3)
	var movie:=OS.get_environment("POND_STREET_MOVIE")=="1" and DisplayServer.get_name()!="headless" and not out.is_empty()
	for j in 350:
		if movie and j==250:await capture("start",-2,8.,Vector2i(844,390))
		park.clock.advance(.1,park.simulate)
		if movie and j>=250:
			park.guests.update_signs()
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_png(out.path_join("%03d.png"%(j-250)))!=OK:
				quit(1)
				return
	park.set_speed(0)
	park.guests.update_signs()
	print("TRADE ",park.guests.service_visits," ",park.guests.shop_income," ",park.cash)
	check(park.guests.service_visits>0 and park.guests.shop_income>0,"guests and revenue")
	await capture("trading",-2,9.,Vector2i(844,390))
	await capture("narrow",-2,4.5,Vector2i(390,844))
	var before:int=park.cash
	park.persist()
	park.queue_free()
	await process_frame
	open_park()
	check(park.cash==before,"restore cash")
	for c in placed:
		check(park.guests.facilities.get(c)==placed[c] and park.guests.access(c).has(c+Vector2i.UP),"reopen "+placed[c])
	park.guests.update_signs()
	await capture("loaded",-2,17.,Vector2i(1024,542))
	quit(int(errors>0))
