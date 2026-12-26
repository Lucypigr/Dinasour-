extends "res://tests/marine_suite.gd"

func settle():
 for frame in 6:await process_frame

func run():
 if OS.get_environment("XDG_DATA_HOME").is_empty():quit(2);return
 var id:=preload("res://ParkSaveSlots.gd").import_slot(FileAccess.get_file_as_string("res://docs/phase33/demo.pond"))
 var path:=preload("res://ParkSaveSlots.gd").path(id)
 await fresh(path,false)
 var m:Node=p.management
 var r:Node=p.research
 var f:Node=p.finance
 for size in [Vector2i(390,844),Vector2i(844,390),Vector2i(320,568),Vector2i(568,320)]:
  root.size=size
  for level in [0,2]:
   p.ux.set_scale(level)
   m.open()
   m.choose_tab(0,false)
   p.guide.update_modal_course("")
   await settle()
   var start:Rect2=m.pages.get_global_rect()
   m.pages.get_child(4).pressed.emit()
   p.guide.update_modal_course("staff")
   await settle()
   check(start.is_equal_approx(m.pages.get_global_rect()) and m.tab==4,"stable hints "+str(size)+" level "+str(level))
   m.close()
   f.open()
   var fits:=true
   for n in 6:
    f.tabs.get_child(n).pressed.emit()
    await settle()
    var bounds:Rect2=f.panel.get_global_rect()
    fits=fits and f.tab==n and Rect2(Vector2.ZERO,size).encloses(bounds) and f.scroll.size.y>=44
    for b in f.tabs.get_children():fits=fits and bounds.encloses(b.get_global_rect()) and b.size.y>=44
   check(fits,"all finance tabs "+str(size)+" level "+str(level))
   f.close()
   r.open()
   await settle()
   r.search.text="jelly"
   r.filter_cards()
   await settle()
   var items:Array=r.cards.values().filter(func(b):return b.visible)
   check(items.size()==1 and r.cards.moon_jelly.visible,"English research filter "+str(size)+" level "+str(level))
   r.cards.moon_jelly.pressed.emit()
   await settle()
   var panel:Rect2=r.panel.get_global_rect()
   var visible:bool=panel.encloses(r.search.get_global_rect()) and panel.encloses(r.roster.get_global_rect()) and r.roster.size.y>=44 and r.detail_scroll.size.y>=24
   if not visible:print("LAB ",size," ",panel," ",r.roster.get_global_rect()," ",r.detail_scroll.size)
   check(visible and r.key=="moon_jelly" and r.title.text.contains("海月水母"),"selected research "+str(size)+" level "+str(level))
   r.category.select(1)
   r.filter_cards()
   check(r.empty.visible,"prehistoric mismatch "+str(size)+" level "+str(level))
   r.search.text="三角龍"
   r.filter_cards()
   r.cards.triceratops.pressed.emit()
   check(r.key=="triceratops" and r.cards.triceratops.visible and r.progress.visible,"Chinese and DNA "+str(size)+" level "+str(level))
   r.close()
 f.open()
 f.choose_tab(3)
 var cash:int=p.cash
 var plus:Button=f.listing.find_children("*","Button",true,false).filter(func(b):return b.text=="+20")[0]
 plus.pressed.emit()
 check(p.economy.budgets.get("care")==20 and p.cash==cash,"budget action does not spend")
 f.close()
 await fresh(path,false)
 check(p.economy.budgets.get("care")==20 and p.cash==cash,"budget persisted independently of cash")
 p.queue_free()
 await process_frame
 quit(int(fails>0))
