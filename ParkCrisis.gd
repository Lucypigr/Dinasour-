extends Node3D
## Discrete veterinary and security simulation, keyed by stable individual IDs.
const CLINIC_COST=80
const TREAT_COST=18
const REPAIR_COST=24
const CAPTURE_COST=35
var park: Node
var clinic:=false
var sick: Dictionary={}
var immunity: Dictionary={}
var gate_health: Dictionary={}
var escape: Dictionary={}
var treatments:=0
var rescues:=0
var sample:=0.0
var storm_time:=0.0
var storm_left:=0.0
var active:=false
var selected_id:=-1
var status:=""
var building:=Node3D.new()
var marks: Dictionary={}
var medics: Dictionary={}
var rescue_unit: Node3D
var sun_energy:=1.0

func _ready():
	add_child(building)
	sun_energy=park.sun.light_energy

func id_at(i: int) -> int:
	return park.population.records[i].id if i>=0 and i<park.population.records.size() else -1

func ill(i: int) -> bool:
	return sick.has(id_at(i))

func escaped(i: int) -> bool:
	return not escape.is_empty() and escape.id==id_at(i)

func closed() -> bool:
	return not escape.is_empty()

func home_id(i: int) -> int:
	if not park.relocated[i]: return -1
	return park.habitats.region_at(escape.home if escaped(i) else park.construction.cell(park.animals[i].position))

func broken_gates() -> Array[Vector3i]:
	var out: Array[Vector3i]=[]
	if closed() and not escape.repaired: out.append(escape.gate)
	return out

func mark(i: int,label: String):
	var uid:=id_at(i)
	if uid<0: return
	var animal: Node3D=park.animals[i]
	var icon: Label3D=marks.get(uid)
	if not is_instance_valid(icon) or icon.get_parent()!=animal:
		icon=Label3D.new()
		icon.font_size=56
		icon.pixel_size=.008
		icon.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		icon.no_depth_test=true
		icon.modulate=Color("ff986c")
		icon.position=Vector3(0,2.4,0)
		animal.add_child(icon)
		marks[uid]=icon
	icon.text=label
	icon.visible=not label.is_empty()

func draw_clinic():
	for n in building.get_children():
		building.remove_child(n)
		n.queue_free()
	if not clinic:return
	var font:Font=park.landscape.sign_font if is_instance_valid(park.landscape) else null
	preload("res://ParkArchitecture.gd").draw(park,building,"vet",Vector3(-9.4,0,-1.9),Vector3(3.0,1.15,2.5),0.0,font)

func pay(cost: int,emergency:=false,category:="") -> bool:
	if park.cash<cost and not emergency: return fail("資金不足")
	var paid:=mini(maxi(park.cash,0),cost)
	park.cash-=paid
	park.economy.crisis_spent+=paid
	if category in ["treatment","clinic_build"]:park.economy.extras[category]+=paid
	park.economy.upkeep_debt+=cost-paid
	return true

func fail(message: String) -> bool:
	status=message
	update()
	return false

func done(message: String) -> bool:
	status=message
	park.persist()
	update()
	return true

func build_clinic() -> bool:
	if clinic: return fail("獸醫中心已建")
	if not pay(CLINIC_COST,false,"clinic_build"): return false
	clinic=true
	draw_clinic()
	return done("獸醫中心已啟用")

func infect(i: int) -> bool:
	var uid:=id_at(i)
	if uid<0 or sick.has(uid) or immunity.has(uid) or escaped(i): return false
	if park.aviary!=null:park.aviary.release(uid)
	sick[uid]={"severity":12.0,"time":0.0,"treatment":0.0,"kind":"infection"}
	mark(i,"+")
	status=park.animal_name(i)+" 出現感染"
	return true

func injure(i: int,severity: float) -> bool:
	var uid:=id_at(i)
	if uid<0 or sick.has(uid) or escaped(i): return false
	if park.aviary!=null:park.aviary.release(uid)
	sick[uid]={"severity":clampf(severity,12,100),"time":0.0,"treatment":0.0,"kind":"injury"}
	mark(i,"!")
	status=park.animal_name(i)+" 受傷，須診療"
	return true

