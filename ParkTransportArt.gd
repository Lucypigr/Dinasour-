extends RefCounted
## Route geometry in park space, vehicle meshes in local space. Forward +Z.
static var meshes:Dictionary={}
static var mats:Dictionary={}
static func mat(hex:String)->StandardMaterial3D:
 if not mats.has(hex):
  var m:=StandardMaterial3D.new();m.albedo_color=Color(hex);m.roughness=.85;mats[hex]=m
 return mats[hex]
static func mesh(parent:Node3D,key:String,shape:PrimitiveMesh,p:Vector3,color:String,rot:=Vector3.ZERO)->MeshInstance3D:
 if not meshes.has(key):meshes[key]=shape
 var n:=MeshInstance3D.new();n.mesh=meshes[key];n.material_override=mat(color);parent.add_child(n);n.position=p;n.rotation=rot
 return n
static func box(n:Node3D,p:Vector3,s:Vector3,color:String,rot:=Vector3.ZERO):
 var b:=BoxMesh.new();b.size=s;mesh(n,"b"+str(s),b,p,color,rot)
static func cyl(n:Node3D,p:Vector3,r:float,h:float,color:String,rot:=Vector3.ZERO,top:=-1.0):
 var b:=CylinderMesh.new();b.top_radius=r if top<0 else top;b.bottom_radius=r;b.height=h;b.radial_segments=10;b.rings=1
 mesh(n,"c"+str([r,h,top]),b,p,color,rot)
static func beam(n:Node3D,a:Vector3,b:Vector3,w:float,color:String):
 var d:=b-a
 if d.length()<.001:return
 var m:=BoxMesh.new();m.size=Vector3(w,w,d.length())
 var x:=mesh(n,"beam"+str([w,snappedf(d.length(),.001)]),m,(a+b)*.5,color)
 x.basis=Basis.looking_at(d,Vector3.UP if absf(d.normalized().y)<.98 else Vector3.FORWARD)
static func wheels(n:Node3D,z:float,r:=.24):
 for x in [-.51,.51]:cyl(n,Vector3(x,r,z),r,.15,"2c3334",Vector3(0,0,PI/2));cyl(n,Vector3(x*1.12,r,z),r*.48,.05,"b3a89a",Vector3(0,0,PI/2))
# Bake rigid components once. Keep moving vehicles independent from their route.
static var fleet_meshes:Dictionary={}
static var paint:StandardMaterial3D

static func bake(parts:Node3D)->ArrayMesh:
 var positions:=PackedVector3Array()
 var normals:=PackedVector3Array()
 var colors:=PackedColorArray()
 var indices:=PackedInt32Array()
 for child:MeshInstance3D in parts.get_children():
  var arrays:=child.mesh.surface_get_arrays(0)
  var offset:=positions.size()
  var normal_basis:=child.transform.basis.inverse().transposed()
  var color:Color=child.material_override.albedo_color
  for v in arrays[Mesh.ARRAY_VERTEX]:positions.append(child.transform*v)
  for i in arrays[Mesh.ARRAY_VERTEX].size():colors.append(color)
  for normal in arrays[Mesh.ARRAY_NORMAL]:normals.append((normal_basis*normal).normalized())
  for i in arrays[Mesh.ARRAY_INDEX]:indices.append(offset+i)
  child.free()
 var data:=[]
 data.resize(Mesh.ARRAY_MAX)
 data[Mesh.ARRAY_VERTEX]=positions
 data[Mesh.ARRAY_NORMAL]=normals
 data[Mesh.ARRAY_COLOR]=colors
 data[Mesh.ARRAY_INDEX]=indices
 var result:=ArrayMesh.new()
 result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
 if paint==null:
  paint=StandardMaterial3D.new()
  paint.vertex_color_use_as_albedo=true
  paint.vertex_color_is_srgb=true
  paint.roughness=.85
 result.surface_set_material(0,paint)
 return result

static func vehicle(n:Node3D,kind:String):
 if not fleet_meshes.has(kind):
  var parts:=Node3D.new()
  assemble_vehicle(parts,kind)
  fleet_meshes[kind]=bake(parts)
  parts.free()
 var vehicle_mesh:=MeshInstance3D.new()
 vehicle_mesh.mesh=fleet_meshes[kind]
 n.add_child(vehicle_mesh)

static func route(parent:Node3D,t:Node3D,r:Dictionary):
 var parts:=Node3D.new()
 assemble_route(parts,t,r)
 var track:=MeshInstance3D.new()
 track.mesh=bake(parts)
 parts.free()
 parent.add_child(track)

