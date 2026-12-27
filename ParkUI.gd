extends Node
## Responsive presentation only: all purchases and placement remain in Park.
const CATALOG=preload("res://ParkBuildCatalog.gd")
const ICONS={
"map":"<path d='M5 13L23 5 42 14 59 6V51L42 59 23 50 5 58Z' fill='#c7dfae'/><path d='M23 5V50M42 14V59' stroke='#396c57' stroke-width='4'/><path d='M8 31Q25 13 32 33T56 30' stroke='#6199ae' stroke-width='5' fill='none'/>",
"pause":"<path d='M20 12V52M44 12V52' stroke='#ffe5aa' stroke-width='11' stroke-linecap='round'/>",
"play":"<path d='M13 6L57 32 13 58Z' fill='#c3eca5'/>",
"home_leaf":"<path fill='#b2d599' d='M11 41Q0 13 57 5Q61 56 19 50Z'/><path d='M8 56L45 19M24 40L24 27M31 33L44 33' stroke='#32604b' stroke-width='4' fill='none'/>",
"book":"<path fill='#f1d29c' d='M4 12Q19 6 30 15V55Q18 47 4 52ZM60 12Q45 6 34 15V55Q46 47 60 52Z'/>",
"flag":"<path d='M13 57V8' stroke='#d1e4bc' stroke-width='5'/><path fill='#efb77a' d='M16 9Q25 4 36 9T56 9L52 34Q44 39 34 34T16 34Z'/>",

"ledger_habitat":"<path fill='#7fb584' d='M2 52L20 14 36 38 45 21 62 52Z'/><path d='M11 54Q30 37 55 54' fill='none' stroke='#92d6de' stroke-width='7'/>",
"ledger_guests":"<g fill='#9fccbc'><circle cx='20' cy='17' r='11'/><path d='M2 55V44Q20 20 38 44V55Z'/></g><g fill='#e1b47a'><circle cx='46' cy='26' r='9'/><path d='M33 56V47Q47 28 60 47V56Z'/></g>",
"ledger_family":"<path d='M7 37Q7 24 23 6Q39 22 39 37Q39 56 23 56Q7 56 7 37Z' fill='#ebcb8e'/><path d='M32 43Q32 35 46 20Q59 35 59 44Q59 58 46 58Q32 58 32 43Z' fill='#98ceb3' stroke='#204346' stroke-width='3'/>",
"ledger_population":"<path d='M10 39V28H53V39M32 15V42' stroke='#8ecab4' stroke-width='5' fill='none'/><g fill='#ecc584'><circle cx='32' cy='12' r='10'/><circle cx='10' cy='47' r='8'/><circle cx='32' cy='47' r='8'/><circle cx='53' cy='47' r='8'/></g>",
"ledger_conserve":"<path d='M9 41Q3 15 57 5Q61 60 22 53Z' fill='#91d4a4'/><path d='M6 58L44 21' fill='none' stroke='#285d49' stroke-width='6'/>",
"ledger_climate":"<circle cx='41' cy='21' r='17' fill='#f2c67b'/><path d='M12 53C-1 49 2 30 15 30C18 9 48 15 48 32C63 32 65 52 50 53Z' fill='#addae5'/>",
"build":"<path d='M8 42L40 10 48 18 16 50Z' fill='#d3b27c'/><path d='M33 17L43 27M16 34L26 44' stroke='#473c35' stroke-width='3'/>",
"habitat":"<path d='M7 29Q32 47 57 29L49 48H15Z' fill='#ad845c'/><ellipse cx='32' cy='29' rx='25' ry='8' fill='#a6be68'/>",
"scenery":"<path d='M29 57V29H35V57' fill='#a77c50'/><path d='M32 4L9 39H55Z' fill='#82ad78'/>",
"guest":"<path d='M8 30H56V53H8Z' fill='#d4af78'/><path d='M5 30L14 12H50L59 30Z' fill='#e4a16b'/><path d='M25 53V36H39V53' fill='#4b6055'/>",
"animal":"<ellipse cx='32' cy='40' rx='16' ry='13' fill='#d6b485'/><g fill='#d6b485'><circle cx='12' cy='23' r='8'/><circle cx='26' cy='14' r='8'/><circle cx='42' cy='14' r='8'/><circle cx='54' cy='23' r='8'/></g>",
"staff":"<circle cx='32' cy='16' r='11' fill='#d9b48d'/><path d='M13 52V37Q32 25 51 37V52Z' fill='#81a8a0'/><path d='M17 10H47V16H17Z' fill='#b5caa2'/>",
"manage":"<rect x='12' y='9' width='40' height='47' rx='4' fill='#c5d8bc'/><path d='M21 44V34M32 44V24M43 44V18' stroke='#407367' stroke-width='6'/>",
"water":"<path d='M32 5Q55 31 53 40A21 21 0 0 1 11 40Q9 31 32 5Z' fill='#67bdd1'/>",
"fence":"<path d='M8 54V13M32 54V13M56 54V13M7 25H57M7 43H57' stroke='#c4a17d' stroke-width='7'/>",
"gate":"<path d='M8 53V10H56V53M18 53V20H46V53' fill='none' stroke='#d3c3a3' stroke-width='5'/>",
"rest":"<rect x='6' y='29' width='52' height='20' rx='7' fill='#c6a875'/><rect x='10' y='23' width='18' height='12' rx='4' fill='#f0d8ae'/>",
"bin":"<path d='M16 18H48L44 56H20Z' fill='#86a997'/><path d='M12 18H52M25 11H39' stroke='#d1dfc4' stroke-width='5'/>",
"road":"<path d='M9 59L24 5H40L55 59Z' fill='#baa991'/><path d='M32 12V52' stroke='#fff0c5' stroke-width='3' stroke-dasharray='9 6'/>",
"check":"<path d='M11 33L25 47 54 15' stroke='#a5d8a1' stroke-width='8' fill='none'/>",
"cancel":"<path d='M14 14L50 50M50 14L14 50' stroke='#efb09a' stroke-width='7'/>",
"settings":"<circle cx='32' cy='32' r='19' fill='none' stroke='#c1d4c3' stroke-width='10'/><path d='M32 3V15M32 49V61M3 32H15M49 32H61' stroke='#c1d4c3' stroke-width='9'/>",
"rotate":"<path d='M48 17A22 22 0 1 0 53 40M48 17V4M48 17H34' stroke='#c1d4c3' stroke-width='5' fill='none'/>"}
const PROP_DESC={"climate_heater":"半徑2格局部升溫，需要付費維護","climate_cooler":"半徑2格局部降溫，需要付費維護","rain_shelter":"局部防雨與遮蔭","climate_rest":"保暖與實際休息","climate_lamp":"夜間道路照明，無即時光源","rope_high":"高處繩索攀爬","tree_bridge":"相鄰平台安全跨越","climb_tower":"多層攀爬與休息","hanging_feeder":"樹棲專用食物","primate_nest":"高架巢台休息","puzzle_feeder":"互動覓食減壓","cool_zone":"局部降溫，持續營運費","warm_zone":"局部升溫，持續營運費","wallow":"動物浸水休息，非飲用水","ball":"球類豐容","log":"嗅聞豐容","feeder":"枝葉覓食豐容","tree":"植被與景觀","rock":"岩石地景","pond":"裝飾水景，非飲水","shelter":"遮蔽與舒適","grass_tuft":"低矮植被","bush":"灌木植被","flowers":"花卉植被","oak":"闊葉植被","pine":"針葉植被","palm":"熱帶植被","bamboo":"竹類植被","fern":"林下植被","cactus":"乾旱植被","reeds":"水邊植被","pebbles":"小型岩石","boulder":"大型岩石","pillar":"直立岩石","rockery":"岩石地景","cave":"提供遮蔽","lily_pool":"裝飾水景，非飲水","spring":"裝飾水景，非飲水","fountain":"裝飾水景，非飲水","seat":"純裝飾座椅","lamp":"公共裝飾","planter":"植被與景觀","sign":"設定園區導覽","flag":"公共裝飾","statue":"公共裝飾","arch":"公共裝飾","lantern":"公共裝飾","urn":"公共裝飾","fallen_tree":"探索豐容","climber":"攀爬豐容","stumps":"探索豐容","canopy":"提供遮蔽","indoor":"提供遮蔽","puzzle":"益智豐容","meat_rack":"覓食豐容","hanging":"玩耍豐容","scratch":"磨蹭豐容","nest":"提供遮蔽","sandpit":"探索豐容","tunnel":"探索豐容"}
var park:Node
var bottom:PanelContainer
var hud_header:BoxContainer
var rail:BoxContainer
var observation:GridContainer
var category_back:Button
var categories:GridContainer
var cat_scroll:ScrollContainer
var tools_row:HBoxContainer
var pause_key:=Button.new()
var pace_key:=Button.new()
var resume_speed:=1
var drawer:=GridContainer.new()
var sections:=HBoxContainer.new()
var section:=0
var last_mode:=""
var panel_state:="expanded"
var scroll:ScrollContainer
var settings_row:GridContainer
var category:=""
var collapsed:=false
var settings_open:=false
var scale_level:=0
var cache:Dictionary={}
var pending:Dictionary={}
var preview:SubViewport
var root:Node3D
var camera:Camera3D
var busy:=false
var last_size:=Vector2.ZERO
var safe:=Vector4.ZERO
var resize_queued:=false
var category_buttons:Dictionary={}
var targets:Dictionary={}
var zoom_button:Button
var setting_button:Button
var fold_button:Button
var build_tabs:=GridContainer.new()
var tab_buttons:Dictionary={}
var build_more:=false
const BUILD_LINKS=["水族館","雨林館","建造工具箱","自由建造","交通運輸"]
var body:VBoxContainer
var portrait:=false
var single_line:=false

