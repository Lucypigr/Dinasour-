extends Node
## Finance is a view/controller of ParkEconomy, never a second ledger.
const TABS=["財務總覽","收入支出","設施營運","預算管理","銀行貸款","行銷與贊助"]
const STATES=["健康","需要注意","財務困難","營運危機"]
const LABELS={"tickets":"門票","donations":"遊客捐款","food_sales":"餐飲","drink_sales":"飲料","souvenir_sales":"紀念品","shop_unclassified":"舊有商店收入（未分類）","animal_sales":"動物出售","grants":"保育與經營補助","sponsor":"企業贊助","refunds":"拆除退款","wages":"員工薪資","feed":"動物飼料","treatment":"疾病治療","clinic_build":"獸醫中心建造","crisis_other":"其他危機支出（含舊交易）","upkeep":"水電及維護","repairs":"設備維修","goods":"商品成本","construction":"建造及造景","acquisitions":"動物購入","research":"研究及孵化","marketing":"行銷","borrowed":"貸款入帳","principal":"本金償還","interest":"貸款利息"}
const CONTRACT_TIPS=["至少兩隻動物，全部福利達75且無疾病","服務評分65，設有廁所及休憩區","保育點數至少6，完成指定受威脅物種的保育任務","至少4種動物，福利評分65","有恐龍及解說站，完成3次解說","服務75、舒適70，至少5名離園遊客"]
var park:Node
var panel:=PanelContainer.new()
var listing:=VBoxContainer.new()
const JOURNAL=preload("res://ParkTheme.gd")
const SHORT=["總覽","收支","設施","預算","貸款","行銷"]
const MINT="8be2b0"
const PEACH="ffb08e"
var tabs:=GridContainer.new()
var heading:=Label.new()
var balance:=Label.new()
var scroll:ScrollContainer
var tab:=0
var ascending:=false
var message:=""
var context_visible:=false

class Trend extends Control:
	var rows:Array=[]
	func _draw():
		if rows.is_empty():return
		var colors=[Color("8be2b0"),Color("ffb08e"),Color("a8caff"),Color("ead695")]
		var keys=["operating_income","operating_expense","operating_profit","net"]
		var peak:=1.0
		for r in rows:
			for k in keys:peak=maxf(peak,absf(float(r.get(k,0))))
		var plot:=Rect2(8,6,maxf(1,size.x-16),maxf(1,size.y-12))
		var zero:=plot.position.y+plot.size.y/2
		draw_line(Vector2(plot.position.x,zero),Vector2(plot.end.x,zero),Color("648278"),1)
		for j in keys.size():
			var previous:=Vector2.ZERO
			for i in rows.size():
				var x:=plot.position.x+plot.size.x*(float(i)+.5)/rows.size()
				var y:=zero-float(rows[i].get(keys[j],0))/peak*plot.size.y*.46
				var point:=Vector2(x,y)
				if i>0:draw_line(previous,point,colors[j],2,true)
				draw_circle(point,3,colors[j])
				previous=point

func _init(p:Node):park=p

func button(parent:Control,title:String,action:Callable,disabled:=false)->Button:
	var b:=Button.new()
	b.text=title
	b.custom_minimum_size=Vector2(48,44)
	b.disabled=disabled
	parent.add_child(b)
	b.pressed.connect(action)
	return b

func build_ui():
	park.ui.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.offset_left=8;panel.offset_right=-8;panel.offset_top=8;panel.offset_bottom=-8
	var root:=VBoxContainer.new()
	panel.add_child(root)
	var header:=HBoxContainer.new()
	root.add_child(header)
	heading.add_theme_color_override("font_color",Color("f3d39a"))
	heading.add_theme_font_size_override("font_size",20)
	heading.text="財務管理"
	heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	balance.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	balance.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	balance.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	header.add_child(balance)
	button(header,"返回",close)
	tabs.columns=3
	root.add_child(tabs)
	panel.resized.connect(fit)
	for i in TABS.size():
		var b:=button(tabs,SHORT[i],choose_tab.bind(i))
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		b.add_theme_color_override("font_disabled_color",Color("ffe4a0"))
		b.add_theme_stylebox_override("disabled",JOURNAL.style("325950","deb871"))
	listing.add_theme_constant_override("separation",8)
	scroll=ScrollContainer.new()
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	listing.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(listing)
	panel.hide()

func fit():
	tabs.columns=6 if panel.size.x>=460 else 3
	for i in tabs.get_child_count():
		var b:Button=tabs.get_child(i)
		b.icon=park.ux.icon(["manage","book","guest","ledger_population","map","flag"][i]) if panel.size.x/tabs.columns>94 else null
		b.add_theme_constant_override("icon_max_width",19)
		b.add_theme_stylebox_override("normal",JOURNAL.surface("163734","00000000",10,4,4))
		b.add_theme_stylebox_override("disabled",JOURNAL.surface("315f4f","9ac397",10,4,4))

