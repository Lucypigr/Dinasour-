extends "res://tools/finance_phase273.gd"
## Isolated, paid fixture. Render timings and simulation steps are separate measures.
func run():
 if OS.get_environment("XDG_DATA_HOME").is_empty():quit(2);return
 var args:=OS.get_cmdline_user_args()
 root.size=Vector2i(844,390)
 for mode in (["large"] if args.has("render") else ["manual","small","large"]):
  if mode=="large":
   managed=true;balanced=true;healthy=true;stations=true;staged=true
   if not setup(2):quit(3);return
   if args.has("park"):p.exit_construction()
   p.camera_control.center=Vector3(20,0,12)
   p.camera_control.overview_size=36.
   p.set_view(false)
  else:
   seed(2710)
   p=load("res://Park.tscn").instantiate()
   p.save_path="user://"+mode+".cfg";root.add_child(p);p.set_process(false);p.performance_mode.set_process(false)
   p.guide.tutorial.start(true);p.guide.dismiss()
   p.choose(0);p.build();p.feed()
   if mode=="small":
    for room in ["prep","rest"]:p.staff.build(room)
    p.crisis.build_clinic()
    for role in ["keeper","cleaner","vet","mechanic"]:p.staff.hire(role)
   p.economy.start()
  p.set_speed(1)
  print("START ",mode," ",p.cash," ",p.animals.size()," ",p.staff.workers.size())
  if args.has("render"):
   for j in 150:p.simulate(.1)
   p.refresh()
   for j in 15:await RenderingServer.frame_post_draw
   var frames:Array=[]
   var last:=Time.get_ticks_usec()
   for j in 60:
    p.simulate(1./30.)
    if j%5==0:p.refresh()
    await RenderingServer.frame_post_draw
    var now:=Time.get_ticks_usec();frames.append((now-last)/1000.);last=now
   frames.sort()
   print("RENDER ",p.animals.size()," ",p.visitors.size()," FPS ",60000./frames.reduce(func(a,b):return a+b)," p95 ",frames[56])
   root.get_texture().get_image().save_png(args[-1]+".png")
   quit();return
  var cash:int=p.cash
  var first_sick:=-1
  var empty:=0
  var low:=0
  var crowded:=0
  var view_pairs:=0
  var max_sick:=0
  var total_net:=0
  var samples:Array=[]
  for n in (4800 if mode=="large" else 2400):
   var start:=Time.get_ticks_usec()
   p.simulate(.1)
   samples.append(Time.get_ticks_usec()-start)
   if n%10!=9:continue
   var sec:int=(n+1)/10
   if p.stock==0:empty+=1
   if not p.crisis.sick.is_empty() and first_sick<0:first_sick=sec
   max_sick=maxi(max_sick,p.crisis.sick.size())
   for h in p.hunger:
    if h<20:low+=1
   var viewers:Array=p.visitors.filter(func(g):return g.state=="view" and g.path.is_empty())
   for i in viewers.size():
    for j in i:
     if viewers[i].destination==viewers[j].destination:
      view_pairs+=1
      if viewers[i].node.position.distance_to(viewers[j].node.position)<.30:crowded+=1
   if sec%120==0:
    var row:Dictionary=p.economy.history[0]
    total_net+=row.net
    var welfare:=0.
    for i in p.animals.size():welfare+=p.welfare.overall(p.welfare_scores(i))
    print("DAY ",mode," ",sec," cash ",p.cash," op ",row.operating_profit," welfare ",snappedf(welfare/p.animals.size(),.1)," sick ",p.crisis.sick.size()," clean ",p.staff.cleanliness(0)," jobs ",p.staff.completed_jobs)
    await process_frame
  samples.sort()
  print("RESULT ",mode," net ",p.cash-cash," ledger ",total_net," first_sick ",first_sick," max ",max_sick," starter_empty_s ",empty," hunger_low_s ",low," view_overlap ",crowded,"/",view_pairs," served ",p.guests.service_visits," departed ",p.guests.departed," deaths ",p.population.deaths," p95_us ",samples[ceili(samples.size()*.95)-1])
  if p.cash-cash!=total_net:quit(4);return
  p.queue_free();await process_frame
 quit()
