extends "res://tests/phase32.gd"
## Each orientation must keep the climbing route inside the booked plot.
func run():
	if OS.get_environment("XDG_DATA_HOME").is_empty():
		quit(2)
		return
	await fresh("user://forest-rack.cfg")
	unlock("red_panda")
	var i:=buy("red_panda")
	var uid:int=p.population.records[i].id
	var id:int=p.habitats.region_at(p.construction.cell(p.animals[i].position))
	var cell:Variant=null
	for c in p.habitats.regions[id].cells:
		if p.habitat_art.free_cell(c) and p.habitat_art.place("hanging_feeder",c):
			cell=c
			break
	if cell==null:
		quit(1)
		return
	var model:Node3D=p.animals[i]
	var center:Vector3=p.construction.cell_world(cell)
	p.arboreal.release(uid)
	for j in 5:
		p.habitat_art.rotations[cell]=j%4
		p.habitat_art.draw_item(cell)
		p.add_habitat_food(cell,"bamboo")
		var before:int=p.food_supply("bamboo")[cell]
		p.hunger[i]=20
		p.welfare.individuals[i].water=100
		check(p.arboreal.start(i,cell,true),"rack reserved "+str(j))
		var seen:Dictionary={}
		var outside:=false
		var deck:=false
		var through_deck:=false
		for n in 600:
			if not p.arboreal.states.has(uid):break
			var phase:String=p.arboreal.states[uid].phase
			seen[phase]=true
			p.arboreal.step(i,.1)
			if phase=="walk":continue
			var local:Vector3=(model.position-center).rotated(Vector3.UP,-PI*.5*(j%4))
			if p.construction.cell(model.position)!=cell or absf(local.z)>.01:outside=true
			if local.y<1.299 and local.x<.309:through_deck=true
			if phase=="perch" and absf(local.y-1.30)<.001 and local.x<-.15:deck=true
			if j==4 and local.y>.6:
				check(p.habitat_art.remove(cell),"remove partially climbed feeder")
				break
		check(not through_deck,"clear of deck underside "+str(j))
		check(not outside,"kept to ladder and plot "+str(j))
		check(not p.arboreal.states.has(uid) and not p.arboreal.reservations.has(cell),"route released "+str(j))
		check(absf(model.rotation.z)<.001 and model.get_meta("contact_shadow").visible and model.position.is_equal_approx(p.construction.grounded(model.position)),"grounded "+str(j))
		if j<4:
			check(deck and seen.has("up") and seen.has("down"),"reached rotated deck "+str(j))
			check(p.food_supply("bamboo")[cell]==before-1 and p.hunger[i]>45,"single serving "+str(j))
		else:check(p.hunger[i]==20,"interruption gives no food")
	quit(int(failures>0))
