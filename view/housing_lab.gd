extends RefCounted
const Model=preload("res://view/home_model.gd")
const T=preload("res://sim/terrain.gd")
const NAMES=["","Палатка","Глинобитный дом","Каменный дом со двором","Двухэтажный дом","Двухэтажный дом со двором","Дом аристократов","Дворец"]
const ROMAN=["","I","II","III","IV","V","VI","VII"]
var host
var plots={}
var taken={}
var nodes={}
var life=preload("res://view/district.gd").new()
var level=1
var orientation=-1
const Plans=preload("res://view/plans59.gd")
var chooser=OptionButton.new()
var choice_row=HBoxContainer.new()
var requested=-1
var choice_key=0
func fill_choices(l,k,existing):
	var current=l if existing else -l
	if choice_key==current:
		chooser.select(k if existing else k+1)
		choice_row.visible=true
		return
	choice_key=current
	chooser.clear()
	if not existing: chooser.add_item("Авто · по участку")
	for j in Plans.NAMES[l].size(): chooser.add_item(Plans.label(l,j))
	chooser.select(k if existing else k+1)
	choice_row.visible=true
func pick_plan(index):
	if level==10 and life.selected in plots:
		var c=life.selected
		if life.families[c].plan==index: return
		life.remember()
		life.families[c].plan=index
		nodes[c].queue_free()
		create(check(c,plots[c],null))
		life.pending=true
		life.refresh()
	elif level in [1,2,3,4,5,6,7]: requested=index-1
func next_plan(step):
	if not choice_row.visible or chooser.item_count<1: return
	var index=posmod(chooser.selected+step,chooser.item_count)
	chooser.select(index)
	pick_plan(index)
var buttons=[]
var preview={}
var root=Node3D.new()

func setup(h):
	host=weakref(h)
	init_visual()
	h.land.add_child(root)
	var row=HBoxContainer.new()
	var title=Label.new()
	title.text="Дома"
	row.add_child(title)
	h.box.add_child(row)
	for l in range(1,10):
		var b=h.button(row,ROMAN[l] if l<=7 else ("↑" if l==8 else "Снести"),select.bind(l))
		b.custom_minimum_size.x=30
		b.tooltip_text=label(l) if l<=7 else ("Повысить уровень" if l==8 else "Снести дом")
		buttons.append(b)
	h.box.add_child(choice_row)
	h.button(choice_row,"◀",next_plan.bind(-1))
	choice_row.add_child(chooser)
	chooser.custom_minimum_size.x=317
	chooser.item_selected.connect(pick_plan)
	h.button(choice_row,"▶  V",next_plan.bind(1))
	choice_row.hide()
	life.setup(self,h)
	h.land.cover_rebuilt.connect(hide_cover)

func hide_cover():
	for i in life.reserved: host.get_ref().clearing.show_cell(i,false)
	for i in taken: host.get_ref().clearing.show_cell(i,false)

const SIDES=[0,2,2,3,3,3,4,5]
func size(l): return SIDES[l]
func label(l): return "%s · %s · %d×%d" % [ROMAN[l],NAMES[l],size(l),size(l)]

func select(l):
	level=l
	orientation=-1
	requested=-1
	host.get_ref().choose(7)

func update_mode(active):
	choice_row.hide()
	if active and level<=7: fill_choices(level,requested,false)
	preview={}
	for j in buttons.size():
		buttons[j].modulate=Color("ffcf78") if active and level==j+1 else Color.WHITE
	if active:
		host.get_ref().hint.text=label(level) if level<=7 else ("Повысить уровень дома" if level==8 else "Снести дом")

func area(c,l):
	var ids=[]
	var w=host.get_ref().w
	for y in size(l):
		for x in size(l):
			var p=c+Vector2i(x,y)
			if w.in_bounds(p): ids.append(w.index_of(p))
	return ids

