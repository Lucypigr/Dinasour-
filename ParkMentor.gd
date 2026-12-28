extends RefCounted
## Lin describes observed events. Neither the dialogue nor its focus target can perform an action.
const LIN=preload("res://ParkLin.gd")
const WHY=[
	"我是林伯。先找水豚吧，牠們可不會看地圖！",
	"食槽有固定位置，水豚餓了才找得到飯。",
	"食槽空著，水豚只能聞聞盤子啦。",
	"吃飽還不夠。看看牠渴不渴、累不累。",
	"赤狐是肉食動物，和水豚分開住才安心。",
	"先把路接通，遊客和員工才走得到新家。",
	"圍欄要連成一圈，少一段狐狸就溜走啦。",
	"沒有門，飼養員只能隔著圍欄乾瞪眼。",
	"有飯、有水、有地方打盹，才像個家。",
	"狐狸愛吃肉。記得看水槽，池水不能代替飲水。",
	"樹能遮陽，躲藏處能讓動物安心。",
	"先選好住處再買，別讓狐狸去找水豚串門子。",
	"飼養員得有備料室，也得有地方歇腳。",
	"別急，看看狐狸和員工有沒有真的用上設施。",
	"遊客看得到狐狸才開心，觀景台也要留好視線。",
	"好日子要過得久，福利穩定才算照顧得好。",
	"有收入也要付薪水。手裡有餘錢，再談擴建。"]
var g:Node
var p:Node
var t:RefCounted
var face:Control
var portrait:Control
var speech:Label
var alert:=""
var thirsty_uid:=-1
var alert_until:=0
var last_check:=-1.

func _init(guide:Node):
	g=guide
	p=g.park
	t=g.tutorial

func build():
	face=LIN.new()
	g.assistant_row.add_child(face)
	var stack:=VBoxContainer.new()
	stack.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	stack.add_theme_constant_override("separation",1)
	g.assistant_row.add_child(stack)
	var title:=HBoxContainer.new()
	stack.add_child(title)
	title.add_child(g.assistant_section)
	title.add_child(g.assistant_progress)
	g.assistant_progress.custom_minimum_size.x=36
	speech=Label.new()
	speech.add_theme_font_size_override("font_size",14)
	speech.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	speech.max_lines_visible=2
	stack.add_child(speech)
	g.assistant_detail.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	g.assistant_detail.custom_minimum_size.y=44
	g.assistant_row.move_child(g.assistant_detail,-1)
	portrait=LIN.new()
	portrait.custom_minimum_size=Vector2(94,104)

func check_needs():
	if not t.contextual_enabled:
		alert=""
		return
	if not g.modal.is_empty() or not g.academy.primary().is_empty():return
	if Time.get_ticks_msec()>alert_until:alert=""
	if not alert.is_empty() or last_check>=0 and p.elapsed-last_check<3.:return
	last_check=p.elapsed
	var reason:=""
	if p.cash<30 and not t.contexts.has("lin_budget"):
		reason="lin_budget"
		thirsty_uid=-1
		alert="錢快見底了。先停擴建，查收支，留錢買飼料。"
	elif not t.contexts.has("lin_water"):
		for i in p.welfare.individuals.size():
			if p.welfare.individuals[i].water<30:
				reason="lin_water"
				thirsty_uid=p.crisis.id_at(i)
				alert="這孩子渴了。水槽要是空了，得趕快添水。" if p.relocated[i] else "水豚渴了。看看通往池邊的路有沒有被擋住。"
				break
	if reason!="":
		alert_until=Time.get_ticks_msec()+12000
		g.context(reason,alert)
		t.context_message=""

func present(course:String)->String:
	if not course.is_empty():
		face.react("concern" if course=="vet" else "calm")
		speech.text="有隻動物不大對勁，先去瞧牠。" if course=="vet" else "這件事，得在園裡試過才有印象。"
		return ""
	if not t.contextual_enabled or Time.get_ticks_msec()>=alert_until:alert=""
	if alert!="":
		face.react("concern")
		speech.text=alert
		g.assistant_section.text="林伯 · 園區提醒"
		g.assistant_row.show()
		return "點上方警告查看。"
	if g.step<0 or not g.main_relevant():return ""
	g.assistant_section.text="林伯 · "+t.TITLES[g.step]
	speech.text=WHY[g.step]
	face.react("calm")
	if g.step==1 and p.preview>=0 and p.cash<60:return "還差 %d 元。經營 → 財務管理。"%(60-p.cash)
	return g.instruction()