func _init(p:Node):
	park=p

static func glyph(art:String)->Texture2D:
	var img:=Image.new()
	img.load_svg_from_string("<svg xmlns='http://www.w3.org/2000/svg' width='64' height='64' viewBox='0 0 64 64'>"+art+"</svg>")
	return ImageTexture.create_from_image(img)

func icon(key:String)->Texture2D:
	if cache.has(key):return cache[key]
	if key.begins_with("service:") or key.begins_with("facility:"):
		var service:String=key.trim_prefix("service:").trim_prefix("facility:")
		service={"staff_rest":"rest","repair":"maintenance","clean":"cleaning"}.get(service,service)
		# An animal resting area and a staff room have different art.
		var index:=preload("res://ParkArchitecture.gd").LABELS.keys().find(service)
		if index>=0 and key!="facility:rest":
			var tile:=AtlasTexture.new()
			tile.atlas=load("res://art/station_atlas.png")
			tile.region=Rect2((index%4)*128,(index>>2)*128,128,128)
			tile.filter_clip=true
			cache[key]=tile
			return tile
		var external:=preload("res://ParkFormalArt.gd").thumbnail(service)
		if external!=null:
			cache[key]=external
			return external
	if key in ["check","cancel"]:
		return preload("res://ParkTheme.gd").tex("icon_checkmark" if key=="check" else "icon_cross")
	if key in ["alert","warning","crisis"]:
		return preload("res://ParkTheme.gd").tex("minimap_icon_exclamation_yellow")
	var art:String=ICONS.get(key,ICONS.settings)
	if key.begins_with("service:"):art=service_art(key.trim_prefix("service:"))
	if key.begins_with("facility:"):art=facility_art(key.trim_prefix("facility:"))
	if key.begins_with("prop:"):
		var kind:=key.trim_prefix("prop:")
		art=prop_art(kind)
	var tex:=glyph(art)
	cache[key]=tex
	return tex

