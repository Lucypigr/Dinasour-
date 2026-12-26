extends "res://tools/check_journeys.gd"
## Create two real parks whose 32-character names differ only in the last character.
const PARK=preload("res://Park.gd")
const SLOTS=preload("res://ParkSaveSlots.gd")

func run():
 if OS.get_environment("XDG_DATA_HOME").is_empty() or not SLOTS.list_slots().is_empty():quit(2);return
 if not out.is_empty():DirAccess.make_dir_recursive_absolute(out)
 var ids:Array[String]=[]
 for suffix in ["甲","乙"]:
  var id:=SLOTS.fresh_id()
  ids.append(id)
  var title:String="溪畔森林".repeat(8).left(31)+suffix
  PARK.session_slot={"mode":"story_founder","name":title,"path":SLOTS.path(id)}
  var park:Node=load("res://Park.tscn").instantiate()
  root.add_child(park)
  park.set_process(false)
  await frames()
  var row:=SLOTS.metadata(id)
  check(row.valid and row.name==title,"32 character park "+suffix)
  park.queue_free()
  await frames()
 for extent in [Vector2i(390,844),Vector2i(844,390)]:
  root.size=extent
  for id in ids:
   t=TITLE.instantiate()
   root.add_child(t)
   await frames()
   await hit(find_button(t,"園長生涯"))
   var row:=SLOTS.metadata(id)
   var b:=find_button(t.content,"繼續 "+row.name+"｜第 %d 日"%row.day)
   if b==null:quit(1);return
   t.scroll.ensure_control_visible(b)
   await frames()
   check(b.get_global_rect().end.x<=extent.x and b.get_global_rect().position.x>=0,"visible slot "+id)
   check(b.size.y>45 and b.text_overrun_behavior==TextServer.OVERRUN_NO_TRIMMING,"long title wraps "+id)
   await shot("slots"+row.name.right(1))
   await hit(b)
   check(t.page=="detail" and t.selected==id and find_button(t,"進入園區")!=null,"matching park "+id)
   await shot("detail"+row.name.right(1))
   t.queue_free()
   await frames()
  t=TITLE.instantiate()
  root.add_child(t)
  await frames()
  await hit(find_button(t,"繼續經營  ›"))
  var chosen:Button=null
  for child in t.content.get_children():
   if child is Button and child.text.begins_with(SLOTS.metadata(ids[1]).name):
    chosen=child
  if chosen==null:quit(1);return
  t.scroll.ensure_control_visible(chosen)
  await frames()
  await shot("normal-slots")
  check(chosen.size.y>60 and chosen.get_global_rect().end.x<=extent.x,"save browser wraps")
  await hit(chosen)
  check(t.page=="detail" and t.selected==ids[1],"save browser correct park")
  t.queue_free()
  await frames()
 quit(1 if failed else 0)
