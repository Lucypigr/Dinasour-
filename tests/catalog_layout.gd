extends "res://tests/aviary_suite.gd"

func _initialize():call_deferred("verify")

func settle():
 for frame in 6:await process_frame

func verify():
 if OS.get_environment("XDG_DATA_HOME").is_empty():quit(2);return
 await fresh("user://field-book.cfg")
 var g:Node=p.guide
 g.open_encyclopedia("indian_peafowl")
 for size in [Vector2i(390,844),Vector2i(844,390),Vector2i(320,568),Vector2i(568,320)]:
  root.size=size
  for scale in [0,2]:
   p.ux.set_scale(scale)
   await settle()
   var desc:=str(size)+" "+str(scale)
   var bounds:=Rect2(Vector2.ZERO,Vector2(size))
   for item in [g.gallery,g.catalog_search,g.encyclopedia_selector,g.catalog_filter,g.motion_menu,g.gallery_holder,g.encyclopedia_scroll]:
    var rect:Rect2=item.get_global_rect()
    check(bounds.encloses(rect) and rect.size.y>=44,desc+" "+str(item.get_class())+" "+str(rect))
   var popup:PopupMenu=g.motion_menu.get_popup()
   var pick:=-1
   for j in popup.item_count:
    if popup.get_item_metadata(j)=="court":pick=j
   if pick>=0:popup.index_pressed.emit(pick)
   check(pick>=0 and g.gallery_model.get_meta("animation_player").current_animation=="court",desc+" court")
   g.play_clip("idle")
 g.catalog_search.text="Barn Owl"
 g.refresh_catalog_filter()
 check(g.encyclopedia_selector.item_count==1 and g.encyclopedia_selector.selected==-1,"search avoids wrong selected species")
 g.encyclopedia_selector.item_selected.emit(0)
 check(g.species=="barn_owl","English result selected")
 g.catalog_search.text="雪鴞"
 g.refresh_catalog_filter()
 g.encyclopedia_selector.item_selected.emit(0)
 check(g.species=="snowy_owl","Chinese result selected")
 g.catalog_search.text="absent species"
 g.refresh_catalog_filter()
 check(g.encyclopedia_selector.item_count==0 and g.encyclopedia_selector.text=="無結果","empty results")
 g.close_gallery()
 p.queue_free()
 await process_frame
 quit(int(failures>0))