func prop_art(k:String)->String:
	# Original pictograms; the single shared render viewport replaces these with
	# actual models on a renderer, never a separate live viewport per card.
	match k:
		"ball":return "<circle cx='32' cy='32' r='24' fill='#cd8750'/><path d='M9 32H55M32 8V56' stroke='#efd4a1' stroke-width='4'/>"
		"log":return "<path d='M12 43L53 22' stroke='#805d3d' stroke-width='22' stroke-linecap='round'/><circle cx='12' cy='43' r='11' fill='#c3a77b'/>"
		"feeder":return "<path d='M32 55V8M11 8H53' stroke='#826344' stroke-width='6'/><g fill='#7da95d'><ellipse cx='17' cy='21' rx='8' ry='13'/><ellipse cx='32' cy='24' rx='8' ry='14'/><ellipse cx='47' cy='20' rx='8' ry='12'/></g>"
		"tree","oak":
			return "<path d='M32 59V28' stroke='#866341' stroke-width='8'/><g fill='#84ad74'><ellipse cx='32' cy='22' rx='%d' ry='%d'/><circle cx='15' cy='29' r='13'/><circle cx='49' cy='28' r='13'/></g>"%[19 if k=="oak" else 13,19 if k=="oak" else 15]
		"grass_tuft":return "<path d='M32 57Q10 17 6 21Q25 39 32 57Q29 8 36 6L35 57Q51 19 60 25L35 57' fill='#9db86d'/>"
		"bush":return "<g fill='#80a86d'><circle cx='16' cy='40' r='14'/><circle cx='32' cy='31' r='20'/><circle cx='48' cy='40' r='14'/></g>"
		"flowers":return "<path d='M12 58V29M32 58V17M51 58V32' stroke='#81ae6d' stroke-width='4'/><g fill='#efc28f'><circle cx='12' cy='24' r='9'/><circle cx='32' cy='12' r='9'/><circle cx='51' cy='27' r='9'/></g><g fill='#d88c7c'><circle cx='12' cy='24' r='4'/><circle cx='32' cy='12' r='4'/><circle cx='51' cy='27' r='4'/></g>"
		"pine":return "<path d='M32 61V39' stroke='#a17f53' stroke-width='7'/><path d='M32 4L15 29H49ZM32 17L8 43H56ZM32 29L4 54H60Z' fill='#638e72'/>"
		"palm":return "<path d='M27 58Q34 34 32 14' stroke='#b08b55' stroke-width='8'/><path d='M32 14Q8 1 2 23Q19 12 32 14Q49 0 62 23Q43 11 32 14Q6 24 12 42Q22 23 32 14Q58 24 54 43Q44 24 32 14' fill='#81ad71'/>"
		"bamboo":return "<path d='M15 60V10M31 60V3M47 60V17' stroke='#99b96c' stroke-width='7'/><path d='M12 20H19M12 37H19M28 15H35M28 35H35M44 29H51M44 46H51' stroke='#587f55' stroke-width='2'/><path d='M17 24L3 9 5 26ZM33 31L55 13 50 31ZM45 44L60 32 61 45Z' fill='#81ae6d'/>"
		"fern":return "<path d='M32 59V7M32 51Q11 45 6 33M32 39Q11 25 9 17M32 30Q48 22 55 9M32 49Q54 43 60 28' stroke='#85ae71' stroke-width='5' fill='none'/><path d='M9 24L23 29M13 36L27 43M51 18L38 24M55 38L41 44' stroke='#a6c17c' stroke-width='8'/>"
		"cactus":return "<path d='M23 58V12Q23 4 32 4Q41 4 41 12V29H48V20Q48 12 55 12Q62 12 62 20V36Q62 44 41 44V58ZM23 36H13Q4 36 4 27V16H13V25H23' fill='#76ad83'/>"
		"reeds":return "<path d='M12 59V12M26 59V22M39 59V8M53 59V27' stroke='#86ab64' stroke-width='4'/><path d='M12 12V4M26 22V14M39 8V1M53 27V19' stroke='#ae8356' stroke-width='8' stroke-linecap='round'/>"
		"rock","rockery","pebbles","boulder","pillar":
			var art:=""
			if k=="pillar":return "<path d='M19 58L16 12 25 4 44 11 48 58Z' fill='#9b9e92'/><path d='M25 4L31 58H19L16 12Z' fill='#778a81'/>"
			var count:int={"rock":2,"rockery":4,"pebbles":6,"boulder":1}[k]
			for i in count:
				var x:=5+(i*19)%40
				var y:=52-i%3*10
				var w:=42 if count==1 else 20 if count<4 else 13
				art+="<path d='M%d %dL%d %dL%d %dL%d %dZ' fill='#%s'/>"%[x,y,x+4,y-w/2,x+w-4,y-w/3,x+w,y,["a2a59a","808f84","b9b2a0"][i%3]]
			return art
		"cave":return "<path d='M3 57L8 29 23 9H43L58 33 62 57Z' fill='#9da197'/><path d='M19 57V39Q32 19 45 39V57' fill='#34433e'/>"
		"eucalyptus":return "<path d='M32 60V16' stroke='#b5a18b' stroke-width='8'/><g fill='#799966'><ellipse cx='20' cy='18' rx='13' ry='9'/><ellipse cx='43' cy='12' rx='15' ry='9'/><ellipse cx='38' cy='30' rx='16' ry='8'/></g>"
		"climb_trunk":return "<path d='M32 60V5M19 25H45M19 40H45M19 53H45' stroke='#947656' stroke-width='7'/>"
		"arboreal_frame":return "<path d='M8 58V8H57V58M8 20H57M8 33H57M8 46H57' stroke='#ac8865' stroke-width='5' fill='none'/>"
		"high_platform":return "<path d='M10 60V30M54 60V30M5 29H59M8 13H56L45 4H19Z' stroke='#a28563' stroke-width='5' fill='#647954'/>"
		"rope_high":return "<path d='M9 56V9M55 56V9M9 15Q32 39 55 15' stroke='#bf966c' stroke-width='6' fill='none'/>"
		"tree_bridge":return "<path d='M6 57V12M58 57V12M6 31Q32 43 58 31M6 16Q32 28 58 16' stroke='#a28563' stroke-width='6' fill='none'/>"
		"climb_tower":return "<path d='M14 60V7M50 60V7M8 11H56M8 30H56M8 49H56' stroke='#a28563' stroke-width='6' fill='none'/>"
		"hanging_feeder":return "<path d='M32 5V18M7 18H57M15 24L20 52H44L49 24Z' fill='#92ad72' stroke='#a28563' stroke-width='5'/>"
		"primate_nest":return "<path d='M12 59V29M52 59V29M10 29Q32 57 54 29' stroke='#ab9368' stroke-width='8' fill='none'/><ellipse cx='32' cy='27' rx='20' ry='9' fill='#d3c39c'/>"
		"puzzle_feeder":return "<rect x='6' y='18' width='52' height='34' rx='4' fill='#997449'/><g fill='#ddbd70'><circle cx='18' cy='35' r='6'/><circle cx='32' cy='35' r='6'/><circle cx='46' cy='35' r='6'/></g>"
		"climate_heater":return "<rect x='10' y='14' width='44' height='42' rx='5' fill='#ae7657'/><path d='M20 23V48M32 23V48M44 23V48' stroke='#f3c27d' stroke-width='5'/>"
		"climate_cooler":return "<rect x='9' y='14' width='46' height='42' rx='5' fill='#6d9dab'/><path d='M32 22V48M19 35H45M23 26L41 44M41 26L23 44' stroke='#dae9e7' stroke-width='3'/>"
		"rain_shelter":return "<path d='M6 28L16 10H48L58 28ZM14 29V55M50 29V55' fill='#689b8a' stroke='#759d91' stroke-width='5'/><path d='M4 8L1 15M58 5L54 13' stroke='#97c8d7' stroke-width='3'/>"
		"climate_rest":return "<path d='M7 29L32 8L57 29V56H7Z' fill='#b58b66'/><rect x='18' y='30' width='28' height='26' fill='#725c47'/><rect x='21' y='44' width='22' height='8' fill='#edcc94'/>"
		"climate_lamp":return "<path d='M32 58V20M21 58H43' stroke='#76928a' stroke-width='6'/><rect x='18' y='8' width='28' height='18' fill='#edcf7d'/><path d='M12 8H52' stroke='#527267' stroke-width='5'/>"
		"cool_zone":return "<path d='M8 25H56L48 12H16ZM13 25V54M51 25V54M8 54H56' stroke='#78a8c4' stroke-width='6' fill='#a7d1df'/><path d='M32 29V48M23 39H41' stroke='#e9f8ff' stroke-width='3'/>"
		"warm_zone":return "<path d='M8 25H56L48 12H16ZM13 25V54M51 25V54M8 54H56' stroke='#b77c58' stroke-width='6' fill='#e5a46f'/><path d='M25 48Q18 41 25 32M39 48Q32 41 39 32' stroke='#fff0bd' stroke-width='3' fill='none'/>"
		"leaf_rack":return "<path d='M32 60V30M5 30H59' stroke='#a28563' stroke-width='7'/><g fill='#86aa6e'><ellipse cx='16' cy='17' rx='10' ry='12'/><ellipse cx='34' cy='14' rx='10' ry='10'/><ellipse cx='50' cy='18' rx='9' ry='12'/></g>"
		"wallow":return "<rect x='3' y='16' width='58' height='36' rx='5' fill='#5d8582'/><path d='M8 28Q20 20 32 28T56 28M8 40Q20 32 32 40T56 40' stroke='#b0e6e4' stroke-width='3' fill='none'/>"
		"pond","lily_pool","spring","fountain":
			var art:="<ellipse cx='32' cy='43' rx='29' ry='16' fill='#a7aa83'/><ellipse cx='32' cy='42' rx='25' ry='12' fill='#5aa9b7'/>"
			match k:
				"lily_pool":art+="<g fill='#7eaa67'><ellipse cx='18' cy='42' rx='8' ry='4'/><ellipse cx='41' cy='36' rx='8' ry='4'/><ellipse cx='49' cy='46' rx='8' ry='4'/></g><circle cx='41' cy='33' r='4' fill='#e2b9bc'/>"
				"spring":art+="<path d='M5 32L12 12 27 18 31 32Z' fill='#929a91'/><path d='M20 23Q28 16 35 42' stroke='#a4dfdd' stroke-width='4' fill='none'/>"
				"fountain":art+="<path d='M32 42V15M32 17Q12 15 9 36M32 17Q52 15 55 36' stroke='#d4e9dc' stroke-width='4' fill='none'/>"
			return art
		"shelter","canopy","indoor":return "<path d='M5 30L32 10 59 30Z' fill='#c1a578'/><path d='M13 30V58M51 30V58' stroke='#a68159' stroke-width='7'/>"+("<path d='M17 33H47V58H17Z' fill='#899f8b'/>" if k=="indoor" else "<path d='M5 29H59' stroke='#7da98b' stroke-width='7'/>" if k=="canopy" else "")
		"seat":return "<path d='M8 29H56V37H8ZM8 41H56V48H8ZM13 48V57M51 48V57' stroke='#ad8a63' stroke-width='6' fill='#bd8955'/>"
		"lamp":return "<path d='M32 60V9H47' stroke='#697969' stroke-width='6' fill='none'/><path d='M39 10H55L59 26H35Z' fill='#f0dfaa'/>"
		"planter":return "<path d='M6 37H58L51 58H13Z' fill='#b48466'/><g fill='#87af76'><circle cx='18' cy='30' r='10'/><circle cx='32' cy='24' r='14'/><circle cx='46' cy='30' r='10'/></g><circle cx='32' cy='21' r='5' fill='#eccb8c'/>"
		"sign":return "<path d='M32 59V8' stroke='#95734a' stroke-width='7'/><path d='M7 15H49L59 24 49 33H7Z' fill='#d3b57a'/><path d='M17 24H42' stroke='#806844' stroke-width='4'/>"
		"flag":return "<path d='M15 60V5' stroke='#d9c6a0' stroke-width='4'/><path d='M17 7Q39 4 57 12V35Q39 25 17 30Z' fill='#cb956c'/>"
		"statue":return "<path d='M8 53H56V60H8Z' fill='#b4b6aa'/><path d='M24 52L20 34 26 19 38 14 47 23 41 40 43 52Z' fill='#9ba7a1'/><circle cx='37' cy='12' r='7' fill='#bfc3b1'/>"
		"arch":return "<path d='M8 58V26Q32 0 56 26V58H45V28Q32 13 19 28V58Z' fill='#b8a280'/>"
		"lantern":return "<path d='M32 8V2M14 16L32 8 50 16V49L32 57 14 49Z' fill='#6b8176'/><rect x='21' y='20' width='22' height='26' fill='#e8d3a0'/>"
		"urn":return "<path d='M20 5H44V14H40Q56 35 42 57H22Q8 35 24 14H20Z' fill='#bb8e6a'/><path d='M18 34H46' stroke='#e1c59b' stroke-width='4'/>"
		"fallen_tree":return "<path d='M5 47L56 29M28 41L19 14M43 35L52 12' stroke='#a38159' stroke-width='9' stroke-linecap='round'/><circle cx='5' cy='47' r='6' fill='#cbb18a'/>"
		"climber":return "<path d='M8 58V10M55 58V10M8 15H55M8 28H55M8 41H55M19 58L47 10' stroke='#a98760' stroke-width='5' fill='none'/>"
		"stumps":return "<g fill='#9d7956'><rect x='8' y='35' width='15' height='23'/><rect x='25' y='16' width='15' height='42'/><rect x='43' y='29' width='15' height='29'/></g><g fill='#ceb58a'><ellipse cx='15' cy='35' rx='8' ry='4'/><ellipse cx='32' cy='16' rx='8' ry='4'/><ellipse cx='50' cy='29' rx='8' ry='4'/></g>"
		"puzzle":return "<path d='M10 20L33 9 55 20V48L33 59 10 48Z' fill='#ba976e'/><path d='M10 20L33 31 55 20M33 31V58' stroke='#785f45' stroke-width='3' fill='none'/><circle cx='21' cy='35' r='6' fill='#534a40'/><circle cx='43' cy='39' r='6' fill='#534a40'/>"
		"meat_rack":return "<path d='M10 58V12H54V58M10 20H54' stroke='#9c7957' stroke-width='6' fill='none'/><g fill='#d69988'><ellipse cx='22' cy='29' rx='8' ry='11'/><ellipse cx='43' cy='35' rx='8' ry='12'/></g>"
		"hanging":return "<path d='M32 3V22' stroke='#d0bb91' stroke-width='4'/><circle cx='32' cy='40' r='18' fill='#c69f6e'/><circle cx='32' cy='40' r='7' fill='#536a5e'/>"
		"scratch":return "<path d='M12 54H52V60H12ZM25 5H39V55H25Z' fill='#9b7654'/><path d='M25 15L39 21M25 26L39 32M25 37L39 43' stroke='#d1b68a' stroke-width='3'/>"
		"nest":return "<path d='M32 58V39M8 37Q32 59 56 37L49 26H15Z' fill='#ad8b62'/><ellipse cx='32' cy='28' rx='24' ry='9' fill='#c5ad79'/><ellipse cx='27' cy='26' rx='7' ry='10' fill='#e5dac0'/><ellipse cx='41' cy='29' rx='6' ry='9' fill='#e0ccaa'/>"
		"sandpit":return "<path d='M5 23H59L53 55H11Z' fill='#ac8961'/><path d='M10 24H54L48 48H16Z' fill='#d9c89b'/><path d='M20 37Q31 29 42 37' stroke='#bcaa7e' stroke-width='3' fill='none'/>"
		"tunnel":return "<path d='M8 56V30Q8 9 32 9Q56 9 56 30V56Z' fill='#a98964'/><path d='M18 56V32Q18 19 32 19Q46 19 46 32V56Z' fill='#3f584d'/>"
	return ICONS.settings