func open():
	if not park.guide.modal.is_empty():return
	park.guide.pause_for_modal()
	park.guide.modal="finance"
	park.set_speed(0)
	panel.show()
	fit()
	park.guide.context("finance","財務：先看營業淨利與下一期支出，再決定擴建或借款。")
	rebuild()
	park.guide.update_guidance()

func close():
	if park.guide.modal!="finance":return
	panel.hide()
	park.guide.modal=""
	context_visible=false
	park.guide.resume_from_modal()

func choose_tab(i:int):
	tab=clampi(i,0,TABS.size()-1)
	message=""
	rebuild()
	scroll.scroll_vertical=0
	if tab==1 and park.guide.modal=="finance":park.guide.learning_event("finance","收入支出報表")
	park.guide.update_guidance()

func row(value:String,color:Color=Color("e9f2e8")):
	var l:=Label.new()
	l.text=value
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	l.add_theme_color_override("font_color",color)
	listing.add_child(l)

func actions()->HFlowContainer:
	var h:=HFlowContainer.new()
	h.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	listing.add_child(h)
	return h

func act(call:Callable):
	message="已更新" if call.call() else "未能執行：請確認資金、條件及冷卻"
	park.persist()
	park.refresh()
	rebuild()

func section(title:String):
	var label:=Label.new()
	label.text=title
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color",Color("f2d19a"))
	label.add_theme_font_size_override("font_size",maxi(18,park.ui.theme.default_font_size))
	listing.add_child(label)

func amount_line(title:String,value:String,color:String="e7efe6",emphasis:=false):
	var line:=HBoxContainer.new()
	if emphasis:
		var card:=PanelContainer.new()
		var skin:=JOURNAL.style("1c3c3b","43635a")
		skin.content_margin_left=10
		skin.content_margin_right=10
		skin.content_margin_top=9
		skin.content_margin_bottom=9
		card.add_theme_stylebox_override("panel",skin)
		listing.add_child(card)
		card.add_child(line)
	else:listing.add_child(line)
	var category:=Label.new()
	category.text=title
	category.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	category.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	line.add_child(category)
	var amount:=Label.new()
	amount.text=value
	amount.add_theme_color_override("font_color",Color(color))
	if emphasis:amount.add_theme_font_size_override("font_size",22)
	line.add_child(amount)

func budget_bar(used:int,limit:int):
	if limit<0:return
	var gauge:=ProgressBar.new()
	gauge.custom_minimum_size.y=7
	gauge.show_percentage=false
	gauge.max_value=maxi(limit,1)
	gauge.value=used
	var tint:=PEACH if used>limit else MINT
	gauge.add_theme_stylebox_override("background",JOURNAL.style("0d2729","0d2729",3))
	gauge.add_theme_stylebox_override("fill",JOURNAL.style(tint,tint,3))
	listing.add_child(gauge)

func rebuild():
	heading.text=TABS[tab]
	balance.text="現金 %d"%park.cash
	balance.tooltip_text=balance.text
	balance.add_theme_color_override("font_color",Color(MINT if park.cash>=0 else PEACH))
	for child in listing.get_children():
		listing.remove_child(child)
		child.queue_free()
	for i in tabs.get_child_count():
		tabs.get_child(i).disabled=i==tab
	if context_visible:
		row("財務入門：先看營業淨利；貸款不是獲利。預算是提醒，必要照護不會中斷。")
		button(actions(),"略過提示",func():context_visible=false;rebuild())
	if not message.is_empty():row(message,Color("ead695"))
	match tab:
		0:overview()
		1:income()
		2:facilities()
		3:budget()
		4:bank()
		5:marketing()

