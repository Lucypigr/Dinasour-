extends RefCounted
## Shared forest-themed presentation, applied to all inherited panels.
static func style(bg:String,edge:String,radius:int=8)->StyleBoxFlat:
	var s:=StyleBoxFlat.new()
	s.bg_color=Color(bg)
	s.border_color=Color(edge)
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	s.content_margin_left=9
	s.content_margin_right=9
	s.content_margin_top=5
	s.content_margin_bottom=5
	return s

static func apply(theme:Theme):
	var panel:=style("233d32ee","b3ab7c",10)
	panel.shadow_color=Color(0.04,.10,.06,.38)
	panel.shadow_size=5
	panel.shadow_offset=Vector2(0,2)
	theme.set_stylebox("panel","PanelContainer",panel)
	theme.set_stylebox("panel","Panel",panel)
	for key in ["Button","OptionButton","CheckButton"]:
		theme.set_stylebox("normal",key,style("3b5742","849675",8))
		theme.set_stylebox("hover",key,style("557253","d8c584",8))
		theme.set_stylebox("pressed",key,style("6f8054","edcf82",8))
		theme.set_stylebox("disabled",key,style("344637","5b6b54",8))
		var focus:=style("ffffff00","f2d38e",8)
		focus.set_border_width_all(2)
		theme.set_stylebox("focus",key,focus)
		theme.set_color("font_color",key,Color("f8edd7"))
		theme.set_color("font_hover_color",key,Color("fff4d3"))
		theme.set_color("font_pressed_color",key,Color("fff5d6"))
		theme.set_color("font_disabled_color",key,Color("a8b09a"))
	theme.set_color("font_color","Label",Color("f5ecd7"))
	theme.set_color("font_color","RichTextLabel",Color("f5ecd7"))
	theme.set_stylebox("normal","LineEdit",style("1c3129","839478",6))
	theme.set_stylebox("focus","LineEdit",style("284236","dfc482",6))
	theme.set_color("font_color","LineEdit",Color("f6eedb"))
	theme.set_stylebox("background","ProgressBar",style("23372d","697d59",5))
	var fill:=StyleBoxTexture.new()
	fill.texture=preload("res://art/ui/progress_green.png")
	fill.set_texture_margin_all(4)
	fill.modulate_color=Color("d1e1a1")
	theme.set_stylebox("fill","ProgressBar",fill)
	theme.set_color("font_color","ProgressBar",Color("fff4d8"))
	theme.set_stylebox("scroll","VScrollBar",style("233c30","536b50",5))
	theme.set_stylebox("grabber","VScrollBar",style("799266","b9c98d",5))
	theme.set_stylebox("scroll","HScrollBar",style("233c30","536b50",5))
	theme.set_stylebox("grabber","HScrollBar",style("799266","b9c98d",5))
	for k in ["HBoxContainer","VBoxContainer","GridContainer"]:
		theme.set_constant("separation",k,5)