func check(c,l,old):
	var h=host.get_ref()
	var ids=area(c,l)
	var q={origin=c,rank=l,old=old,ids=ids,error="",height=-INF}
	var low=INF
	if ids.size()!=size(l)*size(l): q.error="За границей карты"
	for i in ids:
		var p=h.w.cell_of(i)
		var y=h.ground(i).y
		low=minf(low,y)
		q.height=maxf(q.height,y)
		if h.w.beach_blocks(p): q.error=h.w.refusal89(p)
		elif h.quarter and h.port.inside(p): q.error="Здесь работает верфь"
		elif i in life.reserved and life.reserved[i]!=old: q.error="Место для будущего двора"
		elif h.rain89 and i in h.rain89.net.food.occupied: q.error="Здесь производство еды"
		elif h.rain89 and i in h.rain89.net.occupied: q.error="Здесь водозапасник"
		elif i in taken and taken[i]!=old: q.error="Здесь уже есть дом"
		elif h.w.terrain[i] in [T.SEA,T.WATER,T.SPRING,T.ROCK] or not h.w.is_free(p): q.error="Нужна свободная суша"
		elif h.m.level(i)>=2 or h.w.has_road(p) or i in h.m.bridges: q.error="Мешает дорога"
		for line in h.m.lines:
			if i in line.path: q.error="Участок пересекает маршрут"
		for job in h.m.jobs:
			if job[0]==i: q.error="Идёт укладка дороги"
	for i in ids:
		if h.w.unusable89(i):
			q.error=h.w.refusal89(h.w.cell_of(i))
			return q
	if q.height-low>.65: q.error="Слишком крутой склон"
	return q

func plan(c):
	var q=layout94(c)
	var h=host.get_ref()
	if h.rain89 and level!=10 and q.error=="": q.error=h.rain89.net.food.market.house_error(h,q)
	return q

func layout94(c):
	var h=host.get_ref()
	if level==10: return life.inspect(c)
	if level<=7:
		var candidate=check(c-Vector2i.ONE*floori(size(level)/2.0),level,null)
		candidate.turn=orientation if orientation>=0 else facing(candidate.origin,size(level))
		if requested>=0: candidate.plan=requested
		return candidate
	if not h.w.in_bounds(c) or h.w.index_of(c) not in taken: return {ids=[],error="Укажите дом"}
	var old=taken[h.w.index_of(c)]
	var l=plots[old]
	if level==9: return {ids=area(old,l),old=old,rank=0,error=""}
	if l==7: return {ids=area(old,l),error="Дворец уже достиг VII уровня"}
	if h.rain89 and not life.reserves.has(old):
		var d=life.families[old].turn
		var start=life.entrance(old)-doorstep(Vector2i.ZERO,size(l+1),d)
		var aligned=check(start,l+1,old)
		if aligned.error=="":
			aligned.turn=d
			return aligned
	if life.reserves.has(old) and size(l+1)>size(l): return check(life.reserves[old],l+1,old)
	var q=check(old,l+1,old)
	if size(l+1)>size(l):
		for shift in [Vector2i.LEFT,Vector2i.UP,Vector2i(-1,-1)]:
			if q.error=="": break
			q=check(old+shift,l+1,old)
	return q

func remove(c):
	var h=host.get_ref()
	life.drop(c)
	for i in area(c,plots[c]):
		taken.erase(i)
		if i not in h.clearing.cleared: h.clearing.show_cell(i,true)
		h.m.open_cell(i)
	nodes[c].queue_free()
	nodes.erase(c)
	plots.erase(c)
	dirty=true

const DIRECTIONS=[Vector2i.DOWN,Vector2i.RIGHT,Vector2i.UP,Vector2i.LEFT]
func doorstep(c,n,d):
	return c+[Vector2i(n/2,n),Vector2i(n,n/2),Vector2i(n/2,-1),Vector2i(-1,n/2)][d]
