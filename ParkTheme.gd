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
	var panel:=skin("panel_brown_dark_corners_a",12,Color("8eae94"),Vector2(12,7))
	var plain:=skin("panel_brown_dark",8,Color("8eae94"),Vector2(10,6))
	for key in ["PanelContainer","Panel","PopupPanel","PopupMenu","TabContainer"]:
		theme.set_stylebox("panel",key,panel)
	for key in ["Button","OptionButton","CheckButton","CheckBox","LinkButton","MenuButton"]:
		theme.set_stylebox("normal",key,skin("button_rectangle_depth_border",9,Color("4f6c58")))
		theme.set_stylebox("hover",key,skin("button_rectangle_depth_border",9,Color("778b67")))
		theme.set_stylebox("pressed",key,skin("button_rectangle_border",9,Color("8d9b6a")))
		theme.set_stylebox("hover_pressed",key,skin("button_rectangle_border",9,Color("8d9b6a")))
		theme.set_stylebox("disabled",key,skin("button_rectangle_depth_line",9,Color("4f574c")))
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
	theme.set_stylebox("normal","LineEdit",skin("panel_brown_dark",8,Color("769078")))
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
		theme.set_stylebox("tab_selected",k,skin("button_rectangle_border",9,Color("8d9b6a")))
		theme.set_stylebox("tab_unselected",k,skin("button_rectangle_depth_line",9,Color("535e51")))
		theme.set_stylebox("tab_hovered",k,skin("button_rectangle_depth_border",9,Color("778b67")))
		theme.set_color("font_selected_color",k,Color("fff4cf"))
	theme.set_stylebox("hover","PopupMenu",skin("button_rectangle_border",8,Color("677e57")))
	theme.set_icon("checked","PopupMenu",tex("icon_checkmark"))
	theme.set_icon("unchecked","PopupMenu",tex("icon_cross"))
	for k in ["HBoxContainer","VBoxContainer","GridContainer"]:
		theme.set_constant("separation",k,5)
