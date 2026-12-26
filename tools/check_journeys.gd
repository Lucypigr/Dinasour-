extends "res://tools/check_career_touch.gd"
## Drive all nine choices through real touch events without starting or overwriting a save.
var failed:=0
var out:=OS.get_environment("P29_VISUAL")

func check(ok:bool,what:String):
 print("PASS " if ok else "FAIL ",what)
 if not ok:failed+=1

func hit(b:Button):
 if b==null:
  check(false,"missing action")
  return
 if t.scroll.is_ancestor_of(b):
  t.scroll.ensure_control_visible(b)
  await frames()
 await tap(b)

func shot(key:String):
 if not out.is_empty() and DisplayServer.get_name()!="headless":
  await RenderingServer.frame_post_draw
  var file:=out.path_join("%d-%s.jpg"%[root.size.x,key])
  if root.get_texture().get_image().save_jpg(file,.95)!=OK:failed+=1

func run():
 if OS.get_environment("XDG_DATA_HOME").is_empty():quit(2);return
 if not out.is_empty():DirAccess.make_dir_recursive_absolute(out)
 for extent in [Vector2i(390,844),Vector2i(844,390)]:
  root.size=extent
  t=TITLE.instantiate()
  root.add_child(t)
  await frames()
  await hit(find_button(t,"園長生涯"))
  check(t.page=="stories","career entry "+str(extent))
  if t.page!="stories":quit(1);return
  for key in t.CAREER.STORIES:
   var tile:Button=null
   for b in t.journey_grid.get_children():
    if b.get_meta("story")==key:tile=b
   await hit(tile)
   check(t.selected_story==key and t.panel.get_global_rect().end.x<=extent.x+1,key+" selection")
   await shot(key)
   await hit(find_button(t,"建立新劇情園區"))
   check(t.mode==key and t.page=="create",key+" new slot")
   if t.page!="create":quit(1);return
   await hit(find_button(t.content,"返回"))
   check(t.page=="stories" and t.selected_story==key,key+" retained on return")
  await hit(t.back)
  check(t.page=="home","career exit")
  await hit(find_button(t,"挑戰模式"))
  check(t.page=="challenge","challenges entry")
  await shot("challenges")
  for key in preload("res://ParkChallenge.gd").SCENARIOS:
   var spec:Dictionary=preload("res://ParkChallenge.gd").SCENARIOS[key]
   await hit(find_button(t.content,"新建 "+spec.name))
   check(t.mode==key and t.page=="create",key+" new challenge")
   if t.page!="create":quit(1);return
   await hit(find_button(t.content,"返回"))
   check(t.page=="challenge",key+" return")
  await hit(t.back)
  check(t.page=="home","challenges exit")
  t.queue_free()
  await frames()
 quit(int(failed>0))