func medic(i: int):
	var uid:=id_at(i)
	var n: Node3D=medics.get(uid)
	if not is_instance_valid(n):
		n=Node3D.new()
		add_child(n)
		park.shape(n,Vector3(0,.48,0),Vector3(.36,.74,.36),"deeee8",true)
		park.shape(n,Vector3(0,.97,0),Vector3.ONE*.33,"b98564",true)
		park.shape(n,Vector3(0,1.1,0),Vector3(.4,.12,.4),"75b6a6")
		park.shape(n,Vector3(.28,.43,0),Vector3(.23,.36,.26),"b6564b")
		medics[uid]=n
	n.position=park.animals[i].position+Vector3(.65,0,.4)

func clear_medic(uid: int):
	var n: Node3D=medics.get(uid)
	if is_instance_valid(n): n.queue_free()
	medics.erase(uid)

func treat(i: int,local_kit:=false) -> bool:
	var uid:=id_at(i)
	if (not clinic and not (local_kit and park.staff.logistics.has_kind("clinic"))) or not sick.has(uid) or sick[uid].treatment>0 or escaped(i):
		return fail("需要獸醫中心及尚未治療的患病動物")
	if not pay(TREAT_COST,true,"treatment"): return false
	sick[uid].treatment=18.0
	medic(i)
	mark(i,"+")
	return done("已開始診療，18 秒後康復")

func gate_for(i: int) -> Variant:
	if i<0 or i>=park.animals.size() or not park.relocated[i]: return null
	var id:=home_id(i)
	if not park.habitats.usable(id): return null
	for e in park.construction.gates:
		var cells: Array=park.construction.adjacent_cells(e)
		for j in 2:
			if park.habitats.region_at(cells[j])==id and park.habitats.region_at(cells[1-j])==-1 and park.construction.paths.has(cells[1-j]):
				return e
	return null

func condition(e: Variant) -> float:
	return float(gate_health.get(e,100.0))

func enclosure_safety(i:int)->float:
	var id:=home_id(i)
	if id<0 or not park.habitats.usable(id): return 100.0
	var record:Dictionary=park.population.records[i]
	var profile:Dictionary=park.population.profile(record)
	var required:float=clampf(20+profile.length*10+float(profile.ecology.aggression)*25+(15 if profile.diet!="plant" else 0),20,100)
	var strength:=100
	for c in park.habitats.regions[id].cells:
		for d in park.habitats.DIRECTIONS:
			if park.habitats.region_at(c+d)!=id:
				strength=mini(strength,park.construction.security(park.habitats.edge(c,c+d)))
	return minf(100.0,100.0*strength/required)

func capable(i: int) -> bool:
	if i<0 or i>=park.animals.size(): return false
	var r: Dictionary=park.population.records[i]
	return not preload("res://ParkSpecies.gd").MARINE.has(r.species) and park.relocated[i] and park.diet(i)!="plant" and park.population.stage(r)=="成年" and r.pregnancy.is_empty() and not ill(i)

func trigger_escape(i: int,e: Vector3i) -> bool:
	if closed() or not capable(i) or gate_for(i)!=e or condition(e)>0: return false
	var cells: Array=park.construction.adjacent_cells(e)
	var id:=home_id(i)
	var home: Vector2i=cells[0] if park.habitats.region_at(cells[0])==id else cells[1]
	var outside: Vector2i=cells[1] if home==cells[0] else cells[0]
	if park.aviary!=null:park.aviary.release(id_at(i))
	escape={"id":id_at(i),"gate":e,"home":home,"outside":outside,"repaired":false,"capture":0.0,"roam":0.0}
	park.animals[i].position=park.construction.grounded(park.construction.cell_world(outside))
	park.brains[i].reset()
	park.eating[i]=0.0
	park.actions[i]="逃脫"
	mark(i,"!")
	park.staff.update_gate_access()
	park.guests.refresh_views()
	park.guests.rating=maxf(0,park.guests.rating-8)
	for g in park.visitors:
		g.satisfaction=maxf(0,g.satisfaction-30)
		g.leave=true
		park.guests.goal(g,park.guests.START,"exit")
	status=park.animal_name(i)+" 逃脫！園區暫停入場"
	park.persist()
	update()
	return true