func facing(c,n,preferred=0):
	var h=host.get_ref()
	# Prefer a street opposite a neighbour's rear wall.
	for d in [preferred,0,1,2,3]:
		var p=doorstep(c,n,d)
		if not h.w.in_bounds(p) or h.m.level(h.w.index_of(p))<2: continue
		var back=doorstep(c,n,(d+2)%4)
		if not h.w.in_bounds(back): continue
		var neighbour=taken.get(h.w.index_of(back))
		if neighbour!=null and life.families[neighbour].get("turn",0)==(d+2)%4: return d
	for d in [preferred,0,1,2,3]:
		var p=doorstep(c,n,d)
		if h.w.in_bounds(p) and h.m.level(h.w.index_of(p))>=2: return d
	for d in [preferred,0,1,2,3]:
		var back=doorstep(c,n,(d+2)%4)
		if not h.w.in_bounds(back): continue
		var other=taken.get(h.w.index_of(back))
		if other!=null and life.families[other].get("turn",0)==(d+2)%4: return d
	return preferred
func put(q):
	var h=host.get_ref()
	var c=q.origin
	plots[c]=q.rank
	for i in q.ids:
		taken[i]=c
		h.clearing.show_cell(i,false)
		if h.m.net.has_point(i): h.m.net.remove_point(i)
		h.m.cells.erase(i)
	if not q.has("turn"): q.turn=facing(c,size(q.rank))
	if not q.has("plan"): q.plan=Plans.choose(h,self,c,q.rank,q.turn)
	create(q)
	life.add_home(c,q.rank)
	life.families[c].turn=q.turn
	life.families[c].plan=q.plan

func restore(data,state={}):
	for c in plots.keys(): remove(c)
	for c in data:
		var q=check(c,data[c],null)
		q.plan=state.get("families",{}).get(c,{}).get("plan",0)
		q.turn=state.get("families",{}).get(c,{}).get("turn",0)
		put(q)
	life.load_state(state)

func stop_trip94(h,c,f):
	if f.has("rain89") and f.rain89.has("trip"):
		if f.rain89.trip.drawn: h.rain89.R.deliver(f.rain89)
		else: f.rain89.erase("trip")
	for walker in h.rain89.walkers.duplicate():
		if walker.home==c: h.rain89.remove_carrier(walker)

func edit94(h,q):
	var food=h.rain89.net.food
	var m=food.market
	var reason=m.house_error(h,q)
	if reason!="":
		h.hint.text=reason
		return
	var cost=m.LEVEL_COST[q.rank]
	var bill=food.yard.quote(food.yard.HOMES[q.rank])
	if not food.yard.pay(cost,bill): return
	var old=life.families.get(q.old,{})
	var change={house94=true,materials=bill,bill=cost,old=q.old,rank=plots.get(q.old,0),new_rank=q.rank,site=q.get("origin"),reserve=life.reserves.get(q.old)}
	if q.old!=null:
		stop_trip94(h,q.old,old)
		change.before=old.duplicate(true)
		if not q.rank: m.close(food.pantry(old))
		remove(q.old)
	if q.rank:
		if not q.has("turn"): q.turn=facing(q.origin,size(q.rank),old.get("turn",0))
		put(q)
		life.inherit(q.origin,old)
		var f=life.families[q.origin]
		if old.has("rain89"): f.rain89=old.rain89
		change.family=food.pantry(f).uid
		h.rain89.selected=q.origin
		food.selected=null
	h.builder.history.append(change)
	if h.builder.history.size()>32: h.builder.history.pop_front()
	h.rain89.net.refresh(h)
	h.m.dirty=true
	h.clearing.end=-1
	food.due=0.

