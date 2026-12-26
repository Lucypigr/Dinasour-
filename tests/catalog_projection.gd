extends SceneTree
const C=preload("res://ParkCatalogCamera.gd")
const S=preload("res://ParkSpecies.gd")

func _initialize():call_deferred("run")

func run():
 if DisplayServer.get_name()=="headless":quit(2);return
 var view:=SubViewport.new()
 root.add_child(view)
 var camera:=Camera3D.new()
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 view.add_child(camera)
 camera.current=true
 var failures:=0
 for name in S.DATA:
  var fits:bool=C.BOX.has(name)
  if fits:
   for suffix in ["","/air","/court"]:
    if not C.BOX.has(name+suffix):continue
    var box:AABB=C.BOX[name+suffix]
    var clip:String={"":"idle","/air":"flap","/court":"court"}[suffix]
    for size in [Vector2i(356,324),Vector2i(540,231),Vector2i(282,204),Vector2i(300,108)]:
     view.size=size
     for angle in [.0,.85,PI*.5,PI]:
      C.frame(camera,name,clip,Vector3(cos(angle),.37,sin(angle)))
      for i in 8:
       var point:=box.get_endpoint(i)
       if camera.is_position_behind(point) or not Rect2(Vector2.ZERO,Vector2(size)).has_point(camera.unproject_position(point)):
        fits=false
  if not fits:failures+=1
  print("PASS " if fits else "FAIL ",name," catalog framing")
 quit(int(failures>0))
