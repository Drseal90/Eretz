extends RefCounted
const LIMIT=12
var water=preload("res://sim/water108.gd").new()
const R=preload("res://sim/rain89.gd")
var food=preload("res://sim/food91.gd").new()
var occupied={}
var units={}
var maps={}
var reach={}
var current=Vector2i(15,20)
var show=false
var ghost={}
var projected={}
var last=null
var timer=0.
var dock
var status
var active=[]
var toggle

func terrain(h):
	for patch in h.land._land.get_children():
		if not patch.has_meta("patch90") or patch.is_queued_for_deletion(): continue
		var a=patch.get_meta("patch90")
		var rect=Rect2i(a[0],a[1],a[2],a[3])
		var gaps=[]
		for c in units:
			var gap=rect.intersection(Rect2i(c*5-Vector2i(3,3),Vector2i(11,11)))
			if gap.has_area(): gaps.append(gap)
		if patch.get_meta("holes",[])==gaps: continue
		patch.set_meta("holes",gaps)
		if gaps.is_empty():
			patch.mesh=a[4]
			continue
		var arrays=a[4].surface_get_arrays(0)
		var ids=arrays[Mesh.ARRAY_INDEX]
		var cuts=[]
		for gap in gaps:
			for y in range(gap.position.y,gap.end.y):
				var start=((y-a[1])*a[2]+gap.position.x-a[0])*6
				cuts.append(Vector2i(start,start+gap.size.x*6))
		cuts.sort()
		var result=PackedInt32Array()
		var at=0
		for cut in cuts:
			result.append_array(ids.slice(at,cut.x))
			at=cut.y
		result.append_array(ids.slice(at))
		arrays[Mesh.ARRAY_INDEX]=result
		patch.mesh=ArrayMesh.new()
		patch.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)

func sync(h):
	var sites=h.homes.life.shared89.basins
	for c in units.keys():
		if c in sites: continue
		units[c].collect_root.queue_free()
		units.erase(c)
		for i in h.homes.area(c-Vector2i.ONE,4):
			occupied.erase(i)
			if i in h.homes.taken: continue
			if i not in h.clearing.cleared: h.clearing.show_cell(i,true)
			if not h.m.net.has_point(i): h.m.open_cell(i)
	for c in sites:
		if not units.has(c):
			var unit=h.rain89.get_script().new()
			unit.build_public(h,c)
			units[c]=unit
		for i in h.homes.area(c-Vector2i.ONE,4):
			occupied[i]=c
			h.clearing.show_cell(i,false)
			if h.m.net.has_point(i): h.m.net.remove_point(i)
			h.m.cells.erase(i)
	if not current in units and units: current=units.keys()[0]
	if h.homes.life.shared89.has("food"): food.sync(h)
	terrain(h)
	refresh(h)
	h.m.dirty=true

func flood(h,site):
	var root=site+Vector2i(0,2)
	var found={}
	if not h.w.in_bounds(root): return found
	var id=h.w.index_of(root)
	if h.m.level(id)<2 or not h.m.net.has_point(id): return found
	found[root]=[0,root]
	var todo=[root]
	var k=0
	while k<todo.size():
		var p=todo[k]
		k+=1
		if found[p][0]>=LIMIT: continue
		var i=h.w.index_of(p)
		for j in h.m.net.get_point_connections(i):
			if h.m.level(j)<2: continue
			var q=h.w.cell_of(j)
			if q in found: continue
			found[q]=[found[p][0]+1,p]
			todo.append(q)
	return found

func refresh(h):
	water.reset(h)
	food.trade.pending=true
	maps.clear()
	reach.clear()
	for site in units:
		maps[site]=flood(h,site)
		for c in h.homes.plots:
			var door=h.homes.life.entrance(c)
			if door in maps[site]: reach[c]=true
	for c in h.homes.life.families:
		var s=h.homes.life.families[c].get("rain89",{})
		if not s.has("trip") or s.trip.domestic: continue
		var t=s.trip
		if not t.site in maps or (not t.drawn and (not h.homes.life.entrance(c) in maps[t.site] or t.route.any(func(p): return h.m.level(h.w.index_of(p))<2))):
			if t.drawn: R.deliver(s)
			else: s.erase("trip")
	for a in h.rain89.walkers.duplicate():
		if not a.state.has("trip") or not is_same(a.state,h.homes.life.families.get(a.home,{}).get("rain89")): h.rain89.remove_carrier(a)
	last=null