static func row_scroll(parent:Control,row:Control, minimum:=48)->ScrollContainer:
	var s:=ScrollContainer.new()
	s.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	s.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
	s.scroll_deadzone=10
	s.custom_minimum_size.y=minimum
	parent.add_child(s)
	s.add_child(row)
	return s

func setup(panel:PanelContainer,box:VBoxContainer,tools:HBoxContainer,items:ScrollContainer):
	bottom=panel
	body=box
	tools_row=tools
	scroll=items
	# Time/overview remain directly reachable; rare controls are in a separate row.
	settings_row=drawer
	var settings_scroll:=ScrollContainer.new()
	settings_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	settings_scroll.scroll_deadzone=10
	settings_scroll.add_child(settings_row)
	settings_row.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	body.add_child(settings_scroll)
	body.move_child(settings_scroll,1)
	park.crisis_button.icon=preload("res://ParkTheme.gd").tex("minimap_icon_exclamation_yellow")
	park.crisis_button.add_theme_constant_override("icon_max_width",18)
	for b in [park.shadow_button,park.view_button,park.crisis_button,park.art_button,park.audio_button,park.guide.dino_button]:
		b.reparent(settings_row)
	settings_scroll.hide()
	settings_row.set_meta("holder",settings_scroll)
	var setting:=Button.new()
	setting_button=setting
	setting.text="設定"
	setting.icon=icon("settings")
	setting.add_theme_constant_override("icon_max_width",20)
	setting.custom_minimum_size=Vector2(78,44)
	tools.add_child(setting)
	setting.pressed.connect(func():show_tools(not settings_open))
	body.add_child(sections)
	body.move_child(sections,0)
	sections.hide()
	for caption in ["園區","建造","速度","設定"]:
		var tab:=Button.new()
		tab.text=caption
		tab.toggle_mode=true
		tab.custom_minimum_size.y=44
		tab.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		tab.pressed.connect(select_section.bind(sections.get_child_count()))
		sections.add_child(tab)
	zoom_button=Button.new()
	zoom_button.text="介面 標準"
	settings_row.add_child(zoom_button)
	var version:=Label.new()
	version.text="版本 "+park.GAME_VERSION
	settings_row.add_child(version)
	var render_stats:=Button.new()
	render_stats.text="FPS／渲染"
	render_stats.custom_minimum_size=Vector2(105,44)
	settings_row.add_child(render_stats)
	render_stats.pressed.connect(func():park.debug_stats.visible=not park.debug_stats.visible;park.refresh();resize())
	if park.entrance.start==park.entrance.LEGACY:
		var migrate:=Button.new()
		migrate.text="遷移入口"
		migrate.custom_minimum_size=Vector2(100,44)
		settings_row.add_child(migrate)
		migrate.pressed.connect(park.retry_entrance)
	zoom_button.pressed.connect(func():set_scale((scale_level+1)%3))
	categories=GridContainer.new()
	categories.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	# Keep supplies beside the category rail. Catalogs reclaim the full width.
	build_tabs.columns=6
	build_tabs.visible=false
	body.add_child(build_tabs)
	for pair in [["步道","path"],["圍欄","fence"],["大門","gate"],["拆除","remove"],["更多","more"],["返回","exit"]]:
		var tab:=Button.new()
		tab.text=pair[0]
		tab.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		tab.custom_minimum_size=Vector2(44,44)
		tab.pressed.connect(select_build_tab.bind(pair[1]))
		tab_buttons[pair[1]]=tab
		build_tabs.add_child(tab)
	observation=GridContainer.new()
	observation.columns=5
	body.add_child(observation)
	for item in [["重置",park.reset_observation],["切換",park.next_subject],["個體",park.inspect_subject],["百科",func():park.guide.open_encyclopedia(park.population.records[park.subject].species,park.subject)],["全園",park.toggle_view]]:
		var action:=Button.new()
		action.text=item[0]
		action.custom_minimum_size=Vector2(44,44)
		action.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		action.add_theme_font_size_override("font_size",15)
		action.pressed.connect(item[1])
		observation.add_child(action)
	observation.hide()
	rail=BoxContainer.new()
	body.add_child(rail)
	var choices:=HBoxContainer.new()
	choices.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	rail.add_child(choices)
	cat_scroll=row_scroll(choices,categories,44)
	category_back=Button.new()
	category_back.text="返回"
	category_back.hide()
	category_back.pressed.connect(func():category="";park.draw_buttons();sync())
	choices.add_child(category_back)
	cat_scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.reparent(rail)
	scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	for pair in [["建造","build"],["動物","animal"],["員工","staff"],["經營","manage"],["百科","book"]]:
		var b:=Button.new()
		b.text=pair[0]
		b.icon=icon(pair[1])
		b.custom_minimum_size=Vector2(96,48)
		b.icon_alignment=HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_constant_override("icon_max_width",25)
		categories.add_child(b)
		category_buttons[pair[1]]=b
		b.pressed.connect(open_category.bind("projects" if pair[1]=="build" else pair[1]))
	fold_button=Button.new()
	fold_button.text="收合"
	fold_button.custom_minimum_size=Vector2(64,48)
	tools.add_child(fold_button)
	fold_button.pressed.connect(func():collapsed=not collapsed; sync())
	# Place speed and fold before low-frequency entrances.
	tools.move_child(fold_button,4)
	tools.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	tools.alignment=BoxContainer.ALIGNMENT_CENTER
	tools.add_child(pause_key)
	tools.add_child(pace_key)
	pause_key.pressed.connect(func():park.set_speed(resume_speed if park.clock.speed==0 else 0))
	pace_key.pressed.connect(func():park.set_speed(park.clock.speed%3+1))
	pace_key.tooltip_text="切換速度"
	tools.move_child(pause_key,0)
	tools.move_child(pace_key,1)
	for b in tools.get_children():
		if b in park.speed_buttons:
			b.reparent(settings_row)
		elif b in [pause_key,pace_key,setting]:
			continue
		elif b.text in ["全園","旋轉"]:
			b.icon=icon("map" if b.text=="全園" else "rotate")
		else:
			b.reparent(settings_row)
	for b in tools.get_children():
		b.custom_minimum_size=Vector2(48,44)
		b.add_theme_constant_override("icon_max_width",22)
		b.add_theme_font_size_override("font_size",15)
		b.expand_icon=true
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	for b in settings_row.get_children():
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		if b is Button:
			b.custom_minimum_size=Vector2(48,44)
			b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			b.add_theme_font_size_override("font_size",14)
	tools.move_child(setting,tools.get_child_count()-1)
	var holder:=tools.get_parent() as ScrollContainer
	holder.reparent(hud_header)
	holder.custom_minimum_size=Vector2(244,44)
	for control:Button in tools.get_children():
		if control!=pace_key:
			control.tooltip_text=control.text
			control.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
			control.text=""
		control.custom_minimum_size=Vector2(44,44)
		control.add_theme_stylebox_override("normal",preload("res://ParkTheme.gd").surface("294f44","ffffff00",22,4,3))
	drawer.child_entered_tree.connect(func(b):format_tool.call_deferred(b))
	for b in drawer.get_children():format_tool(b)
	sync_clock()
	if OS.has_feature("web"):
		var dpr:Variant=JavaScriptBridge.eval("(function(){let c=document.querySelector('canvas');return c && c.getBoundingClientRect().width>0 ? Math.max(1,c.width/c.getBoundingClientRect().width) : 1})()")
		if dpr is float or dpr is int:
			get_window().content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
			get_window().content_scale_size=Vector2i.ZERO
			get_window().content_scale_factor=float(dpr)
		var inset:Variant=JavaScriptBridge.eval("(function(){let e=document.createElement('div');e.style.cssText='position:fixed;visibility:hidden;padding:env(safe-area-inset-top) env(safe-area-inset-right) env(safe-area-inset-bottom) env(safe-area-inset-left)';document.body.appendChild(e);let s=getComputedStyle(e),a=[s.paddingLeft,s.paddingTop,s.paddingRight,s.paddingBottom].map(parseFloat);e.remove();return JSON.stringify(a)})()")
		var parsed:Variant=JSON.parse_string(str(inset))
		if parsed is Array and parsed.size()==4:safe=Vector4(parsed[0],parsed[1],parsed[2],parsed[3])
	get_viewport().size_changed.connect(resize)
	park.ui.get_child(0).resized.connect(func():settle.call_deferred())
	var prefs:=ConfigFile.new()
	if prefs.load("user://park-ui.cfg")==OK:
		set_scale(clampi(int(prefs.get_value("ui","scale",0)),0,2))
	else:resize()

