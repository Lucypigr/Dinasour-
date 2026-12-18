extends RefCounted
## Kenney Adventure + UI Pack nine-slice skins. Color grading retains original
## pixels, borders, and pressed states instead of replacing them with flat shapes.
const BASE="res://art/formal/ui/"
static func tex(key:String)->Texture2D:
	return load(BASE+key+".png")

static func skin(key:String,margin:float=8.0,tint:=Color.WHITE,padding:=Vector2(10,5))->StyleBoxTexture:
	var s:=StyleBoxTexture.new()
	s.texture=tex(key)
	s.set_texture_margin_all(margin)
	s.modulate_color=tint
	s.content_margin_left=padding.x
	s.content_margin_right=padding.x
	s.content_margin_top=padding.y
	s.content_margin_bottom=padding.y
	return s

static func style(bg:String,edge:String,radius:int=8)->StyleBoxFlat:
	var s:=StyleBoxFlat.new()
	s.bg_color=Color(bg)
	s.border_color=Color(edge)
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	return s

static func apply(theme:Theme):
	var panel:=skin("panel_brown_dark_corners_a",12,Color.WHITE,Vector2(12,7))
	var plain:=skin("panel_brown_dark",8,Color.WHITE,Vector2(10,6))
	for key in ["PanelContainer","Panel","PopupPanel","PopupMenu","TabContainer"]:
		theme.set_stylebox("panel",key,panel)
	for key in ["Button","OptionButton","CheckButton","CheckBox","LinkButton","MenuButton"]:
		theme.set_stylebox("normal",key,skin("button_rectangle_depth_border",9,Color.WHITE))
		theme.set_stylebox("hover",key,skin("button_rectangle_depth_border",9,Color("dce9c6")))
		theme.set_stylebox("pressed",key,skin("button_rectangle_border",9,Color("f7edab")))
		theme.set_stylebox("hover_pressed",key,skin("button_rectangle_border",9,Color("f7edab")))
		theme.set_stylebox("disabled",key,skin("button_rectangle_depth_line",9,Color("a9b0a0")))
		var focus:=style("ffffff00","f2d38e",8)
		focus.set_border_width_all(2)
		theme.set_stylebox("focus",key,focus)
		theme.set_color("font_color",key,Color("fff4df"))
		theme.set_color("font_hover_color",key,Color("fff4d3"))
		theme.set_color("font_pressed_color",key,Color("fff5d6"))
		theme.set_color("font_disabled_color",key,Color("a8b09a"))
	theme.set_icon("arrow","OptionButton",tex("arrow_basic_s"))
	for key in ["CheckBox","CheckButton"]:
		theme.set_icon("checked",key,tex("check_square_color_checkmark"))
		theme.set_icon("unchecked",key,tex("check_square_grey"))
		theme.set_icon("on",key,tex("checkbox_beige_checked"))
		theme.set_icon("off",key,tex("checkbox_beige_empty"))
	theme.set_color("font_color","Label",Color("fff4df"))
	theme.set_color("font_color","RichTextLabel",Color("fff4df"))
	theme.set_stylebox("normal","LineEdit",skin("panel_brown_dark",8,Color("c2d0bb")))
	theme.set_stylebox("focus","LineEdit",style("ffffff00","d8c584",5))
	theme.set_color("font_color","LineEdit",Color("fff4df"))
	theme.set_stylebox("background","ProgressBar",skin("progress_white_border",5,Color("526457"),Vector2.ZERO))
	theme.set_stylebox("fill","ProgressBar",skin("progress_green_border",5,Color.WHITE,Vector2.ZERO))
	theme.set_color("font_color","ProgressBar",Color("fff4d8"))
	for k in ["VScrollBar","HScrollBar"]:
		theme.set_stylebox("scroll",k,skin("panel_brown_dark",5,Color("75836b"),Vector2.ZERO))
		theme.set_stylebox("grabber",k,skin("scrollbar_brown",5,Color("c4d1a0"),Vector2.ZERO))
		theme.set_stylebox("grabber_highlight",k,skin("scrollbar_brown",5,Color("f4e9bc"),Vector2.ZERO))
		theme.set_stylebox("grabber_pressed",k,skin("scrollbar_brown",5,Color.WHITE,Vector2.ZERO))
	for k in ["HSlider","VSlider"]:
		theme.set_stylebox("slider",k,skin("slide_horizontal_grey",7,Color("83937c"),Vector2.ZERO))
		theme.set_stylebox("grabber_area",k,skin("slide_horizontal_color",7,Color("c5cc91"),Vector2.ZERO))
		theme.set_icon("grabber",k,tex("slide_hangle"))
		theme.set_icon("grabber_highlight",k,tex("slide_hangle"))
	for k in ["TabContainer","TabBar"]:
		theme.set_stylebox("tab_selected",k,skin("button_rectangle_border",9,Color("f7edab")))
		theme.set_stylebox("tab_unselected",k,skin("button_rectangle_depth_line",9,Color("bdc9b4")))
		theme.set_stylebox("tab_hovered",k,skin("button_rectangle_depth_border",9,Color("dce9c6")))
		theme.set_color("font_selected_color",k,Color("fff4cf"))
	theme.set_stylebox("hover","PopupMenu",skin("button_rectangle_border",8,Color("e8f4cf")))
	theme.set_icon("checked","PopupMenu",tex("icon_checkmark"))
	theme.set_icon("unchecked","PopupMenu",tex("icon_cross"))
	for k in ["HBoxContainer","VBoxContainer","GridContainer"]:
		theme.set_constant("separation",k,5)

