extends Node
## Visual quality never changes the simulation clock, rules or capacities.
const MODES := ["自動畫質","效能優先","平衡畫質","高畫質"]
var park:Node
var mode:=0
var level:=2
var elapsed:=0.0
var cooldown:=0.0
var frames:Array[float]=[]
var quality_button:Button
var benchmark:Node
var panel:=PanelContainer.new()
var body:=VBoxContainer.new()
var output:Label
var original_speed:=1
var started:=0
var warmup:=0.0
var simulation_started:=0.0
var sample:Array[float]=[]
var sim_sample:Array[float]=[]
var last_frame:=0
var report:=""
var load_ms:=0.0
var stop_button:Button
var launching:=false
func _init(p:Node):park=p
func _ready():
 var cfg:=ConfigFile.new()
 if cfg.load("user://pond-quality.cfg")==OK:mode=clampi(int(cfg.get_value("visual","quality",0)),0,3)
 apply_level(mode if mode>0 else 2)
func build_ui():
 quality_button=Button.new();quality_button.text=MODES[mode];quality_button.custom_minimum_size.y=44
 park.ux.settings_row.add_child(quality_button);quality_button.pressed.connect(cycle)
 var b:=Button.new();b.text="效能測試";b.custom_minimum_size.y=44;park.ux.settings_row.add_child(b);b.pressed.connect(open)
 park.ui.add_child(panel);panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 panel.offset_left=10;panel.offset_right=-10;panel.offset_top=10;panel.offset_bottom=-10
 var scroll:=ScrollContainer.new();panel.add_child(scroll);scroll.add_child(body);body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 output=Label.new();output.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;body.add_child(output)
 for tier in 3:
  var x:=Button.new();x.text="開始 %d／%d／%d"%park.capacity.TIERS[tier];x.custom_minimum_size.y=48;body.add_child(x);x.pressed.connect(begin.bind(tier))
 var copy:=Button.new();copy.text="複製報告";copy.custom_minimum_size.y=44;body.add_child(copy);copy.pressed.connect(func():DisplayServer.clipboard_set(report);output.text=report+"\n已送出複製要求")
 var back:=Button.new();back.text="終止測試／返回";back.custom_minimum_size.y=48;body.add_child(back);back.pressed.connect(close)
 panel.hide()
 stop_button=Button.new();stop_button.text="停止效能測試";stop_button.position=Vector2(8,8);stop_button.custom_minimum_size=Vector2(160,48)
 park.ui.get_parent().add_child(stop_button);stop_button.hide();stop_button.pressed.connect(func():report="測試已中止。";finish())
func cycle():
 mode=(mode+1)%4
 apply_level(2 if mode==0 else mode)
 quality_button.text=MODES[mode]
 cooldown=10;frames.clear()
 var cfg:=ConfigFile.new();cfg.set_value("visual","quality",mode);cfg.save("user://pond-quality.cfg")
func apply_level(value:int):
 level=value
 park.sun.directional_shadow_max_distance=[40.0,18.0,40.0,75.0][value]
 park.sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL if value==1 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if value==2 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
 # Preserve the player's separate shadow toggle. Adjust only shadow range.
func _process(delta:float):
 if is_instance_valid(benchmark):
  benchmark_step(delta)
  return
 if mode!=0 or DisplayServer.get_name()=="headless":return
 if delta>0.5:frames.clear();elapsed=0;return
 elapsed+=delta;cooldown=maxf(0,cooldown-delta);frames.append(delta*1000.0)
 if elapsed<4:return
 var p95:=percentile(frames,.95);elapsed=0;frames.clear()
 if cooldown>0:return
 if p95>46 and level>1:apply_level(level-1);cooldown=12
 elif p95<24 and level<3:apply_level(level+1);cooldown=18
func percentile(list:Array,f:float)->float:
 if list.is_empty():return 0.0
 var a:=list.duplicate();a.sort()
 return a[clampi(ceili(a.size()*f)-1,0,a.size()-1)]
func open():
 if not park.guide.modal.is_empty():return
 original_speed=park.clock.speed;park.guide.pause_for_modal();park.guide.modal="performance";park.set_speed(0)
 output.text="獨立測試園區，原存檔暫停。選擇規模後載入並測量至少 15 秒；手機請保持畫面開啟。\n"+report
 panel.show()