func select_build_tab(key:String):
	scroll.scroll_horizontal=0
	scroll.scroll_vertical=0
	if key=="exit":
		build_more=false
		park.exit_construction()
	elif key==park.build_mode:
		build_more=false
		sync()
	elif key=="more":
		build_more=not build_more
		sync()
	else:
		build_more=false
		park.select_build_mode(key)

func open_category(key:String):
	settings_open=false
	settings_row.get_parent().hide()
	if active_mode() and category!=key:
		if park.habitat_art.active:park.habitat_art.close()
		if park.crisis.active:park.crisis.close()
		if park.market.active:park.market.close()
		if park.research.active:park.research.close()
		if park.guest_mode:park.exit_guests()
		if park.staff_mode:park.exit_staff()
		if park.habitat_mode:park.exit_habitat()
		if park.account:park.show_book()
		if not park.build_mode.is_empty():park.exit_construction()
	category=key
	collapsed=false
	if key=="book":
		category=""
		if park.selected>=0:park.guide.open_encyclopedia(park.population.records[park.selected].species,park.selected)
		else:park.guide.open_encyclopedia()
		sync()
		return
	match key:
		"build":
			if park.build_mode.is_empty():park.enter_construction()
		"habitat":
			if not park.habitat_mode:park.enter_habitat()
		"scenery":
			if not park.habitat_art.active:park.habitat_art.open()
		"guest":
			if not park.guest_mode:park.enter_guests()
		"staff":
			if not park.staff_mode:park.enter_staff()
		_:park.draw_buttons()
	sync()

func active_mode()->bool:
	return park.habitat_art.active or park.crisis.active or park.market.active or park.research.active or park.guest_mode or park.staff_mode or park.habitat_mode or park.account or not park.build_mode.is_empty()

func tool_section(b:Control)->int:
	if not b is Button:return 3
	if b in park.speed_buttons or b==fold_button:return 2
	if b in [zoom_button,park.audio_button,park.shadow_button]:return 3
	if b.text in ["建造工具箱","自由建造","土地／園區","遷移入口","造景","交通運輸"]:return 1
	if b.text.contains("畫質") or b.text in ["效能優先","效能測試","FPS／渲染","主選單"]:return 3
	return 0

func select_section(index:int):
	section=index
	for tab in sections.get_children():tab.set_pressed_no_signal(tab.get_index()==index)
	for b in drawer.get_children():
		if b!=park.guide.locate_button:b.visible=tool_section(b)==index
	drawer.get_parent().scroll_vertical=0
	resize()

func show_tools(opened:bool):
	settings_open=opened
	sections.visible=opened
	drawer.get_parent().visible=opened
	rail.visible=not opened
	if opened:select_section(0)
	sync()

func close_tools():
	if settings_open and is_inside_tree():show_tools(false)

func format_tool(b:Control):
	if b is Button:
		if not b.pressed.is_connected(close_tools) and b not in [zoom_button,park.audio_button,park.shadow_button]:
			b.pressed.connect(close_tools,CONNECT_DEFERRED)
		b.add_theme_constant_override("icon_max_width",19)
		b.custom_minimum_size=Vector2(44,44)
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size",14)

func sync_clock():
	var paused:bool=park.clock.speed==0
	if not paused:resume_speed=park.clock.speed
	pause_key.icon=icon("play" if paused else "pause")
	pause_key.tooltip_text="繼續" if paused else "暫停"
	pace_key.text=str(resume_speed)+"x"