func overview():
	var e=park.economy
	var d:Dictionary=e.daily()
	section("第 %d 期　每 120 模擬秒結算"%e.day)
	amount_line("目前現金",str(park.cash),"f2d19a",true)
	row("在園 %d 人｜門票 %d・捐款 %d・消費 %d"%[park.visitors.size(),d.tickets,d.donations,d.shops])
	row("最大支出：%s｜員工 %d 人・維護 %d"%[e.leading_cost(d),park.staff.workers.size(),d.upkeep])
	amount_line("營業收入","+%d"%d.operating_income,MINT)
	amount_line("營業支出","−%d"%d.operating_expense,PEACH)
	amount_line("營業淨利",str(d.operating_profit),MINT if d.operating_profit>=0 else PEACH,true)
	amount_line("一次性收入",str(d.one_time))
	amount_line("投資支出",str(d.investment))
	amount_line("融資淨流",str(d.financing))
	amount_line("現金淨流",str(d.net),MINT if d.net>=0 else PEACH,true)
	section("下期與債務")
	amount_line("下期必要支出預估",str(e.next_expense()))
	amount_line("未償債務",str(e.outstanding()))
	amount_line("逾期款項",str(e.arrears()))
	amount_line("欠薪",str(e.wage_debt()))
	amount_line("維護欠款",str(e.upkeep_debt))
	amount_line("財務狀況",STATES[e.health()],MINT if e.health()==0 else PEACH,true)
	if e.health()>0:row("建議：暫緩非必要建設、研究及行銷；維持必要照護與員工效率。")
	if d.attempts>0 and d.refused*3>d.attempts:row("門票拒絕率偏高：降低票價或改善觀景與園區評價。")
	if d.operating_profit<0:row("檢查低使用率商店、排隊時間及耗材成本。")
	if e.arrears()>0:row("存在逾期債務；銀行可查看及償還。")
	if park.sandbox:row("沙盒：不強制借貸、預算限制或財務危機。")

func income():
	var e=park.economy
	var d:Dictionary=e.daily()
	amount_line("本期淨現金流",str(d.net),MINT if d.net>=0 else PEACH,true)
	amount_line("實收",str(d.income),MINT)
	amount_line("實付",str(d.expense),PEACH)
	section("本期明細")
	for k in LABELS:
		var out:bool=k in ["wages","feed","treatment","clinic_build","crisis_other","upkeep","repairs","goods","construction","acquisitions","research","marketing","principal","interest"]
		amount_line(LABELS[k],"%s%d"%["−" if out else "+",d.get(k,0)],PEACH if out else MINT)
	row("氣候小計（已含於上述，不重複扣款）：建造 %d／水電維護 %d／維修 %d"%[d.get("climate_build",0),d.get("climate_upkeep",0),d.get("climate_repairs",0)])
	row("近期趨勢：綠營業收入／橘營業支出／藍營業淨利／黃現金流")
	var chart:=Trend.new()
	chart.custom_minimum_size.y=125
	chart.rows=e.history.duplicate()
	chart.rows.reverse()
	chart.rows.append(d)
	listing.add_child(chart)
	row("從第%d期至第%d期｜零線居中"%[chart.rows[0].day,d.day])
	row("定價｜拒絕入園 %d/%d；高價及久候可能降低購買意願。"%[d.refused,d.attempts])
	var feedback:Array=park.guests.reports.filter(func(r):return int(r.get("experience",{}).get("price_refused",0))>0 or int(r.get("experience",{}).get("ticket_paid",0))>8)
	row("近期價格意見：%d筆｜參考合理票價上限 %d（依遊客變動）"%[feedback.size(),e.ticket_limit(e.attempts+1,park.guests.attraction)])
	for r in feedback.slice(0,3):row(park.guests.comment(r))
	for k in e.DEFAULTS:
		row("%s：%d（參考基準 %d）"%[e.LABEL[k],e.price(k),e.DEFAULTS[k]])
		var h:=actions()
		button(h,"−1",func():act(e.change.bind(k,-1)),e.price(k)==0)
		button(h,"+1",func():act(e.change.bind(k,1)),e.price(k)==e.MAX_PRICE[k])

func facilities():
	var e=park.economy
	row("設施統計｜自升級後開始累計；維護為應計分攤，並非再次收費。")
	button(actions(),"虧損優先" if not ascending else "獲利優先",func():ascending=not ascending;rebuild())
	var cells:Array=park.guests.facilities.keys()
	cells.sort_custom(func(a,b):return e.facility_report(a).net<e.facility_report(b).net if ascending else e.facility_report(a).net>e.facility_report(b).net)
	var names={"food":"餐飲","drink":"飲料","restaurant":"大型餐廳","souvenir":"紀念品","toilet":"廁所","bench":"座椅","pavilion":"休憩亭","education":"解說站","bin":"垃圾桶"}
	for c in cells:
		var k:String=park.guests.facilities[c]
		var r:Dictionary=e.facility_report(c)
		section("%s (%d,%d)｜服務 %d人次"%( [names.get(k,k),c.x,c.y,r.served]))
		amount_line("淨收益","%.1f"%r.net,MINT if r.net>=0 else PEACH,true)
		amount_line("收入與成本","%d ／ %.1f"%[r.revenue,r.goods+r.upkeep])
		row("使用率 %.0f%%｜平均等候 %.1f秒｜滿意 %s"%[r.utilization,r.average_wait,str(roundi(r.average_satisfaction)) if r.served>0 else "尚無樣本"])
		if k not in ["food","drink","restaurant","souvenir"]:row("非金錢貢獻：公共服務、教育、休憩或清潔，不以直接收益評估。")
		if k=="bin":row("垃圾桶目前收集量 %d"%park.staff.bin_load.get(c,0))
		button(actions(),"定位設施",locate.bind(c))
	if cells.is_empty():row("尚未建造遊客服務設施。")
	row("動物與員工照護設備：必要福利及照護貢獻，維護成本已列帳。")