static func assemble_vehicle(n:Node3D,kind:String):
 match kind:
  "train":
   box(n,Vector3(0,.32,.14),Vector3(.97,.23,1.65),"344145")
   cyl(n,Vector3(0,.73,.59),.35,.92,"b65c42",Vector3(PI/2,0,0))
   cyl(n,Vector3(0,1.16,.85),.13,.37,"263636")
   cyl(n,Vector3(0,1.36,.85),.19,.10,"263636")
   box(n,Vector3(0,.86,-.42),Vector3(.92,.83,.65),"b65c42")
   box(n,Vector3(0,1.31,-.42),Vector3(1.12,.15,.81),"344145")
   for x in [-.47,.47]:box(n,Vector3(x,1.03,-.41),Vector3(.025,.36,.37),"9ac9cb")
   cyl(n,Vector3(0,.77,1.07),.18,.07,"f6daa1",Vector3(PI/2,0,0))
   wheels(n,.72);wheels(n,-.55)
   # Towed compact carriage with seat rows, canopy and bogie.
   box(n,Vector3(0,.35,-1.53),Vector3(.99,.23,1.37),"b65c42")
   for z in [-1.08,-1.93]:
    wheels(n,z,.19)
    box(n,Vector3(0,.59,z),Vector3(.78,.13,.33),"c9a675")
    for x in [-.43,.43]:box(n,Vector3(x,.92,z),Vector3(.08,.73,.08),"d6b58b")
   box(n,Vector3(0,1.3,-1.53),Vector3(1.07,.12,1.5),"ede1bd")
  "safari":
   box(n,Vector3(0,.43,0),Vector3(1.01,.32,1.68),"77734c")
   box(n,Vector3(0,.72,.57),Vector3(.98,.33,.56),"b3a05b")
   box(n,Vector3(0,1.05,.21),Vector3(.89,.39,.045),"9fc5c3",Vector3(-.22,0,0))
   for z in [-.67,.65]:wheels(n,z,.27)
   for z in [-.53,.12]:
    box(n,Vector3(0,.68,z),Vector3(.86,.18,.34),"d7c6a4")
    for x in [-.46,.46]:box(n,Vector3(x,1.05,z),Vector3(.07,.79,.07),"656449")
   box(n,Vector3(0,1.47,-.25),Vector3(1.08,.10,1.12),"d8c78e")
   for x in [-.32,.32]:box(n,Vector3(x,.72,.88),Vector3(.21,.15,.05),"e7d39b")
  "cable":
   box(n,Vector3(0,.12,0),Vector3(1.06,.17,1.12),"4a9baf")
   box(n,Vector3(0,.92,0),Vector3(1.12,.14,1.15),"4a9baf")
   for x in [-.49,.49]:
    for z in [-.50,.50]:box(n,Vector3(x,.53,z),Vector3(.10,.76,.10),"315b67")
    box(n,Vector3(x,.47,0),Vector3(.035,.38,.82),"9acbd2")
   for z in [-.51,.51]:box(n,Vector3(0,.49,z),Vector3(.83,.41,.035),"a8d3d0")
   box(n,Vector3(0,1.16,0),Vector3(.13,.40,.13),"42575c")
   cyl(n,Vector3(0,1.42,0),.15,.23,"42575c",Vector3(0,0,PI/2))
  "boat":
   var hull:=CylinderMesh.new();hull.top_radius=.67;hull.bottom_radius=.43;hull.radial_segments=8;hull.height=.31
   var h:=mesh(n,"boat_hull",hull,Vector3(0,.03,0),"477b9e");h.scale.z=1.65
   box(n,Vector3(0,.22,0),Vector3(.88,.12,1.5),"d6b98b")
   for z in [-.5,.15,.6]:box(n,Vector3(0,.43,z),Vector3(.82,.14,.29),"e6ddc4")
   for x in [-.48,.48]:
    for z in [-.56,.52]:box(n,Vector3(x,.62,z),Vector3(.06,.80,.06),"385c72")
   box(n,Vector3(0,1.10,0),Vector3(1.07,.12,1.32),"e8e0c7")
   cyl(n,Vector3(0,.48,-.85),.17,.26,"344145")