func resize():
	if bottom==null:return
	var extent:=get_viewport().get_visible_rect().size
	drawer.columns=3 if extent.x<600 else 5
	drawer.get_parent().custom_minimum_size.y=minf(198 if extent.x<600 else 100,ceilf(float(drawer.get_children().filter(func(b):return b.visible).size())/drawer.columns)*50.)
	setting_button.icon=icon("cancel" if settings_open else "settings")
	var idle:=not active_mode() and category==""
	park.buttons.columns=99 if idle else 2 if extent.x<600 and scale_level<2 else 1 if extent.x<600 else 99
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED if extent.x<600 and not idle else ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO if extent.x<600 and not idle else ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal=Control.SIZE_FILL if idle else Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size.x=minf(extent.x*.29,140) if idle else 0.0
	portrait=extent.x<extent.y
	last_size=extent
	var unit:=float([1.0,1.15,1.3][scale_level])
	if is_instance_valid(park.guide.help_panel):
		park.guide.adapt(extent)
		park.guide.help_panel.offset_left=-minf(240,extent.x/2-6)
		park.guide.help_panel.offset_right=minf(240,extent.x/2-6)
		park.guide.help_panel.offset_top=-minf(120,extent.y/2-6)
		park.guide.help_panel.offset_bottom=minf(120,extent.y/2-6)
	if is_instance_valid(park.market.panel):park.market.adapt(extent)
	if is_instance_valid(park.research.panel):park.research.adapt(extent)
	# A fixed grid leaves every category visible on narrow screens, even when
	# supplies take the right edge. Keep one row for low landscape viewports.
	var stacked:=portrait and extent.x<600
	single_line=stacked and extent.x-safe.x-safe.z>=390 and scale_level==0 and park.site>=0
	categories.add_theme_constant_override("h_separation",1 if single_line else 4)
	if single_line and idle:scroll.custom_minimum_size.x=44
	if stacked and idle and park.site<0:park.buttons.columns=1
	var reading:bool=(park.market.active and park.market.panel.visible) or (park.research.active and park.research.panel.visible)
	tools_row.get_parent().visible=not reading
	hud_header.vertical=stacked or not reading and (extent.x<810 or scale_level>0 and extent.x<950)
	rail.vertical=stacked and category in ["animal","manage","projects"] and not active_mode()
	category_back.visible=category in ["animal","manage","projects"] and not active_mode() and not collapsed
	category_back.custom_minimum_size=Vector2(52 if not stacked else 44 if single_line else minf(extent.x*.29,140),ceilf(52*unit))
	category_back.add_theme_font_size_override("font_size",14 if single_line else 16)
	category_back.size_flags_vertical=Control.SIZE_SHRINK_BEGIN
	cat_scroll.get_parent().visible=cat_scroll.visible
	park.buttons.size_flags_horizontal=Control.SIZE_EXPAND_FILL if rail.vertical or (stacked and not idle) else Control.SIZE_SHRINK_BEGIN
	var usable_width:=extent.x-safe.x-safe.z-26
	# Keep each landscape destination at the same x while the right pane changes.
	var choices:Control=cat_scroll.get_parent()
	choices.size_flags_horizontal=Control.SIZE_EXPAND_FILL if stacked or idle else Control.SIZE_FILL
	cat_scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL if stacked else Control.SIZE_FILL
	if idle and not stacked and park.site<0:scroll.custom_minimum_size.x=minf(usable_width-400,254) if usable_width>540 else 140
	cat_scroll.custom_minimum_size.x=0 if stacked else minf(usable_width-132,390*unit)
	if not stacked and category_back.visible and usable_width>=792*unit:
		park.buttons.columns=3
	build_tabs.columns=6 if usable_width>=maxf(286,295*unit) else 3
	for tab:Button in tab_buttons.values():
		tab.add_theme_font_size_override("font_size",roundi(14*unit))
	if build_tabs.visible:
		park.buttons.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		scroll.custom_minimum_size.y=ceilf(60*unit)*3+10 if extent.x<600 else ceilf(60*unit)+7
	elif (park.research.active or park.market.active) and extent.x<600:
		# Leave the species list and progress visible above the scrollable actions.
		scroll.custom_minimum_size.y=ceilf(48*unit)*(2 if portrait else 1)+6
		if not portrait:
			park.buttons.columns=99
			scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
			scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	elif rail.vertical:
		park.buttons.columns=2 if extent.x-safe.x-safe.z>=360 or scale_level==0 else 1
		scroll.custom_minimum_size.y=ceilf(48*unit)*3+10
	elif not stacked and category_back.visible and park.buttons.columns==3:
		scroll.custom_minimum_size.y=104*unit
	elif idle:
		scroll.custom_minimum_size.y=54 if single_line else ceilf(52*unit)*2+6 if stacked and park.site<0 else 98 if stacked else 52
	elif panel_state=="placement":
		if not park.build_mode.is_empty() and extent.x<600:
			park.buttons.columns=3
			park.buttons.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		scroll.custom_minimum_size.y=ceilf(48*unit)
	else:
		scroll.custom_minimum_size.y=220 if extent.x<600 else 64
	var reserved:float=category_back.custom_minimum_size.x if category_back.visible or (scroll.visible and idle) else 0.0
	var available:=extent.x-safe.x-safe.z-32.0-reserved
	categories.columns=5 if not stacked or single_line or available>=240*unit else 3 if available>=148*unit else 2
	cat_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED if stacked else ScrollContainer.SCROLL_MODE_AUTO
	for b:Button in category_buttons.values():
		b.custom_minimum_size=Vector2(44,ceilf(52*unit)) if stacked else Vector2(74,48)*unit
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		b.add_theme_stylebox_override("normal",preload("res://ParkTheme.gd").surface("336656" if b==category_buttons.get(category) else "00000000","00000000",11,3,3))
		b.expand_icon=stacked
		b.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER if stacked else HORIZONTAL_ALIGNMENT_LEFT
		b.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP if stacked else VERTICAL_ALIGNMENT_CENTER
		b.add_theme_constant_override("icon_max_width",20 if stacked else 25)
		b.add_theme_font_size_override("font_size",roundi((14 if stacked else 16)*unit))
	for b in park.buttons.get_children():
		style_button(b)
	bottom.offset_left=4+safe.x
	bottom.offset_right=-4-safe.z
	bottom.offset_bottom=-4-safe.w
	var top:Control=park.ui.get_child(0)
	top.offset_left=4+safe.x
	top.offset_right=-4-safe.z
	top.offset_top=4+safe.y
	bottom.offset_top=-bottom.get_combined_minimum_size().y-4-safe.w
	# Full-screen modal safe areas follow the same CSS logical insets as the HUD.
	for owner in [park.management,park.finance,park.progress,park.challenge,park.expansion,park.performance_mode,park.builder]:
		if is_instance_valid(owner) and is_instance_valid(owner.panel):
			owner.panel.offset_left=8+safe.x
			owner.panel.offset_top=8+safe.y
			owner.panel.offset_right=-8-safe.z
			owner.panel.offset_bottom=-8-safe.w
	if is_instance_valid(park.guide.gallery):
		park.guide.gallery.offset_left=8+safe.x
		park.guide.gallery.offset_top=8+safe.y
		park.guide.gallery.offset_right=-8-safe.z
		park.guide.gallery.offset_bottom=-8-safe.w
	# Container minimum sizes may settle one frame later.
	if not resize_queued:
		resize_queued=true
		call_deferred("settle")

func settle():
	resize_queued=false
	if not is_inside_tree() or not park.is_inside_tree():return
	if is_instance_valid(bottom):
		bottom.offset_top=-bottom.get_combined_minimum_size().y-4-safe.w
		bottom.offset_bottom=-4-safe.w
		var top:Control=park.ui.get_child(0)
		park.welfare_panel.offset_top=top.get_global_rect().end.y+4
		# Keep the portrait subject visible below the scrollable welfare rows.
		var available:float=bottom.get_global_rect().position.y-4-park.welfare_panel.offset_top
		park.welfare_panel.offset_bottom=park.welfare_panel.offset_top+clampf(available,54.,206.)
		park.market.fit_between(top.get_global_rect().end.y+4,bottom.get_global_rect().position.y-4)
		park.research.fit_between(top.get_global_rect().end.y+4,bottom.get_global_rect().position.y-4)

func set_scale(value:int):
	scale_level=clampi(value,0,2)
	zoom_button.text="介面 "+["標準","大型","特大型"][scale_level]
	park.ui.theme.default_font_size=[16,18,20][scale_level]
	var prefs:=ConfigFile.new()
	prefs.set_value("ui","scale",scale_level)
	prefs.save("user://park-ui.cfg")
	resize()

func decorate(b:Button,title:String):
	b.set_meta("base_title",title)
	var desc:=""
	var key:=""
	for k in CATALOG.PROPS:
		if title.begins_with(CATALOG.PROPS[k][0]+" −") and park.habitat_art.active:
			key="prop:"+k
			desc=PROP_DESC.get(k,{"eucalyptus":"樹棲遮蔭與休息","climb_trunk":"沿樹幹攀爬","arboreal_frame":"動物攀爬活動","high_platform":"高處休息","leaf_rack":"存放專用桉葉"}.get(k,""))
			queue_preview(k,b)
			break
	if key.is_empty():
		for pair in [["近側食槽","habitat","存放水豚飼料"],["遠側食槽","habitat","存放水豚飼料"],["大食槽","habitat","存放動物飼料"],["水槽","water","提供動物飲水"],["大水槽","water","較大飲水容量"],["休息區","rest","恢復動物體力"],["補料","habitat","補充飼料"],["步道","road","連接公共路網"],["圍欄","fence","封閉棲地"],["大門","gate","員工出入口"],["餐飲","guest","供應遊客餐點"],["飲料","water","供應遊客飲料"],["廁所","guest","滿足如廁需求"],["座椅","rest","供遊客休息"],["垃圾桶","bin","收集遊客垃圾"],["大型餐廳","guest","提供餐飲服務"],["紀念品店","guest","販售紀念品"],["休憩亭","rest","供遊客休憩"],["動物解說站","guest","提供教育活動"],["觀景台","guest","觀賞棲地"],["備料室","staff","員工補料"],["休息室","rest","員工恢復體力"],["維修站","staff","設備維護"],["清潔站","staff","清潔用品"],["確認","check",""],["取消","cancel",""],["旋轉","rotate",""],["自由建造","build",""],["市場","animal",""],["研究","manage",""],["帳本","manage",""],["財務管理","manage",""],["棲地","habitat",""],["員工","staff",""],["遊客","guest",""],["動物","animal",""]]:
			if title.begins_with(pair[0]):
				key=pair[1]
				desc=pair[2] if title.contains("−") or title in ["近側食槽","遠側食槽","步道","圍欄","大門"] else ""
				break
	for pair in [["大食槽","large_food"],["近側食槽","near_food"],["遠側食槽","far_food"],["水槽","water"],["大水槽","large_water"],["休息區","rest"],["備料室","prep"],["休息室","staff_rest"],["維修站","repair"],["清潔站","clean"]]:
		if title.begins_with(pair[0]):key="facility:"+pair[1];break
	if park.guest_mode and title.contains("−"):
		for service in park.guests.LABEL:
			if title.begins_with(park.guests.LABEL[service]+" −"):
				key="service:"+service
				if park.guests.SERVICE_CAPACITY.has(service):desc+="｜%d人"%park.guests.SERVICE_CAPACITY[service]
				break
	var actions:={"研究":"ledger_conserve","財務管理":"manage","管理中心":"ledger_population","目標":"flag","挑戰模式":"flag","市場":"guest","百科":"book","帳本":"book","近看動物":"animal","回到全園":"map","交通運輸":"road","切換":"rotate","全園":"map","工具":"settings","返回":"cancel","解僱":"cancel"}
	if actions.has(title):key=actions[title]
	if title.begins_with("聘僱"):key="staff"
	if not key.is_empty():
		if not (key.begins_with("prop:") and cache.has("render:"+key.trim_prefix("prop:"))):b.icon=icon(key)
		b.add_theme_constant_override("icon_max_width",32)
	b.set_meta("description",desc)
	if not desc.is_empty():
		b.text=title+"\n"+desc
		b.tooltip_text=desc
	style_button(b)

