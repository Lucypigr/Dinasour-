extends RefCounted
## Only new career slots opt into this sequence. Reuse the original tools and evidence IDs.
const TITLES=["水豚的早餐","一起救援","安全的新家","開門做生意","迎接赤狐"]
const ORDER=[0,1,2,3,5,6,7,12,16,8,9,11]
var g:Node
var p:Node
var t:RefCounted
var d:Dictionary

var breath:=0.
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
	if cost()>p.cash and not p.economy.eligible(0):return true
	if t.step==2:return (p.stock>0 or t.starter_ate) and not fed()
	if t.step==3:
		var i:=patient()
		if i<0:return false
		if p.crisis.ill(i):return p.crisis.sick[p.crisis.id_at(i)].treatment>0
		return not clean() and worker("cleaner")>=0
	if t.step==12 and p.ledger[0]==0:return true
	return p.elapsed<breath

func ready(s:int)->bool:
	match s:
		0:return (t.camera_bits&1)!=0
		2:return fed() and (d.get("exam",false) or d.get("bed",false))
		3:return recovered() and clean() and not p.staff_mode and not p.crisis.active
		12:return d.get("visitors",false) and worker("keeper")>=0 and p.staff.prep_built
		16:return t.ledger_viewed and not p.account
		_:return t.ready(s)

func advance():
	if not active() or g.modal!="":return
	if t.step==3 and patient()<0:drill()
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
	breath=p.elapsed+6. if chapter(t.step)>=2 else 0.
	if t.step==3:drill()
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
	p.update_welfare_ui()
	p.persist()

func hire(role:String):
	if not p.staff.hire(role):
		g.care.tool("staff")
		return
	p.staff_selected=p.staff.workers.size()-1
	p.draw_buttons()
	p.persist()

func cost()->int:
	match t.step:
		1:return 60
		2:return 12 if p.stock<=0 and not t.starter_ate else 0
		3:
			if patient()<0:return 0
			if p.crisis.ill(patient()):return 0 if p.crisis.clinic else 80
			return 22 if worker("cleaner")<0 else 0
		5,6,7:return int(p.build_plan.get("price",0)) if p.build_plan.get("valid",false) else 0
		12:return 30 if worker("keeper")<0 else 45 if not p.staff.prep_built else 0
		8:return 40 if t.facility("food")==null else 24 if t.facility("water")==null else 20
		9:return 18 if p.habitat_meat.get(t.facility("food"),0)<=0 else 0
		11:return 50
	return 0