static func create_theme()->Theme:
	var theme := Theme.new()
	var font := FontFile.new()
	font.data = Marshalls.base64_to_raw(preload("res://ParkFont.gd").DATA).decompress(preload("res://ParkFont.gd").SIZE, FileAccess.COMPRESSION_DEFLATE)
	var extra_font := FontFile.new()
	extra_font.data=Marshalls.base64_to_raw(preload("res://ParkExtraFont.gd").DATA).decompress(preload("res://ParkExtraFont.gd").SIZE,FileAccess.COMPRESSION_DEFLATE)
	var wetland_font := FontFile.new()
	wetland_font.data=Marshalls.base64_to_raw(preload("res://ParkWetlandFont.gd").DATA).decompress(preload("res://ParkWetlandFont.gd").SIZE,FileAccess.COMPRESSION_DEFLATE)
	var bird_font := FontFile.new()
	bird_font.data=Marshalls.base64_to_raw(preload("res://ParkBirdFont.gd").DATA).decompress(preload("res://ParkBirdFont.gd").SIZE,FileAccess.COMPRESSION_DEFLATE)
	var marine_font := FontFile.new()
	marine_font.data=Marshalls.base64_to_raw(preload("res://ParkMarineFont.gd").DATA).decompress(preload("res://ParkMarineFont.gd").SIZE,FileAccess.COMPRESSION_DEFLATE)
	var title_font:=FontFile.new()
	title_font.data=Marshalls.base64_to_raw(preload("res://ParkTitleFont.gd").DATA).decompress(preload("res://ParkTitleFont.gd").SIZE,FileAccess.COMPRESSION_DEFLATE)
	var lesson_font:=FontFile.new()
	lesson_font.data=Marshalls.base64_to_raw(preload("res://ParkLessonFont.gd").DATA).decompress(preload("res://ParkLessonFont.gd").SIZE,FileAccess.COMPRESSION_DEFLATE)
	var climate_font:=FontFile.new()
	climate_font.data=Marshalls.base64_to_raw(preload("res://ParkClimateFont.gd").DATA).decompress(preload("res://ParkClimateFont.gd").SIZE,FileAccess.COMPRESSION_DEFLATE)
	var build_font:=FontFile.new()
	build_font.data=Marshalls.base64_to_raw(preload("res://ParkBuildFont.gd").DATA).decompress(preload("res://ParkBuildFont.gd").SIZE,FileAccess.COMPRESSION_DEFLATE)
	var transit_font:=FontFile.new()
	transit_font.data=Marshalls.base64_to_raw(preload("res://ParkTransportFont.gd").DATA).decompress(preload("res://ParkTransportFont.gd").SIZE,FileAccess.COMPRESSION_DEFLATE)
	font.fallbacks=[transit_font,extra_font,wetland_font,bird_font,marine_font,title_font,lesson_font,climate_font,build_font]
	theme.default_font = font
	theme.default_font_size = 16
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("142a25ed")
	panel.border_color=Color("52756b")
	panel.set_border_width_all(1)
	panel.shadow_color=Color(0,0,0,.22)
	panel.shadow_size=3
	panel.set_corner_radius_all(8)
	panel.content_margin_left = 8
	panel.content_margin_right = 8
	panel.content_margin_top = 4
	panel.content_margin_bottom = 4
	theme.set_stylebox("panel","PanelContainer",panel)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("31584e")
	normal.border_color=Color("62877a")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(5)
	for state in ["normal","hover","pressed"]:
		var style := normal.duplicate() as StyleBoxFlat
		if state != "normal":
			style.bg_color = Color("577d68")
		theme.set_stylebox(state,"Button",style)
	var disabled:=normal.duplicate() as StyleBoxFlat
	disabled.bg_color=Color("203a33")
	disabled.border_color=Color("354f46")
	theme.set_stylebox("disabled","Button",disabled)
	theme.set_color("font_color","Button",Color("ecf4e9"))
	theme.set_color("font_disabled_color","Button",Color("8da29b"))
	apply(theme)

	return theme