func nearest(h,c,need):
	var urgent=R.drinking(h.homes.life.families[c].rain89)<10.
	return water.choose(h,[h.homes.life.entrance(c)],need,4 if urgent else 3)

func route(h,c,t):
	var p=h.homes.life.entrance(c)
	var field=maps[t.site]
	t.origin=units[t.site].collect_root.position
	t.route=[p]
	while field[p][0]>0:
		p=field[p][1]
		t.route.append(p)
	return t.route.map(func(q): return h.ground(h.w.index_of(q)))

func plan(h,c):
	var q=h.homes.check(c-Vector2i.ONE,4,null)
	for i in q.ids:
		if q.height-h.ground(i).y>.19 and q.error=="": q.error="Нужна ровная площадка"
	return q

func change(h,c,remove):
	var sites=h.homes.life.shared89.basins
	if not remove:
		var q=plan(h,c)
		if q.error!="":
			h.hint.text=q.error
			return
	var price=0 if remove else food.market.PRICES94.basin
	var bill=food.yard.HOMES[0] if remove else food.yard.quote(food.yard.SITES.basin)
	if not food.yard.pay(price,bill):
		h.hint.text=food.yard.refusal(price,bill)
		return
	h.builder.history.append({basin=c,materials=bill,old=sites.get(c),bill=price})
	if h.builder.history.size()>32: h.builder.history.pop_front()
	if remove: sites.erase(c)
	else:
		sites[c]=R.fresh()
		current=c
	sync(h)
	h.hint.text="Водозапасник снесён" if remove else "Построен · наполняется от дождя"

func undo(h,edit):
	food.yard.undo(edit.bill,edit.materials)
	var sites=h.homes.life.shared89.basins
	if edit.old: sites[edit.basin]=edit.old
	else: sites.erase(edit.basin)
	sync(h)
	h.hint.text="Изменение водозапасника отменено"

func input(h,e):
	if not e is InputEventMouseButton or not e.pressed: return false
	if e.button_index==MOUSE_BUTTON_RIGHT and h.mode!=0:
		h.choose(0)
		return true
	if e.button_index!=MOUSE_BUTTON_LEFT: return false
	var c=h.land.pick(e.position)
	if not h.w.in_bounds(c): return h.mode in [8,9]
	var i=h.w.index_of(c)
	if food.input(h,c,i): return true
	if h.mode==8:
		change(h,c,false)
		return true
	if h.mode==6:
		if i in occupied: change(h,occupied[i],true)
		elif i in h.homes.taken:
			h.homes.apply({rank=0,old=h.homes.taken[i],error=""})
			refresh(h)
			h.hint.text="Дом снесён"
		elif h.m.level(i)>=3:
			var q=h.builder.quote(h.m,i,i,0)
			h.hint.text="Дорога снята" if h.builder.apply(h.m,q) else q.error
			refresh(h)
		else: return false
		return true
	if h.mode==0:
		if i in occupied:
			current=occupied[i]
			food.selected=null
			food.districts105=false
			food.market.expanded=false
			h.rain89.selected=null
			show=true
			return true
		if i in h.homes.taken:
			h.rain89.selected=h.homes.taken[i]
			food.due=0.
			return true
	return false