func locate(c:Vector2i):
	close()
	park.set_view(false)
	park.camera_control.center=park.construction.cell_world(c)
	park.camera_control.apply_overview()

func budget():
	var e=park.economy
	row("每期預算｜必要照護永遠不受限制。未設定代表不限。")
	for k in e.DEPARTMENTS:
		var amount:int=e.budgets.get(k,-1)
		var used:int=e.budget_used(k)
		section(e.DEPARTMENTS[k])
		budget_bar(used,amount)
		row("預算 %s｜已用 %d｜剩餘 %s｜預估 %d"%[str(amount) if amount>=0 else "不限",used,str(amount-used) if amount>=0 else "不限",e.budget_forecast(k)],Color("ffb08e") if amount>=0 and used>amount else Color("e9f2e8"))
		var h:=actions()
		button(h,"−20",func():act(e.configure_budget.bind(k,maxi(0,amount-20),e.limits.get(k,false))))
		button(h,"+20",func():act(e.configure_budget.bind(k,maxi(0,amount)+20,e.limits.get(k,false))))
		button(h,"不限",func():act(e.clear_budget.bind(k)),amount<0)
		if k in ["research","marketing","build"]:
			button(h,"限制選擇性支出" if not e.limits.get(k,false) else "改為提醒",func():act(e.configure_budget.bind(k,maxi(0,amount),not e.limits.get(k,false))))

func bank():
	var e=park.economy
	row("一筆未清償貸款上限｜結清後冷卻兩期｜利息固定，不複利。")
	for i in e.LOANS.size():
		var p:Dictionary=e.LOANS[i]
		section(p.name)
		amount_line("本金",str(p.amount))
		amount_line("利率與期數","%.0f%% ／ %d 期"%[float(p.fee)*100/p.amount,p.days])
		amount_line("總還款",str(p.amount+p.fee),"f2d19a",true)
		row("申請：近期單期營收至少%d、無薪資或維護欠款。"%p.income)
		button(actions(),"申請",func():act(e.borrow.bind(i)),not e.eligible(i))
	if not e.loan.is_empty():
		var p:Dictionary=e.LOANS[e.loan.id]
		row("目前貸款｜本金 %d、利息 %d｜到期第 %d 期｜逾期 %d｜提前清償 %d"%[e.loan.principal,e.loan.interest,e.loan.issued+p.days-1,e.arrears(),e.outstanding()])
		var h:=actions()
		button(h,"償付逾期",func():act(e.pay_overdue),e.arrears()==0 or park.cash<=0)
		button(h,"提前清償",func():act(e.repay_early),park.cash<e.outstanding())

func marketing():
	var e=park.economy
	row("行銷｜一次一項，依園區吸引力及條件調整效果，不保證獲利。")
	for i in e.CAMPAIGNS.size():
		var p:Dictionary=e.CAMPAIGNS[i]
		amount_line(p.name,"費用 %d"%p.cost,"f2d19a",true)
		row("%d秒｜目標 %s｜冷卻%d秒"%[p.duration,park.guests.EXP.TYPES[p.type],p.cooldown])
		if e.campaign.get("id",-1)==i:row("進行中：剩餘 %.0f秒，效果 %.0f%%"%[e.campaign.left,e.campaign_strength()*100])
		elif e.cooldowns.get(i,0)>0:row("冷卻剩餘 %.0f秒"%e.cooldowns[i])
		button(actions(),"開始活動",func():act(e.start_campaign.bind(i)),park.sandbox or not e.campaign.is_empty() or e.cooldowns.get(i,0)>0 or park.cash<p.cost or not e.allows("marketing",p.cost))
	row("企業贊助｜最多兩份進行中；結算時驗證，一生僅領一次。")
	for i in e.CONTRACTS.size():
		var p:Dictionary=e.CONTRACTS[i]
		var c:Dictionary=e.contracts.get(i,{})
		amount_line(p.name,"獎勵 %d"%p.reward,MINT,true)
		row("期限%d期｜%s"%[p.days,CONTRACT_TIPS[i]])
		row("條件已符合" if e.contract_condition(i) else "條件尚未符合")
		if c.is_empty():button(actions(),"接受契約",func():act(e.accept_contract.bind(i)),park.sandbox)
		else:row("狀態：%s｜期限第%d期"%[{"active":"進行中","paid":"已領取","expired":"已到期"}[c.state],c.deadline])
