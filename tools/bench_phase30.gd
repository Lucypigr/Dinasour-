extends "res://tools/finance_phase273.gd"
func run():
 managed=true;balanced=true;healthy=true;staged=true;stations=true
 for enabled in [false,true]:
  if not setup(2):quit(1);return
  p.climate.set_enabled(enabled)
  for i in 120:p.simulate(.1)
  var samples:Array=[]
  for i in 500:
   var t:=Time.get_ticks_usec()
   p.simulate(.1)
   samples.append((Time.get_ticks_usec()-t)/1000.0)
  samples.sort()
  print("BENCH30 ",JSON.stringify({"active":enabled,"animals":p.animals.size(),"guests":p.visitors.size(),"p50":samples[250],"p95":samples[474]}))
  # Next fixture must open a fresh independent save and repeat the same seed.
  var file:String=p.save_path;p.queue_free();await process_frame;await process_frame
  DirAccess.remove_absolute(file)
 quit()
