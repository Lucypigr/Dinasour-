extends SceneTree
const ART=preload("res://ParkFormalArt.gd")
const C=preload("res://ParkBuildCatalog.gd")
var failures:=0
func check(ok:bool,label:String):
	print("PASS " if ok else "FAIL ",label)
	if not ok:failures+=1
func _initialize():call_deferred("run")
func run():
	var file:="user://phase34-formal.cfg"
	DirAccess.remove_absolute(file)
	var p:Node=load("res://Park.tscn").instantiate()
	p.save_path=file
	root.add_child(p)
	p.set_process(false)
	p.set_speed(0)
	p.cash=100000
	p.sandbox=true
	p.guide.dismiss()
	var sources:Dictionary={}
	for row in ART.PROPS.values():sources[row[0]]=true
	for key in ART.HOUSES.values():sources["suburban/"+key]=true
	for key in ["building/border","building/column-wide","building/floor","building/roof-flat-square","roads/road-straight","roads/road-side","roads/tile-low","survival/structure-roof","furniture/bench","nature/bridge_woodNarrow","nature/lily_large","nature/fence_gate"]:
		sources[key]=true
	for key in p.construction_view.FENCE_MODEL.values():sources[key]=true
	for key:String in sources:
		var model:Mesh=ART.mesh(key)
		check(model!=null and model.get_surface_count()>0 and model.get_aabb().size.length()>.001,"formal mesh "+key)
		check(ART.mesh(key)==model,"shared mesh "+key)
	for key:String in ART.PROPS:
		var n:=Node3D.new()
		p.add_child(n)
		p.habitat_art.model(n,key,"forest")
		check(n.get_child_count()>0 and n.get_child(0).has_meta("formal_source"),"build catalog uses source "+key)
		n.free()
	for key in preload("res://ParkArchitecture.gd").LABELS:
		var n:Node3D=preload("res://ParkArchitecture.gd").draw(p,p,key,Vector3.ZERO,Vector3(2,1,2),0.,p.landscape.sign_font)
		check(n.get_children().filter(func(c):return c.has_meta("formal_source")).size()>=3,"actual service modules "+key)
		var frame:MeshInstance3D=n.get_node("CedarFrame")
		var label:Label3D=n.get_child(-1)
		var other:Node3D=preload("res://ParkArchitecture.gd").draw(p,p,key,Vector3.ZERO,Vector3(2,1,2))
		check(frame.mesh.get_surface_count()==1 and frame.mesh==other.get_node("CedarFrame").mesh,"shared cladding "+key)
		check(label.text==preload("res://ParkArchitecture.gd").LABELS[key] and label.position.z>.98 and label.get_aabb().size.x<1.2,"front lettering "+key)
		var tile:Texture2D=p.ux.icon("facility:staff_rest" if key=="rest" else "service:"+key)
		check(tile is AtlasTexture and tile.atlas!=null and tile.get_size()==Vector2(128,128),"station preview "+key)
		other.free()
		n.free()
	for k in ["PanelContainer","Panel","PopupPanel","Button","LineEdit","ProgressBar","VScrollBar","HSlider","TabContainer"]:
		var style:String={"Button":"normal","LineEdit":"normal","ProgressBar":"fill","VScrollBar":"grabber","HSlider":"slider","TabContainer":"tab_selected"}.get(k,"panel")
		var skin:StyleBox=p.ui.theme.get_stylebox(style,k)
		check(skin is StyleBoxTexture and skin.texture!=null and "art/formal/ui/" in skin.texture.resource_path,"actual UI skin "+k)
	p.market.open()
	p.market.select_species("snow_leopard")
	check(p.market.quick_build() and p.market.buy(),"new terrain fixture uses real market")
	p.market.close()
	var id:int=p.crisis.home_id(p.animals.size()-1)
	var c:Vector2i=p.habitats.regions[id].cells[0]
	for key in ["jungle","desert","alpine","mud","leaf","snow"]:
		check(p.habitat_art.paint(key,c),"paint "+key+" via existing placement")
		check(p.habitat_art.terrain[c]==key and p.habitat_art.groups[key].multimesh.instance_count>0,"terrain renders "+key)
		var m:ShaderMaterial=p.habitat_art.groups[key].multimesh.mesh.material
		check(m.get_shader_parameter("surface_tex")==ART.texture(key),"actual texture "+key)
	check("snow" in preload("res://ParkSpecies.gd").ecology("snow_leopard").biomes,"snow habitat preference")
	check(p.terrain_editor.materials.has("leaf") and p.terrain_editor.materials.has("snow"),"height mesh includes new materials")
	p.persist()
	var state:Dictionary=p.construction.snapshot()
	p.queue_free()
	await process_frame
	p=load("res://Park.tscn").instantiate()
	p.save_path=file
	root.add_child(p)
	p.set_process(false)
	check(p.habitat_art.terrain.get(c)=="snow" and p.construction.snapshot()==state,"new terrain restore preserves grid")
	check(p.animals.size()>1 and p.construction_view.formal_count("surface:pavers")>0,"save retains animals and entry road")
	p.queue_free()
	await process_frame
	quit(failures)