func repair(e: Variant) -> bool:
	if not e is Vector3i or not park.construction.gates.has(e) or condition(e)>=100: return fail("沒有需要維修的大門")
	if not pay(REPAIR_COST,closed() and escape.gate==e): return false
	gate_health[e]=100.0
	if closed() and escape.gate==e:
		escape.repaired=true
		park.staff.update_gate_access()
	return done("大門已修復")

func capture() -> bool:
	if not closed() or not escape.repaired or escape.capture>0:
		return fail("請先修復破損大門")
	if not pay(CAPTURE_COST,true): return false
	escape.capture=10.0
	draw_rescue()
	return done("捕捉隊已出動，10 秒後安置")

func draw_rescue():
	if is_instance_valid(rescue_unit): return
	rescue_unit=Node3D.new()
	add_child(rescue_unit)
	var p: Vector3=park.construction.cell_world(escape.outside)
	for d in [Vector2i.RIGHT,Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN]:
		var near: Vector2i=escape.outside+d
		if park.staff.road(near):
			p=park.construction.cell_world(near)
			break
	rescue_unit.position=p
	park.shape(rescue_unit,Vector3(0,.38,0),Vector3(1.15,.55,.78),"e6b55a")
	park.shape(rescue_unit,Vector3(.28,.75,0),Vector3(.55,.45,.72),"e9d8b5")
	park.shape(rescue_unit,Vector3(.29,.83,0),Vector3(.58,.28,.73),"548b93")
	for x in [-.36,.36]:
		for z in [-.40,.40]:
			park.shape(rescue_unit,Vector3(x,.18,z),Vector3(.31,.31,.24),"253633",true)
	park.shape(rescue_unit,Vector3(.28,1.04,0),Vector3(.22,.13,.22),"f05e37",true)

func clear_rescue():
	if is_instance_valid(rescue_unit):
		rescue_unit.queue_free()
		rescue_unit=null

func move_escaped(i: int,dt: float):
	if escape.capture>0:
		if is_instance_valid(rescue_unit):
			rescue_unit.position=rescue_unit.position.move_toward(park.animals[i].position+Vector3(.9,0,0),dt*.8)
		park.actions[i]="鎮靜捕捉"
		park.animate(i,"idle")
		return
	escape.roam+=dt
	var center: Vector3=park.construction.cell_world(escape.outside)
	var target:=center+Vector3(sin(escape.roam*.7)*.72,0,cos(escape.roam*.7)*.72)
	var model: Node3D=park.animals[i]
	var delta:=target-model.position
	delta.y=0.0
	if delta.length()>0.03:
		model.rotation.y=atan2(-delta.z,delta.x)
		model.position=park.construction.grounded(model.position+delta.normalized()*minf(delta.length(),dt*1.7))
	park.actions[i]="逃脫"
	park.animate(i,"walk")
	mark(i,"!")

func finish_capture():
	clear_rescue()
	var i: int=park.population.index_of(escape.id)
	if i>=0:
		park.animals[i].position=park.cell_slot(i,escape.home)
		park.brains[i].reset()
		park.welfare.individuals[i].stress=25.0
		park.eating[i]=0.0
		park.actions[i]="安全返回"
		park.animate(i,"idle")
		mark(i,"")
	escape={}
	rescues+=1
	park.staff.update_gate_access()
	park.guests.refresh_views()
	park.arrival=1.0
	done("已成功捕捉，園區恢復營運")

func climate_storm():
	for e in park.construction.gates:
		if not closed() or escape.gate!=e:gate_health[e]=maxf(0,condition(e)-30)
	if not park.construction.gates.is_empty():status="暴風雨造成大門耗損"

func spread_delay(i:int)->int:
	return 24 if park.challenge.id.is_empty() and not park.sandbox and park.welfare.individuals[i].health>=40 else 16