func undo94(h,e):
	var food=h.rain89.net.food
	var m=food.market
	var now={}
	var site=e.site
	if e.new_rank:
		for c in life.families:
			if life.families[c].get("pantry",{}).get("uid")==e.family:
				site=c
				now=life.families[c]
				break
		if not now or (e.old!=null and plots[site]!=e.new_rank):
			h.hint.text="Дом уже изменился"
			return
	if e.old!=null:
		var free=check(e.old,e.rank,site)
		if free.error!="":
			h.hint.text=free.error
			return
		if not now and m.data.reserve<e.before.pantry.cash:
			h.hint.text="Недостаточно средств в частном резерве"
			return
	if now:
		stop_trip94(h,site,now)
		if e.old==null: m.close(now.pantry)
		remove(site)
	if e.old!=null:
		var q=check(e.old,e.rank,null)
		q.plan=e.before.plan
		q.turn=e.before.turn
		put(q)
		var previous=e.before
		if now:
			previous.pantry=now.pantry
			if now.has("rain89"): previous.rain89=now.rain89
		else:
			var saved=previous.pantry.cash
			previous.pantry.cash=0
			m.fund(previous.pantry,saved)
		life.families[e.old]=previous
		if e.reserve!=null: life.lock_plot(e.old,e.reserve)
		h.rain89.selected=e.old
	food.yard.undo(e.bill,e.materials)
	h.builder.history.pop_back()
	h.m.dirty=true
	h.rain89.net.refresh(h)
	food.due=0.
	h.hint.text="Изменение дома отменено"

func apply(q):
	if q.error!="": return
	var h=host.get_ref()
	if q.rank:
		for i in q.ids:
			if h.w.beach_blocks(h.w.cell_of(i)): return
	if h.rain89:
		edit94(h,q)
		return
	life.remember()
	var inherited=life.families.get(q.old,{}).duplicate(true)
	if h.builder.history.size()>32: h.builder.history.pop_front()
	if q.old!=null:
		if h.rain89 and not q.rank and inherited.has("pantry"): h.rain89.net.food.market.close(inherited.pantry)
		remove(q.old)
	if q.rank:
		if not q.has("turn"): q.turn=facing(q.origin,size(q.rank),inherited.get("turn",0))
		put(q)
		life.inherit(q.origin,inherited)
	h.m.dirty=true
	h.clearing.end=-1

func handle(e):
	if not e is InputEventMouseButton or not e.pressed: return false
	var h=host.get_ref()
	if e.button_index==MOUSE_BUTTON_RIGHT: h.choose(0)
	elif e.button_index==MOUSE_BUTTON_LEFT:
		var q=plan(h.land.pick(e.position))
		if q.error!="":
			h.hint.text=q.error
		elif level==10: life.choose_home(q.old)
		elif not h.rain89 and q.old!=null and q.rank==6: life.offer(q)
		else: apply(q)
	else: return false
	return true

var lens65
func tick():
	var h=host.get_ref()
	if dirty:
		life.union58.rebuild(life)
		life.union58.share(life)
		contact()
		life.pending=true
	life.tick()
	update_range()
	root.visible=h.land.nature_mode
	if modern and not previous and active_range>=2 and h.visible and Input.is_key_pressed(KEY_ALT) and h.get_viewport().gui_get_hovered_control()==null:
		if not lens65:
			lens65=preload("res://view/lens65.gd").new()
			h.add_child(lens65)
		lens65.focus(self,h.land.camera,h.get_viewport().get_mouse_position())
	elif lens65: lens65.hide()
	if h.mode!=7: return
	preview={}
	if h.visible and h.get_viewport().gui_get_hovered_control()==null:
		preview=plan(h.land.pick(h.get_viewport().get_mouse_position()))
		h.info.text=preview.error
		if preview.error=="":
			h.info.text="ЛКМ · "+(label(preview.rank) if preview.rank else "Снести дом")
			if level<=7: h.info.text+=" · R фасад "+["↓","→","↑","←"][preview.turn]
			if level==10: h.info.text=life.describe(preview.old)
			elif preview.rank in [2,5,6] and preview.old==null:
				preview.future=life.options(preview.origin,preview.rank)
				h.info.text+=" · Рост "+str(preview.future.size())+"/4"
	else: h.info.text="ПКМ или Esc · Выйти"
	if h.rain89 and preview.has("rank") and preview.rank>0 and level!=10: h.info.text+="   ·   Казна −%d ₪"%h.rain89.net.food.market.LEVEL_COST[preview.rank]+" · "+h.rain89.net.food.yard.text_of(h.rain89.net.food.yard.quote(h.rain89.net.food.yard.HOMES[preview.rank]))
	h.overlay.queue_redraw()

