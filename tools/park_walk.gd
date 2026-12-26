extends "res://tools/remaster_capture.gd"
## A touch walkthrough of the imported Phase 33 park at two CSS sizes.
func settle():
	for frame in 3:await process_frame

func capture(tag:String):
	await settle()
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(out.path_join(tag+".png"))!=OK:quit(1)

func hit(button:Button):
	if button==null or not button.is_visible_in_tree():
		printerr("FAIL missing or hidden touch target")
		quit(4)
		await process_frame
		return
	var parent:=button.get_parent()
	while parent!=null and not parent is ScrollContainer:parent=parent.get_parent()
	if parent:
		parent.ensure_control_visible(button)
		await settle()
	var target:=button.get_global_rect().get_center()
	if not root.get_visible_rect().has_point(target):
		printerr("FAIL offscreen ",button.text,target)
		quit(5)
		return
	for down in [true,false]:
		var touch:=InputEventScreenTouch.new()
		touch.position=target
		touch.pressed=down
		Input.parse_input_event(touch)
		await process_frame
	await settle()

func action(p:Node,name:String):
	for b in p.buttons.get_children():
		if b.visible and b.get_meta("base_title",b.text)==name:
			await hit(b)
			return
	printerr("FAIL action ",name)
	quit(6)
	await process_frame

func shot(key:String,ok:bool):
	await capture(key)
	print("PASS " if ok else "FAIL ",key)
	if not ok:quit(7)

func run():
	if OS.get_environment("XDG_DATA_HOME").is_empty() or DisplayServer.get_name()=="headless":quit(2);return
	out=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	var id:=Slots.import_slot(FileAccess.get_file_as_string("res://docs/phase33/demo.pond"))
	if id.is_empty():quit(3);return
	seed(3333)
	root.size=Vector2i(844,390)
	var p:Node=load("res://Park.tscn").instantiate()
	p.save_path=Slots.path(id)
	root.add_child(p)
	p.guide.dismiss()
	p.set_speed(0)
	p.locate_entrance()
	p.camera_control.overview_size=11
	p.camera_control.apply_overview()
	await capture("gateway")
	p.camera_control.center=Vector3.ZERO
	p.camera_control.overview_size=32
	p.camera_control.apply_overview()
	for size in [Vector2i(390,844),Vector2i(844,390)]:
		root.size=size
		var tag:="%d-"%size.x
		await capture(tag+"view")
		var u:Node=p.ux
		await hit(u.setting_button)
		await shot(tag+"drawer",u.settings_open)
		await hit(u.sections.get_child(3))
		await shot(tag+"settings",u.section==3 and u.zoom_button.is_visible_in_tree())
		await hit(u.setting_button)
		await hit(u.category_buttons.build)
		await shot(tag+"build",not p.build_mode.is_empty())
		await hit(u.tab_buttons.exit)
		await hit(u.category_buttons.staff)
		await shot(tag+"staff",p.staff_mode and not u.settings_open)
		await action(p,"返回")
		await hit(u.category_buttons.animal)
		await action(p,"市場")
		await shot(tag+"animals",p.market.panel.visible and not u.settings_open)
		await action(p,"返回")
		await hit(u.category_buttons.manage)
		await action(p,"財務管理")
		await hit(p.finance.tabs.get_child(1))
		await shot(tag+"finance",p.finance.tab==1 and p.finance.panel.visible)
		p.finance.close()
		u.open_category("manage")
		await settle()
		await action(p,"管理中心")
		await hit(p.management.pages.get_child(2))
		await shot(tag+"guests",p.management.tab==2 and p.management.panel.visible)
		await hit(p.management.back_button)
		u.open_category("manage")
		await settle()
		await action(p,"研究")
		await shot(tag+"science",p.research.panel.visible)
		await action(p,"返回")
		u.category=""
		p.draw_buttons()
		await settle()
	p.queue_free()
	await process_frame
	quit()