static func assemble_route(n:Node3D,t:Node3D,r:Dictionary):
 var kind:String=r.kind
 for i in r.nodes.size():
  var p:Vector3=t.world(r,float(i))
  var next:int=(i+1)%r.nodes.size()
  if i<r.nodes.size()-1 or r.loop:
   var q:Vector3=t.world(r,float(next))
   var d:Vector3=(q-p).normalized();var side:=Vector3(-d.z,0,d.x)
   if kind=="train":
    for x in [-.34,.34]:beam(n,p+side*x+Vector3.DOWN*.09,q+side*x+Vector3.DOWN*.09,.065,"737b79")
    for k in [0.0,.5]:box(n,p.lerp(q,k)+Vector3.DOWN*.15,Vector3(.96,.09,.16),"8f785b",Vector3(0,atan2(d.x,d.z),0))
   elif kind=="safari":
    # Road surface follows the tire contact height, including on graded terrain.
    var road:=BoxMesh.new()
    road.size=Vector3(1.28,.12,p.distance_to(q)+.02)
    var strip:=mesh(n,"road"+str(road.size),road,(p+q)*.5+Vector3.DOWN*.06,"a18f6c")
    strip.basis=Basis.looking_at(q-p)
    for side_offset in [-.43,.43]:
     var shift:Vector3=side*side_offset+Vector3.DOWN*.018
     beam(n,p+shift,q+shift,.045,"78664a")
   elif kind=="cable":beam(n,p+Vector3.UP*1.42,q+Vector3.UP*1.42,.035,"526568")
   else:
    if i%2==0:
     cyl(n,p+side*.70,.11,.28,"e6a34f")
   if i%3==1:
    var a:=p.lerp(q,.50)+side*.73+Vector3.UP*.035
    beam(n,a-d*.18,a+d*.18,.055,t.TYPES[kind].color)
    beam(n,a+d*.18,a-d*.01+side*.14,.055,t.TYPES[kind].color)
    beam(n,a+d*.18,a-d*.01-side*.14,.055,t.TYPES[kind].color)
    if not r.loop:
     a+=side*.21;beam(n,a-d*.18,a+d*.18,.055,t.TYPES[kind].color)
     beam(n,a-d*.18,a+d*.01+side*.14,.055,t.TYPES[kind].color)
     beam(n,a-d*.18,a+d*.01-side*.14,.055,t.TYPES[kind].color)
  if kind=="cable" and (i%4==0 or r.stations.has(i)):
   var base:Vector3=t.m().grounded(t.m().cell_world(r.nodes[i]))
   beam(n,base,p+Vector3.UP*1.42,.16,"788b8a")
   box(n,p+Vector3.UP*1.42,Vector3(.85,.12,.23),"788b8a")
  if r.stations.has(i):
   var a:Vector3=t.m().walk_world(r.stations[i])
   var plat:Vector3=p
   if kind=="cable":plat.y=0.0
   beam(n,a+Vector3.UP*.06,plat+Vector3.UP*.06,.64,"b59c77")
   box(n,plat+Vector3.DOWN*.06,Vector3(1.33,.14,1.4),"9c8a69")
   var station:=a.lerp(plat,.43)
   for x in [-.47,.47]:
    for z in [-.45,.45]:box(n,station+Vector3(x,.69,z),Vector3(.09,1.38,.09),"806c51")
   # Cantilevered eaves and a ventilated timber soffit.
   box(n,station+Vector3.UP*1.41,Vector3(1.58,.08,1.48),"243f3e")
   for j in range(-5,6):
    box(n,station+Vector3(j*.135,1.35,0),Vector3(.084,.05,1.32),"bd9667")
   box(n,station+Vector3.UP*1.49,Vector3(1.60,.085,1.50),"365d57")
   for sign_z in [-.75,.75]:
    box(n,station+Vector3(0,1.435,sign_z),Vector3(1.60,.085,.046),t.TYPES[kind].color)
    for s in [-1.,1.]:
     beam(n,station+Vector3(s*.47,.96,sign_z*.6),station+Vector3(s*.74,1.35,sign_z*.78),.065,"986948")
   for j in range(-3,4):
    box(n,station+Vector3(j*.2,1.54,0),Vector3(.018,.025,1.47),"2c4545")
   box(n,station+Vector3.UP*1.03+Vector3(0,0,.46),Vector3(.70,.19,.07),"f0dfa8")

static func icon(kind:String)->Texture2D:
 var paths:Dictionary={
  "train":'<rect x="5" y="7" width="16" height="13" rx="3"/><path d="M8 20L5 25M18 20L21 25M8 25H18M8 10H18M8 15H18"/>',
  "safari":'<path d="M2 18V13L7 13L10 7H21L26 15V20H2Z"/><path d="M10 8V13H21V8"/><circle cx="7" cy="21" r="3"/><circle cx="22" cy="21" r="3"/>',
  "cable":'<path d="M2 4L26 8M14 6V12"/><rect x="5" y="12" width="18" height="12" rx="4"/><path d="M8 15H20M14 15V22"/>',
  "boat":'<path d="M2 17H26L21 24H7Z M8 17V10H20V17M11 10V7H17V10M2 27Q6 25 10 27T18 27T26 27"/>'}
 var img:=Image.new()
 img.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="28" height="28" viewBox="0 0 28 28"><g stroke="#e4ead6" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" fill="none">'+paths[kind]+'</g></svg>')
 return ImageTexture.create_from_image(img)