func draw():
	if preview.is_empty(): return
	var tint=Color("77efad") if preview.error=="" and level!=9 else Color("ff7657")
	for q in preview.get("future",[]):
		for i in q.ids:
			if i not in preview.ids: host.get_ref().clearing.outline(i,Color("edce8277"))
	if preview.has("turn"):
		var entry=doorstep(preview.origin,size(preview.rank),preview.turn)
		var h=host.get_ref()
		if h.w.in_bounds(entry): h.clearing.outline(h.w.index_of(entry),Color("ffd569"))
	for i in preview.ids: host.get_ref().clearing.outline(i,tint)


var previous=false
var modern=false
var factory
var dust
var dirty=true
var cut=false
var neutral=false
const SITES=[null,Vector2i(8,16),Vector2i(11,16),Vector2i(14,15),Vector2i(18,15),Vector2i(22,15),Vector2i(26,14),Vector2i(31,13)]
func init_visual():
	if "--legacy" in OS.get_cmdline_user_args(): return
	if ResourceLoader.exists("res://view/dwellings.gdshader") and ResourceLoader.exists("res://view/dwellings.gd") and ResourceLoader.exists("res://view/residence.gd") and ResourceLoader.exists("res://view/harmony.gdshader"):
		factory=load("res://view/adaptive64.gd" if ResourceLoader.exists("res://view/adaptive64.gd") else "res://view/soft_home.gd")
		modern=factory!=null and factory.can_instantiate()
	if not modern: push_warning("ERETZ V3: fallback to 45")

func exhibit():
	var h=host.get_ref()
	if not plots.is_empty(): return
	for x in range(7,37):
		for y in range(15,20):
			var i=h.w.index_of(Vector2i(x,y))
			if h.clearing.eligible(i): h.clearing.set_cleared(i,true)
	var road=h.builder.quote(h.m,h.w.index_of(Vector2i(7,18)),h.w.index_of(Vector2i(36,18)),3)
	if road.error=="": h.builder.apply(h.m,road)
	else: push_warning(road.error)
	for l in range(1,8):
		var q=check(SITES[l],l,null)
		if q.error=="": put(q)
		else: push_warning(q.error)
	life.populate()
	h.builder.history.clear()
	h.m.dirty=true
	h.hint.text="Дома · Ctrl+F7 крыши · Ctrl+F8 стиль"

func refresh_models():
	for c in plots:
		nodes[c].queue_free()
		create(check(c,plots[c],null))
	dirty=true

func keys(event):
	if event is InputEventKey and event.pressed and not event.echo and not event.ctrl_pressed and event.keycode==KEY_V and host.get_ref().mode==7 and choice_row.visible:
		next_plan(-1 if event.shift_pressed else 1)
		return true
	if event is InputEventKey and event.pressed and not event.echo and not event.ctrl_pressed and event.keycode==KEY_R and host.get_ref().mode==7 and level<=7:
		orientation=(preview.get("turn",0)+1)%4
		return true
	if not event is InputEventKey or not event.pressed or event.echo or not event.ctrl_pressed: return false
	if event.keycode==KEY_F7 and modern:
		cut=not cut
		for n in nodes.values(): n.cutaway(cut)
		life.pending=true
	elif event.keycode==KEY_F8 and factory:
		previous=not previous
		factory=load("res://view/soft_home.gd" if previous or not ResourceLoader.exists("res://view/adaptive64.gd") else "res://view/adaptive64.gd")
		refresh_models()
	elif event.keycode==KEY_F6 and modern:
		neutral=not neutral
		refresh_models()
	else: return false
	return true

