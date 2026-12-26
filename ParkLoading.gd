extends CanvasLayer
## Milestones reflect completed work, not a timer. Independent of the park clock.
var status:=Label.new()
var meter:=ProgressBar.new()

func _ready():
	layer=110
	process_mode=Node.PROCESS_MODE_ALWAYS
	var backdrop:=ColorRect.new()
	backdrop.color=Color("102e2a")
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center:=CenterContainer.new()
	backdrop.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var stack:=VBoxContainer.new()
	center.add_child(stack)
	stack.theme=preload("res://ParkTheme.gd").create_theme()
	stack.add_theme_constant_override("separation",14)
	var heading:=Label.new()
	heading.text="池畔手記"
	heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size",28)
	heading.modulate=Color("ffdd96")
	stack.add_child(heading)
	meter.custom_minimum_size=Vector2(228,8)
	meter.show_percentage=false
	stack.add_child(meter)
	status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(status)

func stage(text:String,value:int):
	status.text=text
	meter.value=value
	await RenderingServer.frame_post_draw
	await get_tree().process_frame
