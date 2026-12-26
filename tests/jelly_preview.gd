extends "res://tests/marine_suite.gd"
## A visible fringe can mask the loss of the entire transparent bell.
func bell(view:SubViewport,where:String):
 for f in 6:await RenderingServer.frame_post_draw
 var img:=view.get_texture().get_image()
 var pixels:=0
 var bright:=0
 for y in range(roundi(img.get_height()*.20),roundi(img.get_height()*.33)):
  for x in range(roundi(img.get_width()*.41),roundi(img.get_width()*.59)):
   var c:=img.get_pixel(x,y)
   pixels+=1
   if c.g>.48 and c.r>.26:bright+=1
 print(where," bell coverage ",bright,"/",pixels)
 check(bright>pixels*.36,where+" translucent bell against blue water")

func run():
 if DisplayServer.get_name()=="headless" or OS.get_environment("XDG_DATA_HOME").is_empty():quit(2);return
 root.size=Vector2i(844,390)
 await fresh("user://bell.cfg")
 p.market.open()
 p.market.select_species("moon_jelly")
 await bell(p.market.preview_view,"market")
 p.market.close()
 p.guide.open_encyclopedia("moon_jelly")
 await bell(p.guide.gallery_view,"encyclopedia")
 p.queue_free()
 await process_frame
 quit(int(fails>0))
