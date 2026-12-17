extends SceneTree
const SLOTS=preload("res://ParkSaveSlots.gd")
var errors:=0
func _initialize():call_deferred("run")
func verify(ok:bool,label:String):
 print("P32 ", "PASS " if ok else "FAIL ",label)
 if not ok:errors+=1
func road(b:Node,a:Vector2i,c:Vector2i,kind:="corner",material:="pavers")->bool:
 var plan:Dictionary=b.road_plan(a,c,kind,material,1.8)
 if not plan.valid:print("ROAD ",plan.message)
 return plan.valid and b.apply(plan)
func preset(b:Node,c:Vector2i,k:String,rot:=0)->bool:
 var plan:Dictionary=b.blueprint_plan(c,k,rot)
 if not plan.valid:print("PRESET ",k," ",plan.message)
 return plan.valid and b.apply(plan)
func run():
 var out:=OS.get_environment("P32_OUT");DirAccess.make_dir_recursive_absolute(out)
 for index in 3:
  seed(3200+index)
  var p:Node=load("res://Park.tscn").instantiate()
  var id:="p32_fixture_"+str(index)
  p.save_path=SLOTS.path(id);root.add_child(p);p.set_process(false);p.performance_mode.set_process(false);p.guide.dismiss()
  p.slot_mode="sandbox";p.slot_name=["Entrance and service avenue","Savanna wetland bridge","Forest and tropical house"][index];p.sandbox=true;p.cash=5000;p.set_speed(0)
  var b:Node=p.advanced_build
  if index==0:
   verify(road(b,Vector2i(-22,1),Vector2i(-22,2)),"entrance approach")
   verify(preset(b,Vector2i(-22,2),"entrance",1),"actual entrance")
   verify(preset(b,Vector2i(-18,1),"service",1),"actual service street")
   verify(road(b,Vector2i(-18,4),Vector2i(-12,8),"curve"),"curved road")
   verify(b.apply(b.part_plan(Vector2i(-14,4),[[Vector2i.ZERO,b.row("window")],[Vector2i.ZERO,b.row("gable")],[Vector2i(1,0),b.row("planter")]])),"custom modular kiosk facade")
  elif index==1:
   verify(road(b,Vector2i(-21,1),Vector2i(-21,3)),"savanna approach")
   verify(preset(b,Vector2i(-21,3),"savanna"),"savanna actual enclosure")
   verify(preset(b,Vector2i(-21,3),"platform"),"actual observation platform")
   verify(p.wetland.edit(Vector2i(-18,6),"shallow") and p.construction.wet_cells.has(Vector2i(-18,6)),"real water")
   verify(road(b,Vector2i(-24,1),Vector2i(-24,6)),"bridge approach")
   verify(road(b,Vector2i(-24,6),Vector2i(-5,6),"bridge","boardwalk"),"actual bridge over wetland")
   p.habitat_target=Vector2i(-18,5);p.habitat_animal=0;p.habitat_starter=false;p.transfer_animal()
   verify(p.relocated[0],"actual animal transfer")
   if p.relocated[0]:
    p.feed_habitat("plant")
    p.habitat_target=Vector2i(-17,5);p.place_facility("water")
  else:
   verify(road(b,Vector2i(-24,1),Vector2i(-24,3)),"tropical approach")
   verify(preset(b,Vector2i(-24,3),"tropical"),"actual tropical hall")
   verify(road(b,Vector2i(-12,1),Vector2i(-12,3)),"forest approach")
   verify(preset(b,Vector2i(-12,3),"forest"),"actual forest habitat")
   verify(p.terrain_editor.sculpt(Vector2i(-4,10),"raise",2),"landscape 5×5 sculpt")
   verify(b.apply(b.part_plan(Vector2i(-18,13),[[Vector2i.ZERO,b.row("waterfall")],[Vector2i(1,0),b.row("stream")],[Vector2i(2,0),b.row("pond")],[Vector2i(0,1),b.row("boulder")],[Vector2i(1,1),b.row("fern")]])),"decorative water distinct")
  p.choose(0);p.build();p.feed();p.feed();p.staff.build("prep");p.staff.hire("keeper");p.staff.hire("cleaner")
  p.set_speed(1)
  for i in 1800:p.simulate(1.0/30)
  p.set_speed(0);p.persist()
  var state:Dictionary={"park":index,"cash":p.cash,"admission":p.ledger[0],"donations_sales":p.ledger[1],"guests":p.visitors.size(),"staff":p.staff.workers.size(),"jobs":p.staff.completed_jobs,"regions":p.habitats.regions.size(),"decks":p.construction.decks.size(),"parts":p.construction.modules.size(),"elapsed":p.elapsed,"sick":p.crisis.sick.size(),"escaped":p.crisis.closed()}
  print("P32 PARK ",JSON.stringify(state))
  verify(p.ledger[0]>0 and p.cash>0 and p.staff.workers.size()>=2 and p.staff.can_rebuild() and p.guests.can_rebuild() and p.crisis.sick.is_empty() and not p.crisis.closed(),"operating and network stable")
  var payload:String=SLOTS.export_slot(id)
  verify(not payload.is_empty(),"saved fixture export")
  if not payload.is_empty():
   var f:=FileAccess.open(out.path_join(id+".pond"),FileAccess.WRITE);f.store_string(payload)
  p.queue_free();await process_frame;await process_frame
 print("P32 RESULT failures=",errors);quit(1 if errors else 0)