func setup(h):
	dock=PanelContainer.new()
	var skin=StyleBoxFlat.new()
	skin.bg_color=Color("10292af4")
	skin.set_corner_radius_all(10)
	skin.set_content_margin_all(11)
	dock.add_theme_stylebox_override("panel",skin)
	h.add_child(dock)
	dock.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	dock.grow_horizontal=Control.GROW_DIRECTION_BOTH
	dock.grow_vertical=Control.GROW_DIRECTION_BEGIN
	dock.offset_bottom=-14
	var layout=VBoxContainer.new()
	dock.add_child(layout)
	var row=HBoxContainer.new()
	row.alignment=BoxContainer.ALIGNMENT_CENTER
	layout.add_child(row)
	active.append([h.button(row," Обзор ",h.choose.bind(0)),0])
	active.append([h.button(row," Дорога ",h.material.bind(3)),5])
	for entry in [[1," Дом I "],[8," Повысить "]]:
		var b=h.button(row,entry[1],h.homes.select.bind(entry[0]))
		b.tooltip_text="Дом I · 120 ₪ из казны" if entry[0]==1 else "Выберите дом. Сбережения семьи останутся у неё."
		active.append([b,7,entry[0]])
	active.append([h.button(row, "Водозапасник",h.choose.bind(8)),8])
	h.button(row," Община ",func():
		if food.community.visible: food.community.close()
		else: food.community.open()
	).tooltip_text="Учреждения и дворы отдыха · Shift+7"
	food.menu(h,row,layout)
	active.append([h.button(row," Снос ",h.choose.bind(6)),6])
	toggle=h.button(row," Зона воды ",toggle_water.bind(h))
	h.button(row," Отмена ",h.undo_build)
	h.button(row, "Пауза / ▶",func(): h.rate=1 if h.rate==0 else 0)
	h.button(row," F5 ",h.save).tooltip_text="Сохранить"
	h.button(row," F9 ",h.restore).tooltip_text="Загрузить"
	for btn in row.get_children():
		if btn is Button: btn.text=btn.text.strip_edges()
	status=Label.new()
	status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_color_override("font_color",Color("ffe3b0"))
	status.clip_text=true
	layout.add_child(status)
	h.overlay.draw.connect(draw.bind(h))
	h.land.cover_rebuilt.connect(refresh_cover.bind(h))
	h.m.stock+=1000
	food.setup(h)

func toggle_water(h):
	show=not show
	if show:
		h.choose(0)
		food.selected=null
		food.districts105=false
		food.market.expanded=false
		h.rain89.selected=null
	food.due=0.

func refresh_cover(h):
	for i in occupied: h.clearing.show_cell(i,false)
	for i in h.homes.taken: h.clearing.show_cell(i,false)
	terrain(h)

func preview(h,hover):
	ghost={}
	projected={}
	if hover==null or not h.w.in_bounds(hover): return
	ghost=plan(h,hover)
	ghost.site=hover
	if ghost.error=="": ghost.error=food.yard.refusal(food.market.PRICES94.basin,food.yard.quote(food.yard.SITES.basin))
	ghost.served=0
	if ghost.error!="": return
	projected=flood(h,hover)
	for home in h.homes.plots:
		if h.homes.life.entrance(home) in projected: ghost.served+=1

func tick(h,delta):
	var hover=h.land.pick(h.get_viewport().get_mouse_position()) if h.mode==8 and not h.get_viewport().gui_get_hovered_control() else null
	if h.mode==8 and (last==null or last[0]!=hover or last[1]!=8): timer=0.
	timer-=delta
	if timer<=0.:
		timer=.15
		if h.m.dirty or h.homes.dirty: refresh(h)
		if h.mode==8: preview(h,hover)
		for item in active:
			item[0].modulate=Color("7fffd4") if h.mode==item[1] and (item.size()<3 or h.homes.level==item[2]) else Color.WHITE
		toggle.modulate=Color("7fffd4") if show else Color.WHITE
		var tip=h.hint.text
		if h.mode==0 and tip=="Обзор": tip="Shift+8 вуз · Shift+7 община · Shift+6 жители · Shift+3 вода · Shift+5 рудники · F10 районы · F6 дворы · 6 рынок · 7 дом · 0 гончары · Shift+0 ткачи"
		if h.mode==5: tip=h.info.text+"   ·   Shift меняет поворот"
		if h.mode==7: tip=h.info.text
		if h.mode==6: tip="ЛКМ по дому, дороге или чаше   ·   Рамка для расчистки"
		if h.mode==8:
			tip="400 ₪   ·   Наведите на участок   ·   Голубая зона — предел в %d клеток от входа"%LIMIT
			if ghost:
				var result="Нет дороги у входа" if projected.is_empty() else "Домов в зоне %d из %d"%[ghost.served,h.homes.plots.size()]
				tip="400 ₪ · "+food.yard.text_of(food.yard.SITES.basin)+" · %d кл. · "%LIMIT+(ghost.error if ghost.error!="" else result)
		if show and h.mode==0 and h.hint.text=="Обзор": tip="12 клеток по дороге от ступеней   ·   Зелёный — в зоне выбранной чаши   ·   Оранжевый — вне зоны"
		status.text=("ПАУЗА    ·    " if h.rate==0 else "×%d  Shift+1   ·   "%h.rate)+tip+("    ·    ПКМ выйти" if h.mode else "")
	var state=[hover,h.mode,current,show,h.land.camera.global_transform,h.get_viewport().size]
	if last==state: return
	last=state
	if h.mode!=8: ghost={}
	h.overlay.queue_redraw()