func step(dt: float):
	for uid in immunity.keys():
		immunity[uid]-=dt
		if immunity[uid]<=0 or park.population.index_of(uid)<0: immunity.erase(uid)
	for uid in sick.keys():
		var i: int=park.population.index_of(uid)
		if i<0:
			sick.erase(uid)
			clear_medic(uid)
			marks.erase(uid)
			continue
		var d: Dictionary=sick[uid]
		if d.treatment<=0 and park.guide.first and park.guide.first.protected():continue
		d.time+=dt
		if d.treatment>0:
			medic(i)
			d.treatment-=dt
			if d.treatment<=0:
				sick.erase(uid)
				clear_medic(uid)
				immunity[uid]=90.0
				park.welfare.individuals[i].health=minf(100,park.welfare.individuals[i].health+35)
				treatments+=1
				mark(i,"")
				status=park.animal_name(i)+" 已康復"
				if active: update()
				continue
		else:
			d.severity=minf(100,d.severity+dt*.32*(1.0 if d.get("kind")=="injury" else lerpf(1.25,.75,float(park.population.records[i].genes.get("resistance",.5)))))
			park.welfare.individuals[i].health=maxf(0,park.welfare.individuals[i].health-dt*(.2+d.severity*.008))
		mark(i,"+" if d.treatment>0 else "!")
	if closed():
		var i: int=park.population.index_of(escape.id)
		if i<0:
			# Natural death during an emergency does not leave a permanent closure.
			gate_health[escape.gate]=100.0
			clear_rescue()
			escape={}
			park.staff.update_gate_access()
			park.guests.refresh_views()
		elif escape.capture>0:
			escape.capture-=dt
			if escape.capture<=0: finish_capture()
	if park.climate!=null and park.climate.active():
		storm_left=20.0 if park.climate.storm_now() else 0.0
	else:
		storm_time+=dt
		storm_left=maxf(0,storm_left-dt)
		if storm_time>=240:
			storm_time=fmod(storm_time,240)
			if not park.construction.gates.is_empty():
				storm_left=20
				climate_storm()
		park.sun.light_energy=sun_energy*(.65 if storm_left>0 else 1.0)
	sample+=dt
	if sample<8: return
	var span:=sample
	sample=0
	for e in gate_health.keys():
		if not park.construction.gates.has(e): gate_health.erase(e)
	for i in park.animals.size():
		if not escaped(i) and not ill(i):
			var dirty: bool=park.staff.cleanliness(i)<45 and park.welfare.individuals[i].health<80
			var vulnerable: bool=park.welfare.individuals[i].health<lerpf(40.0,24.0,float(park.population.records[i].genes.get("resistance",.5)))
			var contagious:=false
			for j in park.animals.size():
				if ill(j) and sick[id_at(j)].get("kind","infection")!="injury" and sick[id_at(j)].treatment<=0 and sick[id_at(j)].time>=spread_delay(j) and park.same_habitat(i,j):
					contagious=true
					break
			if (dirty or vulnerable or contagious) and not (park.guide.first and park.guide.first.protected()):infect(i)
		if not closed() and capable(i):
			var e: Variant=gate_for(i)
			if e!=null:
				var safety:=enclosure_safety(i)
				if safety<100: status="圍欄強度不足，建議升級"
				if park.welfare.individuals[i].stress>=55 or park.hunger[i]<25 or safety<100:
					gate_health[e]=maxf(0,condition(e)-span*(.75+(100-safety)*.02))
				if condition(e)<=0: trigger_escape(i,e)
	if active: update()

func snapshot() -> Dictionary:
	return {"clinic":clinic,"sick":sick.duplicate(true),"immunity":immunity.duplicate(),"gates":gate_health.duplicate(),"escape":escape.duplicate(),"treatments":treatments,"rescues":rescues,"sample":sample,"storm_time":storm_time,"storm_left":storm_left}