func begin(tier:int):
 if is_instance_valid(benchmark) or launching:return
 launching=true
 output.text="正在建立獨立測試園區…"
 await get_tree().process_frame
 if not panel.visible:launching=false;return
 var t:=Time.get_ticks_usec()
 benchmark=load("res://Park.tscn").instantiate()
 benchmark.save_path="user://phase26-benchmark-temporary.cfg"
 DirAccess.remove_absolute(benchmark.save_path)
 benchmark.sandbox=true
 get_tree().root.add_child(benchmark)
 benchmark.set_process(false);benchmark.set_process_input(false);benchmark.set_process_unhandled_input(false);benchmark.guide.dismiss();benchmark.set_speed(1)
 benchmark.performance_mode.set_process(false)
 benchmark.ui.hide()
 park.hide();park.ui.hide();stop_button.show();launching=false
 benchmark.camera.make_current()
 if not preload("res://ParkStressScenario.gd").build(benchmark,tier):
  report="測試園區建立失敗，未取得效能結果。";finish();return
 benchmark.sun.directional_shadow_max_distance=park.sun.directional_shadow_max_distance
 benchmark.sun.shadow_enabled=park.sun.shadow_enabled
 benchmark.sun.directional_shadow_mode=park.sun.directional_shadow_mode
 load_ms=(Time.get_ticks_usec()-t)/1000.0
 sample.clear();sim_sample.clear();last_frame=0;started=Time.get_ticks_usec();warmup=3.0
 # Keep the live scene visible and avoid the opaque options panel.
 panel.hide()
func benchmark_step(delta:float):
 if not is_instance_valid(benchmark):return
 var now:=Time.get_ticks_usec()
 if benchmark.clock.suspended or (delta>1.5 and OS.has_feature("web")):
  report="測試中斷（背景切換或單幀逾 1.5 秒），請重新測試。";finish();return
 var t:=Time.get_ticks_usec()
 benchmark.clock.advance(minf(delta,.25),benchmark.simulate)
 var cpu:float=(Time.get_ticks_usec()-t)/1000.0
 if warmup>0:
  stop_button.text="暖機中｜停止";warmup-=delta;started=now;last_frame=now;simulation_started=benchmark.elapsed;return
 if last_frame>0:sample.append((now-last_frame)/1000.0);sim_sample.append(cpu)
 last_frame=now
 if now-started<15000000:
  stop_button.text="測試 %.0f／15秒｜停止"%((now-started)/1000000.0);return
 var duration:float=(now-started)/1000000.0
 var slow:=sample.duplicate();slow.sort();slow.reverse()
 var worst:=slow.slice(0,maxi(1,ceili(slow.size()*.01)))
 var worst_avg:float=worst.reduce(func(a,b):return a+b,0.0)/maxi(1,worst.size())
 report="池畔手記 %s｜效能測試\n規模 %d 格｜%d 動物／%d 員工／%d 遊客\n平均 FPS %.2f｜1%% low %.2f\n幀時間 P50 %.2f ms／P95 %.2f ms\n測試 %.2f 秒｜模擬 %.2f 秒｜%d 幀｜畫質 %s (%d)\nDraw calls %d｜Primitives %d\n渲染記憶體 %d bytes｜靜態記憶體 %d bytes\n載入及建置 %.1f ms｜模擬 P95 %.2f ms\n裝置 %s｜%s"%[park.GAME_VERSION,benchmark.construction.SIZES[benchmark.construction.size_index],benchmark.animals.size(),benchmark.staff.workers.size(),benchmark.visitors.size(),sample.size()/duration,1000.0/maxf(worst_avg,.001),percentile(sample,.5),percentile(sample,.95),duration,benchmark.elapsed-simulation_started,sample.size(),MODES[mode],level,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED),OS.get_static_memory_usage(),load_ms,percentile(sim_sample,.95),OS.get_name(),RenderingServer.get_video_adapter_name()]
 finish()
func finish():
 if is_instance_valid(benchmark):
  benchmark.queue_free();benchmark=null
 DirAccess.remove_absolute("user://phase26-benchmark-temporary.cfg")
 park.show();park.ui.show();stop_button.hide();park.camera.make_current();panel.show();output.text=report
func close():
 if is_instance_valid(benchmark):finish()
 launching=false;panel.hide();park.guide.modal="";park.guide.resume_from_modal()
