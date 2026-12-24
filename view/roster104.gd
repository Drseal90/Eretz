extends RefCounted
var bar
var pick
var plan
var ref
var last=-1
var ids=[]
var current=-1
var orders_panel
var invest125
var orders_button
var summary
var page120=0
var more120
var mode119
var clay_button
const Stock=preload("res://sim/stock107.gd")

func batch_info(f,id,k):
	var b=f.buildings[id]
	var r=f.Works.recipe(f.craft,k)
	var inputs=[]
	var missing=[]
	var full=b.bin96.get(k,0)+b.stores.get(k,0)>=maxi(2,r[1]*2)
	for x in r[0]:
		var need=r[0][x]
		if x=="Вода":
			var tank=f.supply(f.host.get_ref(),id,need)
			inputs.append("Вода × %d"%need)
			if tank==null or tank.stock<need: missing.append("нет воды")
			continue
		var held=b.stores.get(x,0)+(Stock.free_stock(f,id,x) if id in f.craft.sources else b.bin96.get(x,0))
		inputs.append("%s %d/%d"%[x,held,need])
		if held<need:
			var transit=0
			for t in f.haul.fleet:
				if t.kind=="craft" and t.id==id and t.back: transit+=t.load.get(x,0)
			missing.append("%s × %d"%[x,need-held]+(" (в пути %d)"%transit if transit else ""))
	if b.type=="claybank" and b.bin96.get(k,0)+r[1]>12: full=true
	var reason="Запас полон" if full else "Нужно: "+", ".join(missing) if missing else "Сырьё есть" if inputs else "Можно начать"
	return {"full":full,"reason":reason,"line":"%s × %d\n%s"%[k,r[1]," · ".join(inputs) if inputs else "без сырья"]}

func overview_status(f,id):
	var b=f.buildings[id]
	if b.type=="pottery": return f.Pottery.status(b)
	if b.type=="weaver": return f.Weaver.status(b)
	if b.has("loading102") or b.workers and b.batch: return f.Works.status(b)
	if not b.workers: return "Нет работника или дороги"
	var jobs=f.Works.JOBS[b.type]
	var first=""
	for i in jobs.size():
		var k=jobs[(b.cursor104+i)%jobs.size()]
		var info=batch_info(f,id,k)
		if info.full: continue
		if not info.reason.begins_with("Нужно"): return "Готов к работе · "+k
		if not first or k==b.mode104: first=k+" · "+info.reason
	return first if first else "Запасы полны · нужен сбыт"

func populate():
	var f=ref.get_ref()
	refresh(f.host.get_ref(),f)
	var menu=summary.get_popup()
	menu.clear()
	menu.add_separator("Дворы и мастерские   ·   выпуск / отгрузка с начала игры")
	for id in ids:
		var b=f.buildings[id]
		if b.type not in f.Works.SITES and b.type not in ["pottery","weaver","warehouse"]: continue
		if b.type=="warehouse":
			menu.add_item("Городской склад %s    ·    Занято %d/%d    ·    Выдано %d"%[f.cell_of(id),f.Warehouse.total(b),f.Warehouse.CAP,b.sent102],id)
			continue
		menu.add_item("%s %s    %d / %d    ·    %s"%[f.names[b.type],f.cell_of(id),b.total102,b.sent102,overview_status(f,id)],id)
	if menu.item_count==1: menu.add_separator("Пока нет производственных дворов")

func go_to(id):
	var f=ref.get_ref()
	refresh(f.host.get_ref(),f)
	if id in ids and id in f.buildings: visit(ids.find(id))

func setup(h,f,layout):
	ref=weakref(f)
	var row=HBoxContainer.new()
	layout.add_child(row)
	f.diet.rows.append(row)
	row.alignment=BoxContainer.ALIGNMENT_CENTER
	var minerals=HBoxContainer.new()
	layout.add_child(minerals)
	f.diet.rows.append(minerals)
	minerals.alignment=BoxContainer.ALIGNMENT_CENTER
	minerals.hide()
	var banks=HBoxContainer.new()
	layout.add_child(banks)
	f.diet.rows.append(banks)
	banks.alignment=BoxContainer.ALIGNMENT_CENTER
	banks.hide()
	summary=MenuButton.new()
	summary.text="Сводка дворов ▾"
	summary.tooltip_text="Выпуск, отгрузка и причины простоя. Выберите двор для осмотра."
	banks.add_child(summary)
	h.button(banks," Хозяйство ",func(): f.local125.open())
	h.button(row," Склад · 240 ",f.choose.bind(h,"warehouse")).tooltip_text="Городской склад · 2×2 · %d места · "%f.Warehouse.CAP+f.yard.text_of(f.yard.SITES.warehouse)
	summary.about_to_popup.connect(populate)
	summary.get_popup().id_pressed.connect(go_to)
	for k in f.Works.SITES:
		if k in f.Works.NEW or k in ["forge","flax","joiner"]: continue
		var btn=h.button(banks if k in ["claybank","sand","salt","forge","pit"] else minerals if k in f.Works.MINES else row," %s · %d "%[f.names[k],f.market.PRICES94[k]],f.choose.bind(h,k))
		btn.tooltip_text="2×2 · "+f.yard.text_of(f.yard.SITES[k])+"\n"+", ".join(f.Works.JOBS[k])
		if k in f.Works.MINES: btn.tooltip_text+="\nG — перейти к свободной площадке"
	row.hide()
	bar=HBoxContainer.new()
	layout.add_child(bar)
	bar.alignment=BoxContainer.ALIGNMENT_CENTER
	h.button(bar," ‹ ",jump.bind(h,f,-1))
	pick=OptionButton.new()
	bar.add_child(pick)
	pick.item_selected.connect(visit)
	h.button(bar," ›   F6 ",jump.bind(h,f,1))
	plan=OptionButton.new()
	bar.add_child(plan)
	plan.item_selected.connect(order)
	more120=h.button(bar," Запасы › ",next_page120)
	mode119=h.button(bar,"Приём и выдача",toggle119)
	orders_panel=preload("res://view/orders121.gd").new()
	orders_panel.setup(h,f)
	orders_button=h.button(bar," Заказы ",orders_panel.open_site)
	clay_button=h.button(bar," Глина → ",next_clay)
	clay_button.tooltip_text="Перейти к следующему карьеру, гончарной, кирпичному двору или складу"
	invest125=h.button(bar," Внести 200 ₪ ",invest)
	invest125.tooltip_text="Перевести из казны 200 ₪ на закупки выбранного предприятия"
	bar.hide()