func create(q):
	var h=host.get_ref()
	var c=q.origin
	var node=factory.new() if modern else Model.new()
	root.add_child(node)
	node.rotation.y=q.get("turn",life.families.get(c,{}).get("turn",0))*PI*.5
	var half=size(q.rank)*.5
	node.position=Vector3(c.x+half,q.height+.06,c.y+half)
	if modern:
		var highest=q.height
		# Sample corners, entry and intermediate supports without changing placement rules.
		var lowest=highest
		for x in size(q.rank)*2+1:
			for z in size(q.rank)*2+1:
				var p=Vector2(c)+Vector2(x*.5,z*.5).clamp(Vector2.ONE*.08,Vector2.ONE*(half*2-.08))
				var y=h.land.relief.height_at(p)*h.land.RISE
				highest=maxf(highest,y)
				lowest=minf(lowest,y)
		node.position.y=highest+.009
		if highest-lowest>.65: push_warning("ERETZ: check steep site "+str(c))
		var variant=0 if neutral else q.get("plan",life.families.get(c,{}).get("plan",0))
		if previous: variant=variant%3
		node.set_meta("variant",variant)
		node.build(q.rank,size(q.rank),h.land,variant)
		node.cutaway(cut)
	else: node.build(q.rank,size(q.rank))
	nodes[c]=node
	dirty=true

var shade78
func contact():
	dirty=false
	var h=host.get_ref()
	var land=h.land
	var s=16
	var neighbours=Image.create(h.w.width,h.w.height,false,Image.FORMAT_R8)
	var img=Image.create(h.w.width*s,h.w.height*s,false,Image.FORMAT_RGBA8)
	if modern:
		for c in plots:
			var n=size(plots[c])
			var r=n*.5
			for dx in range(-2,n+2):
				for dz in range(-2,n+2):
					var cell=c+Vector2i(dx,dz)
					if not h.w.in_bounds(cell): continue
					var dist=Vector2(maxi(0,maxi(-dx,dx-n+1)),maxi(0,maxi(-dz,dz-n+1))).length()
					var coverage=maxf(neighbours.get_pixelv(cell).r,1.-smoothstep(.8,2.7,dist))
					neighbours.set_pixelv(cell,Color(coverage,0,0))
			var face=life.families[c].get("turn",0)
			var forward=Vector2(DIRECTIONS[face])
			var right=Vector2(forward.y,-forward.x)
			for j in range(n*s):
				for k in range(n*s):
					var delta=Vector2(k+.5,j+.5)/s-Vector2.ONE*r
					var x=delta.dot(right)
					var z=delta.dot(forward)
					var edge=minf(r-absf(x),r-absf(z))
					var rough=.03*sin(17*x+12*z)+.04*sin(9*x-6*z)
					var fade=smoothstep(.0,.33,edge+rough)
					var threshold=.12+.036*plots[c]
					var path=(1.-smoothstep(threshold,threshold+.24,absf(x)+rough))*smoothstep(-.4,.25,z)
					var yard=fade*(.64+.20*cos(3*x+z)+.09*sin(8*z-x))
					if plots[c]==1: yard*=.7
					img.set_pixel(c.x*s+k,c.y*s+j,Color(maxf(yard,path),maxf(fade,path),img.get_pixel(c.x*s+k,c.y*s+j).b))
			if not previous and nodes[c].get("feet")!=null:
				# Soft grounding follows the actual walls, not the square property.
				for foot in nodes[c].feet:
					var center=Vector2(c)+Vector2.ONE*r+right*foot.x+forward*foot.y
					var half=right.abs()*foot.z+forward.abs()*foot.w
					var lo=Vector2i((center-half-Vector2.ONE*.28)*s).max(Vector2i.ZERO)
					var hi=Vector2i((center+half+Vector2.ONE*.28)*s).min(img.get_size())
					for y in range(lo.y,hi.y):
						for x in range(lo.x,hi.x):
							var d=((Vector2(x+.5,y+.5)/s-center).abs()-half).max(Vector2.ZERO).length()
							if d>.255: continue
							var col=img.get_pixel(x,y)
							col.b=maxf(col.b,1.-smoothstep(.014,.255,d))
							img.set_pixel(x,y,col)
			# A short approach is painted only across free ground leading to a road.
			var mid=Vector2(c)+Vector2.ONE*r+forward*r
			for row in range(0,3):
				var p=doorstep(c,n,face)+DIRECTIONS[face]*row
				if not h.w.in_bounds(p): break
				var idx=h.w.index_of(p)
				if idx in taken or idx in h.trees or h.w.terrain[idx] in [T.SEA,T.WATER,T.ROCK,T.SPRING]: break
				if h.m.level(idx)<2 and not h.w.has_road(p): continue
				for y in row*s:
					for k in range(-7,8):
						var pixel=(mid*s+right*(k+.5)+forward*(y+.5)).floor()
						var px=int(pixel.x)
						var py=int(pixel.y)
						if px<0 or py<0 or px>=img.get_width() or py>=img.get_height(): continue
						var cell=Vector2i(px/s,py/s)
						var id=h.w.index_of(cell)
						if id in taken or id in h.trees or not h.w.is_free(cell) or h.w.terrain[id] in [T.SEA,T.ROCK,T.WATER,T.SPRING] or h.m.level(id)>=2: continue
						var path=1.-smoothstep(.09,.44,absf((k+.5)/s+.041*sin(y*.25)))
						img.set_pixel(px,py,Color(path,path,img.get_pixel(px,py).b))
				break
	if not shade78: shade78=ImageTexture.create_from_image(neighbours)
	else: shade78.update(neighbours)
	land._land_mat.set_shader_parameter("living_street",modern and not previous)
	if not dust: dust=ImageTexture.create_from_image(img)
	else: dust.update(img)
	for mat in [land._land_mat,land._grass_mat]:
		if mat:
			mat.set_shader_parameter("court_mask",dust)
			mat.set_shader_parameter("court_size",Vector2(h.w.width,h.w.height))


