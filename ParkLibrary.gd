extends "res://Habitat.gd"
## Home catalogue shares the real viewer, without a live park, simulation or save.
var insets:=Vector4.ZERO
var preview_session:=true
var save_path:="user://pond-title-preview.cfg"
var guide:=preload("res://ParkGuide.gd").new()
var ui:=Control.new()

func _ready():
	for unused in [camera,sun,bowl,starter_gate]:unused.free()
	var layer:=CanvasLayer.new()
	add_child(layer)
	layer.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.theme=preload("res://ParkTheme.gd").create_theme()
	var prefs:=ConfigFile.new()
	if prefs.load("user://park-ui.cfg")==OK:ui.theme.default_font_size=[16,18,20][clampi(int(prefs.get_value("ui","scale",0)),0,2)]
	guide.park=self
	add_child(guide)
	guide.build_gallery()
	guide.modal="gallery"
	guide.set_catalog_mode(true)
	guide.gallery.show()
	guide.gallery_view.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
	get_viewport().size_changed.connect(resize)
	resize()
	guide.select_dino("capybara")

func resize():
	if OS.has_feature("web"):
		var parsed:Variant=JSON.parse_string(str(JavaScriptBridge.eval("(function(){let e=document.createElement('div');e.style.cssText='position:fixed;visibility:hidden;padding:env(safe-area-inset-top) env(safe-area-inset-right) env(safe-area-inset-bottom) env(safe-area-inset-left)';document.body.appendChild(e);let s=getComputedStyle(e),a=[s.paddingLeft,s.paddingTop,s.paddingRight,s.paddingBottom].map(parseFloat);e.remove();return JSON.stringify(a)})()")))
		if parsed is Array and parsed.size()==4:insets=Vector4(parsed[0],parsed[1],parsed[2],parsed[3])
	guide.gallery.offset_left=8+insets.x
	guide.gallery.offset_top=8+insets.y
	guide.gallery.offset_right=-8-insets.z
	guide.gallery.offset_bottom=-8-insets.w
	guide.adapt(get_viewport().get_visible_rect().size-Vector2(insets.x+insets.z,insets.y+insets.w))

func return_home():
	get_tree().change_scene_to_file.call_deferred("res://ParkTitle.tscn")
