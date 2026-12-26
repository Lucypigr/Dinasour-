extends "res://tests/marine_suite.gd"

func settle():
 for j in 5:await process_frame

func run():
 if OS.get_environment("XDG_DATA_HOME").is_empty():quit(2);return
 var id:=preload("res://ParkSaveSlots.gd").import_slot(FileAccess.get_file_as_string("res://docs/phase33/demo.pond"))
 await fresh(preload("res://ParkSaveSlots.gd").path(id),false)
 var m:Node=p.management
 m.open()
 for size in [Vector2i(320,568),Vector2i(390,844),Vector2i(844,390),Vector2i(568,320)]:
  root.size=size
  for level in [0,2]:
   p.ux.set_scale(level)
   m.filter=0
   var label:=str(size," scale ",level)
   for i in 9:
    m.choose_tab(i,false)
    await settle()
    var panel:Rect2=m.panel.get_global_rect()
    var bounded:bool=Rect2(Vector2.ZERO,size).encloses(panel) and panel.encloses(m.back_button.get_global_rect()) and m.scroll.size.y>=90
    for key in m.pages.get_children():
     bounded=bounded and panel.encloses(key.get_global_rect()) and key.size.y>=44
    for child in m.listing.find_children("*","Control",true,false):
     if child.is_visible_in_tree() and child is BaseButton:
      if child.get_global_rect().end.x>panel.end.x+1 or child.size.y<44:
       print("OVERFLOW ",child.name," ",child.text," ",child.get_global_rect())
       bounded=false
    if not bounded:print("LAYOUT ",i," ",panel," list ",m.listing.size," scroll ",m.scroll.size)
    check(bounded,label+" reachable management tab "+str(i))
   m.toggle_shortcuts()
   await settle()
   var fits:=true
   for key in m.shortcuts.get_children():fits=fits and m.panel.get_global_rect().encloses(key.get_global_rect())
   check(fits and m.shortcuts.get_child_count()==5,label+" shortcuts")
   m.toggle_shortcuts()
 m.close()
 p.queue_free()
 await process_frame
 quit(int(fails>0))