var active_range=-1
func update_range(force=false):
	if not modern or previous or nodes.is_empty(): return
	var h=host.get_ref()
	var cam=h.land.camera
	var height=h.get_viewport().get_visible_rect().size.y
	var span=cam.size if cam.projection==Camera3D.PROJECTION_ORTHOGONAL else h.land.orbit.span()
	var unit=height/maxf(.1,span)
	var goal=0
	if shade78:
		var distant=1.-smoothstep(8.,30.,unit)
		for mat in h.land._flora_mats.values():
			mat.set_shader_parameter("town_edge",shade78)
			mat.set_shader_parameter("town_fade",distant)
		h.land._land_mat.set_shader_parameter("overview78",distant)
	# Hysteresis prevents repeated switching when the user stops on a boundary.
	for edge in [46.,24.,12.5]:
		var threshold=edge
		if active_range>=0: threshold*=1.045 if active_range>goal else .955
		if unit<threshold: goal+=1
	if h.land.orbit.dist>=238.: goal=3
	if cut: goal=0
	if factory.map_material and not factory.map_dense:
		factory.map_dense=factory.map_material.duplicate()
		factory.map_dense.set_shader_parameter("crowded",1.)
	for mat in [factory.map_material,factory.map_dense]:
		if not mat: continue
		mat.set_shader_parameter("grain",h.land._noise_tex)
		if life.wear_texture: mat.set_shader_parameter("condition_map",life.wear_texture)
		mat.set_shader_parameter("distance_mix",1.-smoothstep(7.,26.,unit))
		mat.set_shader_parameter("wet",h.land.saturation)
		mat.set_shader_parameter("evening",smoothstep(9.,12.,h.elapsed)*(1.-smoothstep(14.,15.,h.elapsed)))
	if factory.silk: factory.silk.set_shader_parameter("distance_mix",1.-smoothstep(15.,49.,unit))
	if active_range==goal and not force: return
	active_range=goal
	for c in nodes:
		if force or not nodes[c].has_meta("density"):
			var dense=false
			var width=size(plots[c])
			for j in width:
				for offset in [Vector2i(j,-1),Vector2i(j,width),Vector2i(-1,j),Vector2i(width,j)]:
					if h.w.in_bounds(c+offset) and h.w.index_of(c+offset) in taken:
						dense=true
						break
				if dense: break
			nodes[c].set_meta("density",dense)
			for ch in nodes[c].reduced: ch.material_override=factory.map_dense if dense else factory.map_material
		var f=life.families[c]
		nodes[c].show_range(0 if plots[c]==7 and f.age<4 else goal,cut,f,true)
