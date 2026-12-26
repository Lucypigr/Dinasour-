extends RefCounted
## Only new career slots opt into this sequence. Reuse the original tools and evidence IDs.
const TITLES=["水豚的早餐","一起救援","安全的新家","開門做生意","迎接赤狐"]
const ORDER=[0,1,2,3,5,6,7,12,16,8,9,11]
var g:Node
var p:Node
var t:RefCounted
var d:Dictionary
var funds_until:=0.
var breath:=0.
var praise:=""
var until:=0
var reviewing:=false
func _init(guide:Node):
	g=guide
	p=g.park
	t=g.tutorial
	d=t.opening

func protected()->bool:
	return not d.is_empty() and t.status=="active" and t.step in [0,1,2,3]

func active()->bool:
	return not d.is_empty() and t.status=="active" and not t.course_manual

func chapter(s:int)->int:
	if s in [0,1,2]:return 0
	if s==3:return 1
	if s in [5,6,7]:return 2
	if s in [12,16]:return 3
	return 4

func patient()->int:
	return p.population.index_of(int(d.get("patient",-1)))

func fed()->bool:
	return t.starter_ate and d.get("water",false) and d.get("rest",false)

func recovered()->bool:
	return patient()>=0 and not p.crisis.ill(patient()) and p.crisis.treatments>int(d.get("before",p.crisis.treatments))

func clean()->bool:
	return patient()>=0 and p.staff.cleanliness(patient())>=76 and d.get("cleaned",false)

func worker(role:String)->int:
	for i in p.staff.workers.size():
		if p.staff.workers[i].role==role:return i
	return -1

func running()->bool:
	if not active():return not protected()
	if not g.modal.is_empty():return false
	if funds_until>p.elapsed:return true
	if t.step==2:return (p.stock>0 or t.starter_ate) and not fed()
	if t.step==3:
		var i:=patient()
		if i<0:return false
		if p.crisis.ill(i):return p.crisis.sick[p.crisis.id_at(i)].treatment>0
		return not clean() and worker("cleaner")>=0 and p.elapsed<breath
	if t.step==12 and p.ledger[0]==0:return true
	return p.elapsed<breath

func ready(s:int)->bool:
	match s:
		0:return (t.camera_bits&1)!=0
		2:return fed() and d.get("bed",false)
		3:return d.get("confirmed",false)
		12:return d.get("visitors",false) and worker("keeper")>=0 and p.staff.prep_built
		16:return d.get("read",false)
		_:return t.ready(s)

func advance():
	if not active() or g.modal!="":return
	var old:int=t.step
	var pos:=ORDER.find(old)
	if pos<0:return
	for s in [5,6,7,12,8,9]:
		if ORDER.find(s)>=pos:break
		if not ready(s):
			pos=ORDER.find(s)
			break
	while pos<ORDER.size() and ready(ORDER[pos]):pos+=1
	t.step=ORDER[pos] if pos<ORDER.size() else -1
	if old==t.step:return
	funds_until=0.
	breath=p.elapsed+6. if chapter(t.step)>=2 else 0.
	praise={0:"視野移動了",1:"食槽就位",2:"吃喝休息都看到了",3:"康復了，環境也乾淨了",5:"路通了",6:"圍欄合起來了",7:"員工可以進門了",12:"有人照顧動物了",16:"留好薪水和餐費",8:"新家備齊了",9:"肉和水都備好了"}.get(old,"")
	until=Time.get_ticks_msec()+2300
	if t.step<0:
		t.status="completed"
		g.success_pending=true
		g.call_deferred("show_success")
	g.refresh_button()
	p.persist()

func center(i:int):
	if i<0 or i>=p.animals.size():return
	p.set_view(false)
	p.camera_control.center=p.animals[i].position
	p.camera_control.overview_size=10.
	p.camera_control.apply_overview()

func visit(kind:String):
	p.set_view(false)
	p.camera_control.center=p.find_facility(0,kind)
	p.camera_control.overview_size=8.
	p.camera_control.apply_overview()
	if kind=="water":d.pond=true
	else:d.bed=true
	p.persist()

func drill():
	# Staged infection and real waste. The ordinary vet timer and worker jobs resolve them.
	if patient()>=0 or p.animals.is_empty():return
	d.checked=false
	d.cleaned=false
	var i:=0
	if not p.crisis.sick.is_empty():i=p.population.index_of(p.crisis.sick.keys()[0])
	if i<0:return
	if not p.crisis.ill(i) and not p.crisis.infect(i):return
	d.patient=p.crisis.id_at(i)
	d.before=p.crisis.treatments
	for c in [Vector2i(-2,0),Vector2i(1,0)]:
		p.staff.waste[c]=maxi(4,p.staff.waste.get(c,0))
	p.staff.draw_waste()
	p.staff.invalidate_board()
	center(i)
	p.persist()

func inspect():
	var i:=patient()
	if i<0:return
	d.checked=true
	g.care.focus_crisis(i)
	p.persist()

func resume():
	breath=p.elapsed+45.
	p.set_speed(1)

func hire(role:String):
	if not p.staff.hire(role):
		g.care.tool("staff")
		return
	p.staff_selected=p.staff.workers.size()-1
	p.draw_buttons()
	p.persist()

func sanitation():
	if p.crisis.active:p.crisis.close()
	if worker("cleaner")<0:hire("cleaner")
	var n:=worker("cleaner")
	if n<0:return
	p.staff_selected=n
	p.assign_staff("starter")
	center(patient())
	resume()