func style_button(b:Button):
	var unit:=float([1.0,1.15,1.3][scale_level])
	if b.has_meta("building_material"):
		var compact:=last_size.x<600
		b.add_theme_font_size_override("font_size",roundi(13*unit))
		b.add_theme_constant_override("icon_max_width",roundi(31*unit))
		b.custom_minimum_size=Vector2(48 if compact else 131*unit,ceilf(60*unit))
		b.expand_icon=true
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		b.text=str(b.get_meta("base_title"))+"\n"+str(b.get_meta("description"))
		b.tooltip_text=b.text
		return
	var card:bool=not str(b.get_meta("description","")).is_empty()
	if not active_mode() and category=="":
		var narrow:=portrait and last_size.x<600
		b.custom_minimum_size=Vector2(scroll.custom_minimum_size.x,ceilf(52*unit)) if narrow else Vector2(106,44)*unit
		b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART if narrow else TextServer.AUTOWRAP_OFF
		b.expand_icon=narrow
		b.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER if narrow else HORIZONTAL_ALIGNMENT_LEFT
		b.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP if narrow else VERTICAL_ALIGNMENT_CENTER
		b.text=b.get_meta("base_title",b.text)
		if b.text.begins_with("補料"):b.icon=icon("habitat")
		if single_line and b.text.begins_with("補料"):
			b.tooltip_text=b.text
			b.text=b.text.replace(" ","\n")
			b.icon=null
			b.add_theme_stylebox_override("normal",preload("res://ParkTheme.gd").surface("376655","7fb085",12,2,2))
		b.add_theme_constant_override("icon_max_width",20)
		b.add_theme_font_size_override("font_size",roundi(14*unit))
		return
	b.expand_icon=false
	b.autowrap_mode=TextServer.AUTOWRAP_OFF
	b.custom_minimum_size=Vector2(150 if card else 66,(100 if portrait else 68) if card else 48)*unit
	if portrait:
		b.custom_minimum_size.x=minf(b.custom_minimum_size.x,(last_size.x-45)/float(park.buttons.columns))
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size",roundi((14 if card else 16)*unit))
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL if portrait else Control.SIZE_SHRINK_CENTER
	if not portrait and category_back.visible and park.buttons.columns==3:
		b.add_theme_font_size_override("font_size",14)
		b.custom_minimum_size.x=102
		b.expand_icon=true
		b.add_theme_constant_override("icon_max_width",18)
	if rail.vertical and not card:
		b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size.x=72
	if card:
		b.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER if portrait else HORIZONTAL_ALIGNMENT_LEFT
		b.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP if portrait else VERTICAL_ALIGNMENT_CENTER
	if card:
		var title:String=b.get_meta("base_title",b.text)
		var desc:String=b.get_meta("description","")
		var reason:=""
		if b.disabled:
			reason="已選取" if park.guest_mode or not park.build_mode.is_empty() else "條件未滿足"
		if portrait and desc.length()>9:desc=desc.substr(0,9)+"\n"+desc.substr(9)
		b.text=title+("\n"+reason+("\n" if portrait else "｜")+desc if not reason.is_empty() else "\n"+desc)
		b.tooltip_text=desc+("｜"+reason if not reason.is_empty() else "")

func sync_view():
	if observation==null:return
	observation.visible=park.watching and not active_mode() and not settings_open
	rail.visible=not settings_open and not observation.visible

func sync():
	if bottom==null:return
	sync_view()
	var active:=active_mode()
	if not active and category not in ["animal","manage","projects"]:category=""
	for key in category_buttons:category_buttons[key].modulate=Color("efd58b") if category==key or key=="build" and category=="projects" else Color.WHITE
	var placement:bool=(park.habitat_mode and park.facility_mode and not park.pending_facility.is_empty()) or (park.habitat_art.active and not park.habitat_art.pending.is_empty()) or (not park.build_mode.is_empty() and (park.build_anchored or not park.build_plan.is_empty())) or (park.guest_mode and not park.guest_build.is_empty())
	panel_state="collapsed" if collapsed else "placement" if placement else "expanded"
	cat_scroll.visible=collapsed or not active
	var building:bool=not park.build_mode.is_empty() and not park.habitat_art.active and not park.market.active and not park.crisis.active
	if not building or placement:build_more=false
	build_tabs.visible=building and not collapsed and not placement and not settings_open
	for id in tab_buttons:
		var current:bool=building and id==("more" if build_more else park.build_mode)
		tab_buttons[id].modulate=Color("ffda8a") if current else Color.WHITE
		if id=="more":tab_buttons[id].text="收起" if build_more else "更多"
	scroll.visible=not collapsed and (not building or placement or build_more or park.build_mode in ["path","fence"])
	fold_button.text="展開" if collapsed else "收合"
	for b in park.buttons.get_children():
		style_button(b)
		var title:String=b.get_meta("base_title",b.text)
		b.visible=true
		if placement:
			b.visible=title.begins_with("確認") or title in ["取消","旋轉","返回","查看","拆除"] or title.begins_with("更多")
		if building and not placement:
			b.visible=(title in BUILD_LINKS or b.has_meta("build_option")) if build_more else b.has_meta("building_material")
		if not active and category=="":
			b.visible=title.begins_with("近側食槽") or title.begins_with("遠側食槽") or title.begins_with("補料") or title.begins_with("確認") or title=="取消"
		if not active and category=="projects":
			b.visible=title in ["道路圍欄","棲地","造景","遊客服務","自由建造","交通運輸"]
		elif not active and category=="animal":
			b.visible=title in ["市場","動物","查看個體","獸醫","繁殖","族群","近看動物","回到全園"]
		elif not active and category=="manage":
			b.visible=title in ["帳本","財務管理","研究","管理中心","目標","挑戰模式","園長生涯"]
	# Do not remove or synthesize any legacy gameplay actions.
	resize()

func reveal(caption:String):
	if not park.build_mode.is_empty() and panel_state!="placement":
		var specialist:bool=caption in BUILD_LINKS or caption in ["新建","升級"]
		if specialist or caption in ["步道","圍欄","大門","拆除","返回"]:
			if collapsed or build_more!=specialist:
				build_more=specialist
				collapsed=false
				sync()
	# Existing tutorial locates the same real signal-connected buttons.
	for b in park.buttons.get_children():
		if b is Button and b.text.begins_with(caption) and not b.disabled:
			if collapsed:
				collapsed=false
				sync()
			b.show()
			break
	if caption=="造景" and not park.habitat_art.active:
		category_buttons["build"].show()
		cat_scroll.get_parent().show()
		cat_scroll.show()

