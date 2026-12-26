extends "res://tests/aviary_suite.gd"

func _initialize():
 call_deferred("verify")

func male(model:Node3D,expected:bool,label:String):
 var fan:=model.find_child("Train",true,false) as MeshInstance3D
 var meshes:=model.get_meta("motion_model").find_children("*","MeshInstance3D",true,false) as Array
 var ok:=meshes.size()==2 and fan!=null and fan.visible==expected
 for mesh in meshes:
  if mesh!=fan:ok=ok and (mesh.get_surface_override_material(0)==null)==expected
 check(ok,label)

func shot(label:String):
 if DisplayServer.get_name()=="headless":return
 var out:=OS.get_environment("POND_VISUAL_DIR")
 if out.is_empty():return
 DirAccess.make_dir_recursive_absolute(out)
 for n in 5:await RenderingServer.frame_post_draw
 check(root.get_texture().get_image().save_png(out.path_join(label+".png"))==OK,label)

func verify():
 if OS.get_environment("XDG_DATA_HOME").is_empty():quit(2);return
 var path:="user://peafowl.cfg"
 await fresh(path)
 root.size=Vector2i(390,844)
 p.sandbox=true
 build_enclosure()
 var target:=Vector2i(6,2)
 check(p.aviary.build_wall(target,"reinforced") and p.aviary.build_roof(target,"dome") and p.aviary.build_door(target,"double"),"enclose")
 var market:Node=p.market
 market.open()
 market.select_species("indian_peafowl")
 if market.sex!="F":market.switch_sex()
 male(market.preview_model,false,"peahen preview")
 await shot("female")
 market.switch_sex()
 male(market.preview_model,true,"peacock preview")
 await shot("male")
 market.target=target
 check(market.buy(),"buy adult male")
 market.close()
 var i:int=p.animals.size()-1
 var uid:int=p.population.records[i].id
 male(p.animals[i],true,"adult train")
 market.open()
 market.select_species("indian_peafowl")
 if market.sex!="F":market.switch_sex()
 male(market.preview_model,false,"second preview")
 male(p.animals[i],true,"independent materials")
 market.close()
 var age:float=p.population.records[i].age
 p.population.records[i].age=.25
 p.population.apply_traits(i)
 male(p.animals[i],false,"immature plumage")
 p.population.records[i].age=age
 p.population.apply_traits(i)
 male(p.animals[i],true,"mature plumage restored")
 p.persist()
 await fresh(path,false)
 i=p.population.index_of(uid)
 check(i>=0,"reload")
 if i>=0:male(p.animals[i],true,"adult plumage after reload")
 p.queue_free()
 await process_frame
 quit(int(failures>0))
