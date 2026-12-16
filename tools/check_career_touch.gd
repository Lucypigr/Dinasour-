extends SceneTree
const TITLE=preload("res://ParkTitle.tscn")
var t:Node
func _initialize():call_deferred("run")
func frames():
 await process_frame;await process_frame
func tap(b:Button):
 var pos:=b.get_global_rect().get_center()
 var down:=InputEventScreenTouch.new();down.index=0;down.position=pos;down.pressed=true
 Input.parse_input_event(down);await process_frame
 var up:=InputEventScreenTouch.new();up.index=0;up.position=pos;up.pressed=false
 Input.parse_input_event(up);await frames()
func find_button(n:Node,value:String)->Button:
 if n is Button and n.text==value:return n
 for c in n.get_children():
  var found:=find_button(c,value)
  if found!=null:return found
 return null
func run():
 var fails:=0
 for size in [Vector2i(390,844),Vector2i(932,430)]:
  root.size=size
  t=TITLE.instantiate();root.add_child(t);await frames()
  var b:=find_button(t,"園長生涯")
  if b==null:print("FAIL entry");fails+=1;continue
  t.scroll.ensure_control_visible(b);await frames()
  await tap(b)
  if t.page!="stories":print("FAIL touch entry ",size," ",t.page);fails+=1
  else:print("PASS touch career entry ",size)
  await RenderingServer.frame_post_draw
  var img:=root.get_texture().get_image()
  if not img.is_empty():img.save_jpg(OS.get_environment("P29_VISUAL").path_join("title-%dx%d.jpg"%[size.x,size.y]),.85)
  var create:=find_button(t,"建立新劇情園區")
  if create==null:print("FAIL create");fails+=1
  else:
   t.scroll.ensure_control_visible(create);await frames();await tap(create)
   if t.page!="create" or t.mode!="story_founder":print("FAIL touch create ",size);fails+=1
   else:print("PASS touch create ",size)
  t.queue_free();await frames()
 quit(1 if fails else 0)