# A line, a separate instruction and an optional reference to a regular control.
# Reading these rules never changes the park, camera, menus or tutorial evidence.
func back()->Array:
	if p.ux.collapsed:return ["工具收起來啦，拉開就看得見。","點展開。",p.ux.fold_button]
	if not p.build_mode.is_empty() and p.ux.build_tabs.visible:return ["這兒先擱著，回去看園子吧。","建造 → 返回",p.ux.tab_buttons.exit]
	if p.facility_mode:return ["別急著添東西，先退一層。","返回棲地","返回棲地"]
	if not p.ux.active_mode():return ["想逛逛也好。要接著做，先回去。","返回底部選單",p.ux.category_back]
	if p.staff_mode and t.step==16:return ["飼養員有地方備料了。咱們去算算帳。","返回 → 經營 → 帳本","返回"]
	if p.habitat_mode and t.step==11:return ["肉也放進去了，這才好去接狐狸。","返回 → 動物 → 市場","返回"]
	if p.habitat_mode and t.step==2:return ["這兒的補草是給新家的。水豚那槽在外頭。","點返回，再按底部補料。","返回"]
	return ["這邊可以晚點再看。","點返回，回到底部選單。","返回"]

func menu(key:String,line:String,path:String)->Array:
	if p.ux.active_mode():return back()
	return [line,path,p.ux.category_buttons[key]]

func wait_for(line:String,tip:String)->Array:
	if p.clock.speed==0:return ["咱們停著呢，牠也跟著停啦。","點上方 ▶ 繼續。",p.ux.pause_key]
	return [line,tip]

func shortfall(cost:int)->Array:
	var path:="還差 %d 元，經營 → 財務管理 → 貸款。"%(cost-p.cash)
	if not p.economy.eligible(0):path="還差 %d 元，等門票入帳。經營 → 財務管理查欠款。"%(cost-p.cash)
	var line:="先算一算。借來的錢，往後得還的。"
	if p.ux.active_mode():
		var a:=back()
		return [line,"還差 %d 元。%s，再查經營。"%[cost-p.cash,a[1]],a[2]]
	if p.ux.category=="manage":return [line,path,"財務管理"]
	return menu("manage",line,path)

