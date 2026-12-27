extends SceneTree
var failures:=0
func check(v:bool,label:String):
	print("PASS " if v else "FAIL ",label)
	if not v:failures+=1
func _initialize():call_deferred("run")

func frames():
	for i in 5:await process_frame

func contained(rect:Rect2,extent:Vector2i)->bool:
	return rect.position.x>=-1 and rect.position.y>=-1 and rect.end.x<=extent.x+1 and rect.end.y<=extent.y+1

func run():
	var p:Node=load("res://Park.tscn").instantiate()
	p.save_path="user://phase27-test.cfg"
	DirAccess.remove_absolute(p.save_path)
	root.add_child(p)
	p.set_process(false)
	p.set_speed(0)
	p.cash=3000
	var ux:Node=p.ux
	for extent in [Vector2i(390,844),Vector2i(844,390),Vector2i(820,400),Vector2i(1280,720)]:
		root.size=extent
		await frames()
		check(contained(p.ui.get_child(0).get_global_rect(),extent),"HUD fits "+str(extent))
		check(contained(p.ui.get_child(1).get_global_rect(),extent),"bottom fits "+str(extent))
		check(contained(ux.cat_scroll.get_global_rect(),extent),"category scroll fits "+str(extent))
		check(ux.category_buttons.keys()==["build","animal","staff","manage","book"],"five stable entrances "+str(extent))
		ux.setting_button.pressed.emit()
		await frames()
		check(ux.settings_row.is_visible_in_tree() and p.guide.dino_button.is_visible_in_tree(),"secondary settings and observation "+str(extent))
		ux.setting_button.pressed.emit()
		await frames()
		for b in ux.category_buttons.values():
			check(b.custom_minimum_size.y>=44 and b.icon!=null,"large icon "+b.text+" "+str(extent))
		for size in 3:
			ux.set_scale(size)
			await frames()
			check(contained(ux.scroll.get_global_rect(),extent),"catalog size %d %s"%[size,extent])
		ux.set_scale(0)
		ux.open_category("build")
		await frames()
		check(contained(ux.scroll.get_global_rect(),extent),"construction viewport "+str(extent))
		check(p.buttons.columns==2 if extent.x<600 else p.buttons.columns==99,"responsive columns "+str(extent))
		p.exit_construction()
		p.market.open()
		await frames()
		check(contained(p.market.panel.get_global_rect(),extent),"market bounded "+str(extent))
		p.market.close()
		p.research.open()
		await frames()
		check(contained(p.research.panel.get_global_rect(),extent),"research bounded "+str(extent))
		p.research.close()
		p.management.open()
		await frames()
		check(contained(p.management.panel.get_global_rect(),extent),"management bounded "+str(extent))
		for tab in 8:
			p.management.choose_tab(tab)
			await frames()
			check(contained(p.management.panel.get_global_rect(),extent),"management tab %d %s"%[tab,extent])
		p.management.close()
		p.progress.open()
		await frames()
		check(contained(p.progress.panel.get_global_rect(),extent),"progress bounded "+str(extent))
		p.progress.close()
		p.guide.open_encyclopedia()
		await frames()
		check(contained(p.guide.gallery.get_global_rect(),extent),"encyclopedia bounded "+str(extent))
		p.guide.close_gallery()
		p.guide.open_gallery()
		await frames()
		check(contained(p.guide.gallery.get_global_rect(),extent),"observation bounded "+str(extent))
		p.guide.close_gallery()
		p.guide.open_help()
		await frames()
		check(contained(p.guide.help_panel.get_global_rect(),extent),"help bounded "+str(extent))
		p.guide.close_help()
	ux.open_category("scenery")
	var seen:Dictionary={}
	for c in p.habitat_art.CATEGORIES.size():
		if c==0 or c==3:continue
		p.habitat_art.category=c
		for page in ceili(p.habitat_art.CATEGORIES[c].size()/4.0):
			p.habitat_art.page=page
			p.draw_buttons()
			await frames()
			for b in p.buttons.get_children():
				if not b.has_meta("preview_key"):continue
				var key:String=b.get_meta("preview_key")
				seen[key]=true
				check(b.icon!=null and b.text.contains(str(p.BUILD_CATALOG.PROPS[key][1])) and not str(b.get_meta("description")).is_empty(),"scenery card "+key)
	check(seen.size()==p.BUILD_CATALOG.PROPS.size(),"all original and climate scenery entries")
	var pictures:Dictionary={}
	for key in seen:
		var art:String=ux.prop_art(key)
		check(not pictures.has(art),"distinct original pictogram "+key)
		pictures[art]=true
	var cached:Texture2D=ux.icon("prop:ball")
	check(cached==ux.icon("prop:ball"),"cached icon texture reused")
	p.habitat_art.category=1
	p.habitat_art.page=0
	p.habitat_art.select_prop("ball")
	await frames()
	check(ux.panel_state=="placement" and p.guide.find_button(p.ui,"取消")!=null,"placement separates cancel")
	var before:int=p.cash
	p.habitat_art.cancel_prop()
	p.habitat_art.update()
	await frames()
	check(p.cash==before and ux.panel_state=="expanded","cancel no charge")
	p.habitat_art.close()
	ux.open_category("build")
	for mode in ["path","fence"]:
		p.select_build_mode(mode)
		await frames()
		var table:Dictionary=p.BUILD_CATALOG.ROADS if mode=="path" else p.BUILD_CATALOG.FENCES
		for key in table:
			var label:String="%s −%d"%[table[key][0],table[key][1]]
			var card:Button=null
			for b in p.buttons.get_children():
				if b.get_meta("base_title","")==label:card=b
			check(card!=null and card.icon!=null and not str(card.get_meta("description","")).is_empty(),"style card "+mode+" "+key)
	p.select_build_mode("path")
	p.choose_build_style("staff")
	await frames()
	check(p.build_style=="staff" and p.cash==before,"road selection no purchase")
	p.construction_tap(p.construction.cell_world(Vector2i(6,1)))
	await frames()
	check(ux.panel_state=="placement","road placement state")
	p.cancel_construction()
	p.exit_construction()
	ux.open_category("guest")
	for page in 2:
		p.guest_page=page
		p.draw_buttons()
		await frames()
		for key in (["food","drink","toilet","bench","bin"] if page==0 else ["restaurant","souvenir","pavilion","education"]):
			check(p.guide.find_button(p.ui,p.guests.LABEL[key]+" −")!=null,"service card "+key)
	p.select_guest_tool("bin")
	var spot:Variant=null
	for x in range(-8,8):
		for y in range(-4,6):
			var c:=Vector2i(x,y)
			if p.guests.valid_site(c) and not p.guests.facilities.has(c):spot=c;break
		if spot!=null:break
	check(spot!=null,"legal service preview site")
	if spot!=null:
		before=p.cash
		p.guest_preview=spot
		p.draw_buttons()
		check(p.guest_preview_valid() and p.cash==before,"service preview does not charge")
		p.confirm_guest()
		check(p.guests.facilities.get(spot)=="bin" and p.cash==before-p.guests.COST.bin,"service confirm exact charge")
		p.confirm_guest()
		check(p.cash==before-p.guests.COST.bin,"service confirm cannot repeat")
	p.select_guest_tool("")
	check(p.guest_preview==null,"service cancel clears preview")
	p.exit_guests()
	ux.collapsed=true
	ux.sync()
	await frames()
	check(not ux.scroll.visible and ux.cat_scroll.visible,"collapsed categories")
	ux.reveal("自由建造")
	await frames()
	check(ux.scroll.visible,"tutorial reveal")
	var touch:=InputEventScreenTouch.new()
	touch.index=3
	touch.position=ux.category_buttons["build"].get_global_rect().get_center()
	touch.pressed=true
	p._input(touch)
	check(p.ui_touches.has(3),"UI touch starts blocked")
	touch.pressed=false
	touch.position=Vector2(200,200)
	p._input(touch)
	check(p.ui_touches.is_empty() and p.gesture.touches.is_empty(),"UI release outside no tap")
	print("Phase 27 failures: ",failures)
	quit(0 if failures==0 else 1)