func invest():
	var f=ref.get_ref()
	if f.selected not in f.buildings: return
	var b=f.buildings[f.selected]
	if f.market.data.treasury<200: return
	f.market.data.treasury-=200
	b.cash+=200
	b.capital98=maxi(b.cash,b.capital98)
	f.due=0.

func next_page120():
	var f=ref.get_ref()
	if f.Warehouse.is_store(f,f.selected):
		var n=f.Warehouse.contents(f.buildings[f.selected]).size()
		page120=(page120+1)%maxi(1,ceili(n/6.))
		f.due=0.

func toggle119():
	var f=ref.get_ref()
	var b=f.buildings.get(f.selected)
	if b and b.type=="warehouse":
		b.drain119=not b.get("drain119",false)
		f.due=0.

func next_clay():
	var f=ref.get_ref()
	refresh(f.host.get_ref(),f)
	var chain=[]
	for kind in ["claybank","pottery","kilns","warehouse"]:
		for id in ids:
			if f.buildings[id].type==kind: chain.append(id)
	if chain: go_to(chain[(chain.find(f.selected)+1)%chain.size()])

func order(i):
	var f=ref.get_ref()
	if current not in f.buildings: return
	var b=f.buildings[current]
	b.mode104="" if not i else f.Works.JOBS[b.type][i-1]
	f.due=0.

func refresh(h,f):
	if not bar: return
	if last!=f.buildings.size() or ids.any(func(id):return id not in f.buildings):
		current=-1
		last=f.buildings.size()
		ids.clear()
		pick.clear()
		for k in f.Works.SITES.keys()+f.names.keys():
			for id in f.buildings:
				if f.buildings[id].type!=k or id in ids: continue
				ids.append(id)
				pick.add_item(("Рыночная площадь" if f.buildings[id].has("stalls126") else f.names[k])+"   "+str(f.cell_of(id)))
	bar.visible=h.mode==0 and not f.tools.visible and f.selected in ids
	if not bar.visible:
		orders_panel.hide()
		return
	orders_panel.refresh()
	pick.select(ids.find(f.selected))
	var b=f.buildings[f.selected]
	if current!=f.selected: page120=0
	more120.visible=b.type=="warehouse" and f.Warehouse.contents(b).size()>6
	invest125.visible=b.type not in f.Foreign.TYPES and b.type!="warehouse"
	invest125.disabled=f.market.data.treasury<200
	orders_button.visible=not f.Orders.products(f,b).is_empty()
	plan.disabled=f.Orders.manual(b)
	mode119.visible=b.type=="warehouse"
	if mode119.visible: mode119.text="Возобновить приём" if b.get("drain119",false) else "Только выдача"
	clay_button.visible=b.type in ["claybank","pottery","kilns","warehouse"]
	plan.visible=b.type in f.Works.SITES and b.type!="claybank"
	if plan.visible and (current!=f.selected or plan.item_count==0):
		plan.clear()
		plan.add_item("Заказ · по спросу")
		for k in f.Works.JOBS[b.type]: plan.add_item("Сначала · "+k)
	if plan.visible:
		plan.select(f.Works.JOBS[b.type].find(b.mode104)+1)
		for i in f.Works.JOBS[b.type].size():
			var info=batch_info(f,f.selected,f.Works.JOBS[b.type][i])
			plan.set_item_tooltip(i+1,info.line+"\n"+info.reason)
	current=f.selected

func jump(h,f,step):
	refresh(h,f)
	if not ids: return
	var idx=ids.find(f.selected)
	visit(posmod(idx+step,ids.size()) if idx>=0 else 0)

func visit(i):
	var f=ref.get_ref()
	var h=f.host.get_ref()
	var id=ids[i]
	if not id in f.models: return
	h.choose(0)
	f.tools.hide()
	for r in f.diet.rows: r.hide()
	h.rain89.selected=null
	f.selected=id
	f.due=0.
	var m=f.models[id]
	var o=h.land.orbit
	h.land.follow_bird=false
	h.land.offset89=.23
	o.goal_target=m.to_global(Vector3(0,.23,.13))
	o.goal_yaw=m.rotation.y-PI*.25+.24
	o.goal_dist=4.85 if f.side(m.kind)==2 else 6.5
	o.goal_tilt=.76
	if m.kind in f.Works.MINES:
		o.goal_dist=5.65
		o.goal_tilt=.91
		o.goal_target=m.to_global(Vector3(0,.32,.04))
	if m.kind=="warehouse":
		o.goal_dist=6.5
		o.goal_tilt=.47
		o.goal_target=m.to_global(Vector3(0,.48,.18))
	if m.kind=="hides":
		o.goal_yaw=m.rotation.y-PI*.25-.81
		o.goal_tilt=1.06
	o.snap()
	refresh(h,f)