func lesson()->Array:
	var day:RefCounted=g.first
	var s:int=t.step
	var u:Node=p.ux
	if u.settings_open:return ["看好設定，就回來顧園子吧。","關閉設定",u.setting_button]
	if u.collapsed:return back()
	if p.cash<day.cost():return shortfall(day.cost())
	if s==0:return ["池邊那兩隻，早飯還沒吃呢。","單指拖曳草地找水豚。雙指可縮放、旋轉。"]
	if s==1 or s==2 and p.stock==0 and not t.starter_ate:
		if u.active_mode() or u.category!="":return back()
		if s==1:
			if p.preview<0:return ["飯放靠路這頭，遊客也看得見牠吃。","底部 → 近側食槽，先看位置。","近側食槽"]
			return ["這頭離路近，送草省腳程。" if p.preview==0 else "那頭遠些，也能餵。想換就先取消。","確認 −60 建空槽，或取消重選。","確認"]
		return ["槽子擺好了。裡頭空空，牠吃什麼呀？","原區草料 0 份。底部「補料」12 元買 3 份。","補料"]
	if s==2:
		if not t.starter_ate:return wait_for("草有了。等牠自己走來，別催牠。","原區草料 %d 份。上方飼料是全園合計。"%p.stock)
		if not day.fed():
			if not day.d.get("water",false):return wait_for("肯吃了。草吃下去，還得有水喝。","留意池邊，等水豚喝水。")
			return wait_for("水也喝了。那張草床，累了就派得上用場。","等水豚到草床休息。")
		if u.active_mode():return back()
		if u.category!="animal":return menu("animal","草有吃，水有喝，也歇過了。咱們來巡診。","動物 → 查看個體。")
		return ["看那孩子，吃得下也得留意身體。","點「查看個體」巡診，會遇到一例感染。","查看個體"]
	if s==3:
		var i:int=day.patient()
		if i<0:return ["先看哪隻需要照料。","動物 → 獸醫，檢查病況。"]
		if p.crisis.ill(i):
			if not p.crisis.active:return ["這隻病了。糞便堆著，住一塊兒的也容易染上。","點上方「患病」查看病患。",p.park_alert]
			if p.crisis.chosen()!=i:return ["這隻沒病，找頭上有記號的那隻。","下一隻 → 找到病患","下一隻"]
			if not p.crisis.clinic:return ["光掃乾淨還不成，得找獸醫看病。","獸醫中心 −80。以後從動物 → 獸醫進來。","獸醫中心"]
			var seconds:float=p.crisis.sick[day.d.patient].treatment
			if seconds<=0:return ["認準眼前這隻，請獸醫過來瞧瞧。","診療 −18，療程 18 秒。","診療"]
			return wait_for("瞧，牠停下來等醫生了。" if p.crisis.phase(i)=="獸醫前往中" else "咱們留點空間，讓醫生仔細瞧。",p.crisis.phase(i)+"・還有 %d 秒。"%ceili(seconds))
		if p.crisis.active:return ["病好了。瞧地上，這些不清可不行。","返回 → 員工 → 聘清潔員","返回"]
		if day.clean():return ["這下乾淨了，牠可以放心打滾啦。","清潔 %d。返回園區，逐步恢復營運。"%p.staff.cleanliness(i),"返回"]
		if not p.staff_mode:return menu("staff","糞便留著招病，得請人天天巡。","員工 → 聘清潔員")
		if day.worker("cleaner")<0:
			if p.staff.workers.size()>=p.capacity.staff_limit():return ["人手都排滿了。","員工 → 切換，調整人手後再聘。","切換"]
			return ["找清潔員來，飼養員忙的是送飯。","聘清潔員 −22，每分鐘薪水 8 元。","聘清潔員"]
		var w:Dictionary=p.staff.workers[day.worker("cleaner")]
		if w.zone!=null and str(w.zone)!="starter":return ["他巡的地方可沒包括這裡。","切換到清潔員，點全園。","全園" if p.staff_selected==day.worker("cleaner") else "切換"]
		return wait_for("他得走進去掃，咱們等他一下。","清潔 %d。等清掃完成。"%p.staff.cleanliness(i))
	if not t.planned:return ["這塊地不好蓋，換個地方。","詳情 → 換建地",g.assistant_detail]
	if s in [5,6,7]:
		if p.build_mode=="":
			if u.category=="projects":return ["先把路鋪到門口，往後送草才方便。","道路圍欄 → 步道","道路圍欄"]
			return menu("build","這裡掃乾淨了。換咱們替新家鋪路。","建造 → 道路圍欄 → 步道。")
		var key:String=["path","fence","gate"][s-5]
		var tab:Button=u.tab_buttons[key]
		if s==6 and p.build_mode=="fence" and not p.build_anchored:
			if g.weak_edge()!=null and not p.build_replace:
				return ["這面太薄，狐狸有機會鑽出去。","更多 → 新建，切換升級。","新建" if u.build_more else u.tab_buttons.more]
			if p.BUILD_CATALOG.FENCES[p.build_style][3]<61:
				return ["薄的擋不住狐狸，換比較牢的。","選原圍欄，再照旗號鋪。",p.BUILD_CATALOG.FENCES.legacy[0]]
		if p.build_mode!=key:
			if not u.build_tabs.visible:return ["手上還有一段沒放下。","先取消預覽，再切換工具。","取消"]
			return [WHY[s],"建造 → "+tab.text,tab]
		if not p.build_plan.is_empty() and (p.build_end_selected or s==7):
			if not p.build_plan.get("valid",false):return ["這段接不上，錢還在口袋裡。","取消，再按旗號重選。","取消"]
			var line:="路從這兒接出去，腳就不用踩泥巴了。"
			if s==6:
				var corners:Array=t.corners_at(t.origin)
				var remaining:=0
				for j in 4:
					if not p.construction.fence_preview(corners[j],corners[j+1]).items.is_empty():remaining+=1
				line=["再圍這一面，看看有沒有缺口。","轉過來，這邊也得攔住。","和剛才那面接緊，別留縫。","先立這面。圍欄得繞一圈才管用。"][clampi(remaining-1,0,3)]
			elif s==7:line="有這扇門，人才進得去。"
			return [line,"確認 %d 元，或取消重選。"%p.build_plan.price,"確認"]
		return [WHY[s],"點旗號改成大門。" if s==7 else "點旗號 2 當終點。" if p.build_anchored else "拖曳找旗號，依序點 1、2。"]
	if s==12 or s==16:
		if s==12 and not day.d.get("visitors",false) or s==16:
			if p.account:
				if not t.ledger_viewed:return ["收進來的門票，還得拿去發薪水呢。","帳本 → 報表，核對收支。","報表"]
				var row:Dictionary=p.economy.daily()
				return ["還有剩，別一口氣花光啊。" if row.operating_profit>=0 else "今天花得多，先把飯錢留起來。","收入 %d、支出 %d、淨利 %d。點返回。"%[row.operating_income,row.operating_expense,row.operating_profit],"返回"]
			if s==12 and p.ledger[0]==0:return wait_for("路通了，等人來買票吧。","等第一筆門票收入。")
			if u.active_mode():return back()
			if u.category!="manage":return menu("manage","有人來看水豚了。票錢收了多少呢？" if s==12 else "人請了，薪水也得算進去。","經營 → 帳本")
			return ["翻開帳本就知道了。","經營 → 帳本","帳本"]
		if p.account:return ["這就是遊客付的票錢。咱們請個幫手吧。","門票收入 %d 元。返回 → 員工。"%p.ledger[0],"返回"]
		if not p.staff_mode:return menu("staff","忙起來會忘了添草，我也犯過。","員工 → 聘僱飼養員")
		if day.worker("keeper")<0 and p.staff.workers.size()>=p.capacity.staff_limit():return ["人已請滿了。","切換查看員工，先調整人手。","切換"]
		if day.worker("keeper")<0:return ["請個飼養員，輪著巡食槽。","聘僱飼養員 −30，每分鐘薪水 12 元。","聘僱飼養員"]
		return ["他得有地方備料，才有東西能送。","員工 → 備料室 −45","備料室"]
	if s in [8,9]:
		if not p.habitat_mode:
			if u.category=="projects":return ["替狐狸挑個吃飯的地方吧。","棲地 → 點旗號選新家。","棲地"]
			return menu("build","等狐狸來才張羅飯菜，那就晚啦。","建造 → 棲地。")
		if not t.in_home(p.habitat_target):return ["別放到水豚家去，牠們吃的不一樣。","拖曳地圖，點新圍欄內的旗號。"]
		if s==8:
			if not p.facility_mode:return ["趁屋裡還空，先把吃喝睡的地方挑好。","棲地 → 設施","設施"]
			var k:String="food" if t.facility("food")==null else "water" if t.facility("water")==null else "rest"
			var label:String={"food":"大食槽","water":"水槽","rest":"休息區"}[k]
			if not p.pending_facility.is_empty():
				if p.pending_facility!=k or not p.facility_valid(k):return ["這兒先別動，咱們換個位置。","取消後再選"+label,"取消"]
				return ["就擺在亮起來的地方，好嗎？","確認%s，花 %d 元。"%[label,p.facility_cost(k)],"確認"]
			if not p.facility_valid(k):return ["食槽有了。水槽擺旁邊就好。" if k=="water" else "水也備好了，給牠留塊乾地睡。" if k=="rest" else "門口得留給人走，挑個空位吧。","點旗號空格，再選"+label+"。"]
			return [{"food":"肉放槽裡，別往泥地上擱。","water":"這兒可沒有水豚那口池子。","rest":"留塊地方給牠蜷著睡。"}[k],"設施 → "+label,label]
		if p.habitat_meat.get(t.facility("food"),0)<=0:
			if p.facility_mode:return ["槽是空的，得回棲地那頁拿肉。","返回棲地 → 補肉","返回棲地"]
			return ["狐狸可不吃那把草。這槽得添肉。","補肉 −18 買 3 份。補草是給草食動物的。","補肉"]
		if not p.facility_mode:return ["肉有了，水呢？","設施 → 點水槽 → 補水","設施"]
		return ["空水槽可解不了渴。","點旗號水槽，再補水。","補水" if p.habitat_target==t.facility("water") else ""]
	if not p.market.active:
		if u.active_mode():return back()
		if u.category!="animal":return menu("animal","肉、水、睡窩都有了。去看看狐狸吧。","動物 → 市場")
		return ["挑赤狐。咱們備的是牠的飯。","動物 → 市場","市場"]
	if p.market.selling:return ["咱們是來接狐狸的。","購買市場","購買市場"]
	if p.market.species!="fox":
		if not p.market.panel.visible:return ["再挑一下，別接錯了。","物種 → 赤狐","物種"]
		if not p.market.cards.fox.visible:return ["名單上沒看到狐狸呢。","清除搜尋，分類選全部。"]
		return ["瞧那條大尾巴，這就是赤狐。","市場 → 赤狐",p.market.cards.fox]
	if p.market.picking:return ["牠可不能跟水豚擠一塊。","點新圍欄內的旗號。"]
	if not t.in_home(p.market.target):return ["帶牠回剛才圍好的那個家。","選棲地 → 點旗號","選棲地"]
	return ["地方選對了。買下來，就得天天照看囉。","購買 −50，安置赤狐。","購買 −"]

func flag_hint(tip:String)->String:
	if not g.world_markers.visible or g.world_markers.get_child_count()==0:return tip
	var index:=1 if t.step in [5,6] and p.build_anchored and g.world_markers.get_child_count()>1 else 0
	var pixel:Vector2=p.camera.unproject_position(g.world_markers.get_child(index).position)
	var swipe:=""
	if pixel.x<17:swipe+="右"
	elif pixel.x>p.get_viewport().get_visible_rect().size.x-17:swipe+="左"
	if pixel.y<p.ui.get_child(0).get_global_rect().end.y+12:swipe+="下"
	elif pixel.y>p.ux.bottom.get_global_rect().position.y-12:swipe+="上"
	return tip if swipe.is_empty() else "往"+swipe+"拖地圖，找旗號 %d。"%(index+1)
