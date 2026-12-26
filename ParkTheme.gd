extends RefCounted
## Original journal controls with existing Kenney pictograms.
const BASE="res://art/formal/ui/"
static func tex(key:String)->Texture2D:
	return load(BASE+key+(".svg" if key.begins_with("journal_") else ".png"))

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

static func surface(fill:String,border:String,radius:int=12,px:int=7,py:int=4)->StyleBoxFlat:
	var box:=style(fill,border,radius)
	box.set_content_margin_all(px)
	box.content_margin_top=py
	box.content_margin_bottom=py
	return box

static func apply(theme:Theme):
	var panel:=skin("journal_panel",17,Color.WHITE,Vector2(8,6))
	var plain:=skin("panel_brown_dark",8,Color.WHITE,Vector2(10,6))
	for key in ["PanelContainer","Panel","PopupPanel","PopupMenu","TabContainer"]:
		theme.set_stylebox("panel",key,panel)
	for key in ["Button","OptionButton","CheckButton","CheckBox","LinkButton","MenuButton"]:
		theme.set_stylebox("normal",key,skin("journal_key",13,Color.WHITE,Vector2(7,4)))
		theme.set_stylebox("hover",key,surface("315d4f","88c79e"))
		theme.set_stylebox("pressed",key,skin("journal_active",13,Color.WHITE,Vector2(7,4)))
		theme.set_stylebox("hover_pressed",key,skin("journal_active",13,Color.WHITE,Vector2(7,4)))
		theme.set_stylebox("disabled",key,surface("152f2e","54746c55"))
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
	theme.set_stylebox("normal","LineEdit",skin("journal_off",13,Color.WHITE,Vector2(12,7)))
	theme.set_stylebox("focus","LineEdit",surface("0a201f","d8c584",12,12,7))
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
		theme.set_stylebox("tab_selected",k,skin("journal_active",13,Color.WHITE,Vector2(7,4)))
		theme.set_stylebox("tab_unselected",k,surface("152f2e","54746c55"))
		theme.set_stylebox("tab_hovered",k,skin("journal_key",13,Color.WHITE,Vector2(7,4)))
		theme.set_color("font_selected_color",k,Color("fff4cf"))
	theme.set_stylebox("hover","PopupMenu",skin("journal_active",13,Color.WHITE,Vector2(7,4)))
	theme.set_icon("checked","PopupMenu",tex("icon_checkmark"))
	theme.set_icon("unchecked","PopupMenu",tex("icon_cross"))
	for k in ["HBoxContainer","VBoxContainer","GridContainer"]:
		theme.set_constant("separation",k,5)

static var shared_font:FontFile
static func ui_font()->FontFile:
	if shared_font==null:shared_font=make_font()
	return shared_font

static func create_theme()->Theme:
	var theme := Theme.new()
	theme.default_font=ui_font()
	theme.default_font_size=16
	apply(theme)
	return theme

static func make_font()->FontFile:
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
	var supplement:=preload("res://ParkUIFallback.gd")
	var tc:=FontFile.new()
	tc.data=Marshalls.base64_to_raw(supplement.TC).decompress(supplement.TC_SIZE,FileAccess.COMPRESSION_DEFLATE)
	var symbols:=FontFile.new()
	symbols.data=Marshalls.base64_to_raw(supplement.SYMBOL).decompress(supplement.SYMBOL_SIZE,FileAccess.COMPRESSION_DEFLATE)
	font.fallbacks=[tc,symbols,transit_font,extra_font,wetland_font,bird_font,marine_font,title_font,lesson_font,climate_font,build_font]
	return font