func queue_preview(kind:String,b:Button):
	b.set_meta("preview_key",kind)
	if cache.has("render:"+kind):
		b.icon=cache["render:"+kind]
		return
	if DisplayServer.get_name()=="headless":return
	pending[kind]=weakref(b)
	if not busy:
		busy=true
		render_next.call_deferred()

func render_next():
	if pending.is_empty():
		busy=false
		return
	if preview==null:
		preview=SubViewport.new()
		preview.size=Vector2i(96,96)
		preview.own_world_3d=true
		preview.transparent_bg=true
		preview.render_target_update_mode=SubViewport.UPDATE_DISABLED
		add_child(preview)
		root=Node3D.new()
		preview.add_child(root)
		camera=Camera3D.new()
		camera.projection=Camera3D.PROJECTION_ORTHOGONAL
		camera.size=3.1
		preview.add_child(camera)
		camera.position=Vector3(3,2.5,3)
		camera.look_at(Vector3(0,.65,0))
		camera.current=true
		var light:=DirectionalLight3D.new()
		preview.add_child(light)
		light.rotation_degrees=Vector3(-50,-35,0)
		light.light_energy=1.5
	var kind:String=pending.keys()[0]
	for n in root.get_children():n.free()
	if kind.begins_with("fence:"):
		var style:=kind.trim_prefix("fence:")
		preload("res://ParkEnclosure.gd").sample(root,style)
	else:park.habitat_art.model(root,kind,"forest")
	preview.render_target_update_mode=SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	if not is_instance_valid(preview):return
	var img:=preview.get_texture().get_image()
	if img!=null and not img.is_empty():
		var tex:=ImageTexture.create_from_image(img)
		cache["render:"+kind]=tex
		var b=pending[kind].get_ref()
		if is_instance_valid(b):b.icon=tex
	pending.erase(kind)
	render_next.call_deferred()

func style_card(b:Button,mode:String,key:String):
	var meta:Array=(CATALOG.ROADS if mode=="path" else CATALOG.FENCES)[key]
	b.set_meta("building_material",key)
	var selected:=StyleBoxFlat.new()
	selected.bg_color=Color("21594e")
	selected.border_color=Color("e2bf76")
	selected.set_border_width_all(2)
	selected.set_corner_radius_all(9)
	b.add_theme_stylebox_override("disabled",selected)
	b.add_theme_color_override("font_disabled_color",Color("ffe5ad"))
	b.add_theme_color_override("icon_disabled_color",Color.WHITE)
	var texture_key:=mode+":"+key
	var art:=""
	if mode=="path":
		art="<path d='M9 55L18 9H46L55 55Z' fill='#%s'/>"%meta[2]
		match key:
			"boardwalk":
				for y in range(13,55,6):art+="<path d='M17 %dH47' stroke='#634c38' stroke-width='2'/>"%y
			"pavers":
				for y in range(14,55,9):art+="<path d='M17 %dH47M31 %dV%d' stroke='#63736c' stroke-width='2'/>"%[y,y,y+8]
			"gravel":
				for i in 12:art+="<circle cx='%d' cy='%d' r='2' fill='#ddd0b6'/>"%[20+i*7%25,14+i*13%40]
			"staff":art+="<path d='M17 10L11 54M47 10L53 54' stroke='#f4c46a' stroke-width='4'/>"
			"concrete":art+="<path d='M32 10V54' stroke='#f3f1e4' stroke-width='2'/>"
		b.set_meta("description","每格｜員工專用" if key=="staff" else "每格｜公共步道")
	else:
		var color:String="8bc9cd" if key=="glass" else "a8aea4" if key in ["wall","steel","mesh"] else "a8845a"
		art="<path d='M6 54V8H58V54Z' fill='#%s' opacity='%s'/>"%[color,".35" if key=="glass" else "1" if key=="wall" else ".12"]
		art+="<path d='M8 54V9M56 54V9M7 12H57M7 49H57' stroke='#%s' stroke-width='5'/>"%color
		if key in ["mesh","steel"]:
			for x in range(13,56,4 if key=="mesh" else 8):art+="<path d='M%d 12V49' stroke='#%s' stroke-width='%d'/>"%[x,color,1 if key=="mesh" else 4]
		if key=="mesh" or key=="wood" or key=="legacy":art+="<path d='M8 29H56' stroke='#%s' stroke-width='3'/>"%color
		if key=="glass":art+="<path d='M14 40L39 14M25 45L50 20' stroke='#e0fbfa' stroke-width='3'/>"
		b.set_meta("description","安全%d · %sm"%[meta[3],str(meta[2])])
	if not cache.has(texture_key):
		var img:=Image.new()
		img.load_svg_from_string("<svg xmlns='http://www.w3.org/2000/svg' width='64' height='64'>"+art+"</svg>")
		cache[texture_key]=ImageTexture.create_from_image(img)
	b.icon=preload("res://ParkFormalArt.gd").texture(preload("res://ParkConstructionView.gd").ROAD_TEXTURE[key]) if mode=="path" else cache[texture_key]
	if mode!="path":queue_preview("fence:"+key,b)
	b.add_theme_constant_override("icon_max_width",32)
	b.text=str(b.get_meta("base_title",b.text))+"\n"+str(b.get_meta("description"))
	style_button(b)

func service_art(k:String)->String:
	match k:
		"bin":return ICONS.bin
		"bench":return prop_art("seat")
		"pavilion":return prop_art("canopy")
		"education":return prop_art("sign")
		"food":return "<path d='M8 28H56V55H8Z' fill='#c18c62'/><path d='M5 29L12 13H52L59 29Z' fill='#dbb78d'/><rect x='17' y='33' width='30' height='13' fill='#405b50'/><path d='M21 41H43' stroke='#e6cc8e' stroke-width='5'/>"
		"drink":return "<path d='M15 19H49L44 56H20Z' fill='#78adbd'/><path d='M27 19V7H44' stroke='#e6c5a0' stroke-width='4' fill='none'/><path d='M12 19H52' stroke='#d9e5e1' stroke-width='5'/>"
		"toilet":return "<rect x='12' y='10' width='40' height='48' fill='#97afa6'/><path d='M24 58V30H40V58' fill='#55786b'/><path d='M19 19H45' stroke='#e7ead6' stroke-width='5'/>"
		"restaurant":return "<path d='M4 28H60V58H4Z' fill='#d4b38b'/><path d='M2 30L12 9H52L62 30Z' fill='#86a185'/><path d='M9 35H24V48H9ZM40 35H55V48H40Z' fill='#9bcac7'/><path d='M27 58V35H37V58' fill='#6e7966'/>"
		"souvenir":return "<path d='M9 19H55V57H9Z' fill='#d2b08a'/><path d='M5 16H59V28H5Z' fill='#aa986f'/><rect x='18' y='33' width='28' height='20' fill='#d4a08a'/><path d='M32 32V54M18 42H46' stroke='#f0d9a6' stroke-width='4'/>"
	return ICONS.guest

func facility_art(k:String)->String:
	match k:
		"water","large_water":
			return "<path d='M5 28Q32 4 59 28L52 49H12Z' fill='#a7b2a2'/><ellipse cx='32' cy='28' rx='%d' ry='10' fill='#71b8c3'/>"%[25 if k=="large_water" else 18]
		"large_food","near_food","far_food":
			return "<path d='M5 27Q32 7 59 27L52 50H12Z' fill='#ab8258'/><ellipse cx='32' cy='27' rx='%d' ry='10' fill='#adc17a'/>"%[25 if k=="large_food" else 18]+("<path d='M12 55H52' stroke='#d9bf8a' stroke-width='3'/>" if k=="far_food" else "")
		"rest":return ICONS.rest
		_:
			var art:="<path d='M10 27H54V58H10Z' fill='#a8ac90'/><path d='M5 29L15 12H49L59 29Z' fill='#526959'/><path d='M25 58V35H39V58' fill='#63715f'/>"
			match k:
				"prep":art+="<circle cx='17' cy='40' r='6' fill='#e5bf84'/><circle cx='47' cy='43' r='6' fill='#e5bf84'/>"
				"staff_rest":art+="<rect x='14' y='34' width='36' height='9' rx='3' fill='#e1dfbb'/>"
				"repair":art+="<path d='M15 47L46 23M37 23H46V32' stroke='#dde5d5' stroke-width='5' fill='none'/>"
				"clean":art+="<path d='M44 22L20 48M11 43L27 54' stroke='#e4d2a1' stroke-width='6'/>"
			return art
