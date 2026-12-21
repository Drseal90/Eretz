extends RefCounted
var bar
var pick
var plan
var ref
var last=-1
var ids=[]
var current=-1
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
	for k in f.Works.SITES:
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
	bar.hide()

func order(i):
	var f=ref.get_ref()
	if current not in f.buildings: return
	var b=f.buildings[current]
	b.mode104="" if not i else f.Works.JOBS[b.type][i-1]
	f.due=0.

func refresh(h,f):
	if not bar: return
	if last!=f.buildings.size() or ids.any(func(id):return id not in f.buildings):
		last=f.buildings.size()
		ids.clear()
		pick.clear()
		for k in f.Works.SITES.keys()+f.names.keys():
			for id in f.buildings:
				if f.buildings[id].type!=k or id in ids: continue
				ids.append(id)
				pick.add_item(f.names[k]+"   "+str(f.cell_of(id)))
	bar.visible=h.mode==0 and not f.tools.visible and f.selected in ids
	if not bar.visible: return
	pick.select(ids.find(f.selected))
	var b=f.buildings[f.selected]
	plan.visible=b.type in f.Works.SITES
	if plan.visible and (current!=f.selected or plan.item_count==0):
		plan.clear()
		plan.add_item("Заказ · по очереди")
		for k in f.Works.JOBS[b.type]: plan.add_item("Сначала · "+k)
	if plan.visible: plan.select(f.Works.JOBS[b.type].find(b.mode104)+1)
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
	if m.kind=="hides":
		o.goal_yaw=m.rotation.y-PI*.25-.81
		o.goal_tilt=1.06
	o.snap()
	refresh(h,f)