func tile(h,c,color):
	if not h.w.in_bounds(c): return
	var p=h.ground(h.w.index_of(c))
	var poly=PackedVector2Array()
	for d in [Vector3(-.46,0,-.46),Vector3(.46,0,-.46),Vector3(.46,0,.46),Vector3(-.46,0,.46)]:
		if h.land.camera.is_position_behind(p+d): return
		poly.append(h.land.camera.unproject_position(p+d))
	h.overlay.draw_colored_polygon(poly,color)

# Предел пути по четырём направлениям. Реальное снабжение вычисляет flood.
func envelope(h,entry):
	var camera=h.land.camera
	var points={}
	var edges=PackedVector2Array()
	var corners=[Vector2i.ZERO,Vector2i.RIGHT,Vector2i.ONE,Vector2i.DOWN]
	var sides=[Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
	for y in range(-LIMIT,LIMIT+1):
		var span=LIMIT-absi(y)
		for x in range(-span,span+1):
			var cell=entry+Vector2i(x,y)
			if not h.w.in_bounds(cell): continue
			var poly=PackedVector2Array()
			for d in corners:
				var key=cell+d
				if not points.has(key):
					var pos=Vector3(key.x,h.land.relief.height_at(Vector2(key))*h.land.RISE+.035,key.y)
					points[key]=null if camera.is_position_behind(pos) else camera.unproject_position(pos)
				if points[key]==null: break
				poly.append(points[key])
			if poly.size()!=4: continue
			h.overlay.draw_colored_polygon(poly,Color("56caff2c"))
			for k in 4:
				var other=cell+sides[k]
				var offset=other-entry
				if absi(offset.x)+absi(offset.y)>LIMIT or not h.w.in_bounds(other):
					edges.append(poly[k])
					edges.append(poly[(k+1)%4])
	if not edges.is_empty():
		h.overlay.draw_multiline(edges,Color("123c5088"),4.)
		h.overlay.draw_multiline(edges,Color("91e6ffed"),2.)

func draw(h):
	if not show and h.mode!=8: return
	var site=ghost.get("site",current)
	var field=projected if ghost else maps.get(site,{})
	if h.mode==8 and not ghost: return
	if ghost: envelope(h,site+Vector2i(0,2))
	for c in field: tile(h,c,Color("14e2b4b0"))
	if ghost:
		for i in ghost.ids: tile(h,h.w.cell_of(i),Color("69ffbf99") if ghost.error=="" else Color("ff68589a"))
	if ghost or site in maps: tile(h,site+Vector2i(0,2),Color("ffd464cc"))
	for id in food.buildings:
		if not water.needs_water(food,id): continue
		var pt=food.models[id].position+Vector3.UP*.72
		if h.land.camera.is_position_behind(pt): continue
		var linked=false
		for i in food.Roads.access(food,food.building_cells(id)):
			if food.cell_of(i) in field: linked=true; break
		var screen=h.land.camera.unproject_position(pt)
		h.overlay.draw_rect(Rect2(screen-Vector2(6,6),Vector2(12,12)),Color("10292a"))
		h.overlay.draw_rect(Rect2(screen-Vector2(4,4),Vector2(8,8)),Color("79ffba") if linked else Color("ff9964"))
	for c in h.homes.plots:
		var door=h.homes.life.entrance(c)
		var p=h.homes.nodes[c].position+Vector3.UP*.55
		if h.land.camera.is_position_behind(p): continue
		var screen=h.land.camera.unproject_position(p)
		h.overlay.draw_circle(screen,7,Color("10292a"))
		h.overlay.draw_circle(screen,5,Color("79ffba") if door in field else Color("ff9964"))