func restore(data: Variant):
	if not data is Dictionary: return
	clinic=data.get("clinic",false)==true
	draw_clinic()
	for uid in data.get("sick",{}):
		var d: Variant=data.sick[uid]
		if uid is int and park.population.index_of(uid)>=0 and d is Dictionary and d.get("severity") is float and d.get("time") is float and d.get("treatment") is float:
			sick[uid]={"severity":clampf(d.severity,0,100),"time":maxf(0,d.time),"treatment":clampf(d.treatment,0,18),"kind":"injury" if d.get("kind")=="injury" else "infection"}
			mark(park.population.index_of(uid),"+")
			if sick[uid].treatment>0: medic(park.population.index_of(uid))
	for uid in data.get("immunity",{}):
		if uid is int and park.population.index_of(uid)>=0 and data.immunity[uid] is float:
			immunity[uid]=clampf(data.immunity[uid],0,90)
	for e in data.get("gates",{}):
		if e is Vector3i and park.construction.gates.has(e) and data.gates[e] is float: gate_health[e]=clampf(data.gates[e],0,100)
	var event: Variant=data.get("escape",{})
	if event is Dictionary and not event.is_empty() and event.get("id") is int and park.population.index_of(event.id)>=0 and event.get("gate") is Vector3i and park.construction.gates.has(event.gate) and event.get("home") is Vector2i and park.habitats.usable(park.habitats.region_at(event.home)) and event.get("outside") is Vector2i and park.construction.paths.has(event.outside) and event.get("capture") is float and event.get("roam") is float:
		escape={"id":event.id,"gate":event.gate,"home":event.home,"outside":event.outside,"repaired":event.get("repaired",false)==true,"capture":clampf(event.capture,0,10),"roam":maxf(0,event.roam)}
		mark(park.population.index_of(event.id),"!")
		if escape.capture>0: draw_rescue()
	treatments=maxi(0,int(data.get("treatments",0)))
	rescues=maxi(0,int(data.get("rescues",0)))
	sample=clampf(float(data.get("sample",0)),0,7.99)
	storm_time=clampf(float(data.get("storm_time",0)),0,239.99)
	storm_left=clampf(float(data.get("storm_left",0)),0,20)
	park.sun.light_energy=sun_energy*(.65 if storm_left>0 else 1.0)
	park.staff.update_gate_access()

func chosen() -> int:
	return park.population.index_of(selected_id)

func open():
	active=true
	if park.guide.first.active() and park.guide.step==3 and park.guide.first.patient()>=0:park.guide.first.d.checked=true
	park.selected=-1
	park.set_view(false)
	selected_id=escape.id if closed() else (sick.keys()[0] if not sick.is_empty() else id_at(0))
	status=""
	focus()
	update()

func close():
	active=false
	park.info="危機管理｜獸醫、設備維修與逃脫處理"
	park.draw_buttons()
	park.refresh()

func focus():
	var i:=chosen()
	if i>=0:
		park.market.focus_home(park.animals[i].position)

func cycle(delta: int):
	if park.animals.is_empty(): return
	selected_id=id_at(posmod(chosen()+delta,park.animals.size()))
	status=""
	focus()
	update()
	if active and chosen()>=0:park.guide.learning_event("vet","檢視："+park.animal_name(chosen()))

func details() -> String:
	var i:=chosen()
	var gate: Variant=escape.gate if closed() else gate_for(i)
	var state: String="緊急閉園" if closed() else "正常營運"
	if storm_left>0: state+="｜暴風雨"
	var animal: String=park.animal_name(i) if i>=0 else "無動物"
	if i>=0 and ill(i):
		var d: Dictionary=sick[id_at(i)]
		if d.treatment>0:animal+="｜治療 %d 秒"%ceili(d.treatment)
		elif d.get("kind","infection")=="injury":animal+="｜受傷 %.0f%%"%d.severity
		else:animal+="｜感染 %.0f%%・傳染風險倒數 %d 秒"%[d.severity,maxi(0,spread_delay(i)-floori(d.time))]
	if closed(): animal+="｜捕捉 %d 秒"%ceili(escape.capture) if escape.capture>0 else "｜已逃脫："+park.population.records[park.population.index_of(escape.id)].name if park.population.index_of(escape.id)>=0 else ""
	return "%s｜患病 %d｜已治癒 %d｜捕捉 %d\n%s｜大門 %s｜%s"%[state,sick.size(),treatments,rescues,animal,"無" if gate==null else "%d%%"%roundi(condition(gate)),status]

func update():
	if active:
		park.draw_buttons()
		park.refresh()

func buttons():
	var i:=chosen()
	var e: Variant=escape.gate if closed() else gate_for(i)
	park.button("上一隻",cycle.bind(-1))
	park.button("下一隻",cycle.bind(1))
	if not clinic: park.button("獸醫中心 −80",build_clinic)
	else: park.button("診療 −18",treat.bind(i)).disabled=not ill(i) or sick[id_at(i)].treatment>0 or escaped(i)
	park.button("維修 −24",repair.bind(e)).disabled=e==null or condition(e)>=100
	if closed(): park.button("捕捉 −35",capture).disabled=not escape.repaired or escape.capture>0
	park.button("返回",close)