func visitors():
	d.visitors=true
	g.mentor.open_tool("")
	if not p.visitors.is_empty():
		p.camera_control.center=p.visitors[0].node.position
		p.camera_control.overview_size=14.
		p.camera_control.apply_overview()
	p.persist()

func confirm():
	if recovered() and clean():
		d.confirmed=true
		if p.crisis.active:p.crisis.close()
		p.set_speed(1)

func finish_book():
	if not t.ledger_viewed:return
	d.read=true
	if p.account:p.show_book()

func earn():
	funds_until=p.elapsed+15.
	p.set_speed(1)

func prompt()->Array:
	var s:int=t.step
	var m:RefCounted=g.mentor
	if not t.planned and chapter(s)>=2:return ["這片地不適合施工。","詳情 → 換建地，重新找空地。","詳情",g.open_help]
	if s==0:return ["我是林伯。水豚餓了，先看看牠在哪。","在草地上拖一下。雙指可縮放、旋轉。"]
	if s==2 and fed():
		if not d.get("pond",false):return ["水豚吃到草了！沒水喝也會生病。","牠剛喝過水，找找水源。","看池塘",visit.bind("water")]
		return ["這裡能喝池水。新家得另裝水槽。","累了要有床，看看牠休息的地方。","看草床",visit.bind("rest")]
	if s==2 and (p.stock>0 or t.starter_ate):
		var a:Dictionary=p.welfare.individuals[0]
		var why:="等牠吃到草料，飽足才會回升。"
		if t.starter_ate:why="池塘能喝水，其他棲地要備水槽。" if not d.get("water",false) else "喝過水了。睡在草床上才能恢復體力。"
		return [why,"飽足 %d　水分 %d　體力 %d"%[p.hunger[0],a.water,a.energy],"觀察",center.bind(0)] if p.clock.speed else [why,"繼續時間，觀察需要回升。","繼續",resume]
	if s==3:
		var i:=patient()
		if i<0:return ["睡過草床，體力會回升。來做救援練習。","巡診將觸發一例感染，檢查時暫停。","巡診",drill]
		if not d.get("checked",false):return [p.animal_name(i)+"感染了！先找出牠。","紅色記號是病患。點查看，時間暫停。","查看",inspect]
		if p.crisis.ill(i):
			var timer:float=p.crisis.sick[d.patient].treatment
			if timer>0:
				if p.clock.speed==0:return ["治療需要時間。","繼續園區時間。","繼續",resume]
				return ["治療中，別重複付錢。","還有 %d 秒。康復後得清理排泄物。"%ceili(timer),"觀察",center.bind(i)]
			if not p.crisis.clinic:return ["清潔只剩 %d。髒亂、健康差會增加感染風險。"%p.staff.cleanliness(i),"先建獸醫中心，才能治病。","建院 −80",p.crisis.build_clinic,80]
			return ["同住的動物也可能被傳染。","安排診療，18 秒後檢查康復。","治療 −18",p.crisis.treat.bind(i),18]
		if not recovered():return ["這隻動物已離園。","從照護檢查其他動物。","照護",g.care.open_top]
		if not clean():
			if worker("cleaner")<0 and p.staff.workers.size()>=p.capacity.staff_limit():return g.care.staff_action("cleaner","需要清潔員清理排泄物。")
			if worker("cleaner")<0:return ["已康復！排泄物沒清，還是會有風險。","聘清潔員，每分鐘薪水 8 元。","清潔 −22",sanitation,22]
			return ["清潔員要走進棲地，清完才有效。","清潔 %d／100，觀察排泄物消失。"%p.staff.cleanliness(i),"看清掃" if running() and p.clock.speed else "派清潔員",center.bind(i) if running() and p.clock.speed else sanitation]
		return ["病好了，清潔也回到 %d！"%p.staff.cleanliness(i),"接著分段恢復營運，讀提示時仍會停。","確認康復",confirm]
	if s==12:
		if not d.get("visitors",false):
			if not p.ledger[0]:return ["遊客買票才有收入。","等第一位遊客入園。","繼續",resume]
			return ["遊客已付門票 %d 元。路要通，視線要好。"%p.ledger[0],"找一位遊客，看看他走哪條路。","看遊客",visitors]
		if worker("keeper")<0 and p.staff.workers.size()>=p.capacity.staff_limit():return g.care.staff_action("keeper","需要飼養員補飼料。")
		if worker("keeper")<0:return ["有人買票了！現在請人替你補飼料。","飼養員每分鐘薪水 12 元。","聘僱 −30",hire.bind("keeper"),30]
		return ["飼養員要先備料，才能送到食槽。","先設備料室，休息室可稍後增建。","備料 −45",p.build_staff_room.bind("prep"),45]
	if s==16 and t.ledger_viewed:
		var row:Dictionary=p.economy.daily()
		return ["今日營運收入 %d、支出 %d，淨利 %d。"%[row.operating_income,row.operating_expense,row.operating_profit],"預留薪水和草料費，再迎接新動物。","備新家",finish_book]
	if s in [5,6,7] and p.build_plan.get("valid",false) and p.cash<int(p.build_plan.price):
		return g.care.money(p.build_plan.price)
	if s==8 and p.facility_mode:
		var k:="food" if t.facility("food")==null else "water" if t.facility("water")==null else "rest"
		if p.cash<p.facility_cost(k):return g.care.money(p.facility_cost(k))
	if s==11 and not p.market.active:return ["赤狐吃肉，不能和水豚混住。","新家準備好了，最後才到市場。","市場",m.prepare_fox]
	return m.prompt()
