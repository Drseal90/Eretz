extends CanvasLayer
const F=preload("res://sim/foreign123.gd")
const SEA="seaport"
const LAND="caravan123"
const SIZE=Vector2(1729,910)
const GOLD=Color("f6cf85")
const INK=Color("102827")
const MILK=Color("fff1ce")
const WATER=Color("87efff")
const ROAD=Color("ff9b48")
# Name, position, kind, import, export, waypoints from the player's coast
const PLACES=[
 ["Наш порт",Vector2(810,501),"Поселение","","",[]],
 ["Тир",Vector2(848,423),"Порт","Пурпур","Посуда",[[790,468],[811,424]]],
 ["Дамаск",Vector2(940,415),"Город","Руно","Корзина",[[842,494],[866,467],[896,454]]],
 ["Китион",Vector2(721,359),"Порт","Соль","Паруса",[[770,461],[729,416]]],
 ["Кносс",Vector2(249,327),"Город","Олово","Ткань",[[744,449],[561,403],[357,396],[288,364]]],
 ["Библ",Vector2(872,334),"Порт","Кедр","Кувшин",[[784,455],[823,359]]],
 ["Мемфис",Vector2(570,663),"Город","Лён","Посуда",[[795,594],[715,628],[658,642]]],
 ["Вавилон",Vector2(1375,542),"Город","Битум","Ткань",[[842,494],[896,454],[940,415],[1054,381],[1158,394],[1260,476]]],
 ["Ниневия",Vector2(1334,265),"Город","Серебряный слиток","Мебель",[[842,494],[896,454],[940,415],[944,297],[1060,237],[1210,241]]],
 ["Каркемиш",Vector2(1026,233),"Город","Дерево","Кожа",[[842,494],[896,454],[940,415],[944,297]]],
 ["Эцион-Гевер",Vector2(814,714),"Порт","Драгоценные камни","Паруса",[[840,550],[822,587],[829,654]]],
 ["Иерусалим",Vector2(837,559),"Город","Известняк","Светильник",[[822,537]]],
 ["Мегиддо",Vector2(844,489),"Город","Руно","Упряжь",[]],
 ["Газа",Vector2(781,594),"Город","Соль","Кувшин",[[800,560]]],
 ["Хеврон",Vector2(827,585),"Город","Шкура","Ткань",[[822,537],[836,563]]],
 ["Гива",Vector2(841,548),"Посёлок","Глина","Орудия",[[822,537]]],
 ["Иерихон",Vector2(854,553),"Посёлок","Соль","Корзина",[[840,550]]],
 ["Акко",Vector2(838,451),"Порт","Дерево","Верёвка",[[802,471]]],
 ["Сидон",Vector2(860,386),"Порт","Пурпур","Кувшин",[[789,461],[820,398]]],
 ["Беэр-Шева",Vector2(811,614),"Посёлок","Шкура","Посуда",[[800,560]]],
 ["Родос",Vector2(425,253),"Порт","Соль","Паруса",[[739,452],[541,371],[443,310]]]
]
const PORTS=[1,3,4,5,17,18,20]
var page=Control.new()
var texture
var font
var zoom=1.0
var center=SIZE/2
var scale_map=1.0
var viewport_box=Rect2()
var selected=-1
var pinned=false
var drag=false
var old_pause=false
var restore_3d=false
var routes_cache={}
var actions=[]
var pins=[]
var card=Rect2()
var show_routes=true
var customs
var partners={}
var reasons={}
var tick=0.0
var grace=0.0
var home=0
var args=OS.get_cmdline_user_args()

func _ready():
	layer=119
	process_mode=Node.PROCESS_MODE_ALWAYS
	add_to_group("atlas129")
	add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.draw.connect(paint)
	font=ThemeDB.fallback_font
	setup_scroll()

func open_map(from_handle=false):
	if not ready130 or page.visible: return
	use_roll=from_handle
	game._orbiting=false
	game._painting=false
	game._panning=false
	game._edge_armed=false
	zoom=1.
	center=SIZE/2
	if game.road_lab:
		for item in game.road_lab.get_children():
			if item is Control: old_tints[item]=item.modulate
	customs=get_tree().get_first_node_in_group("customs129")
	home=0 if "--quarter" in args else {"giva":15,"giva_relief":15,"hevron":14,"megiddo":12,"ierusalim":11,"etzion_gever":10}.get(get_parent().world.map_name,0)
	if customs: customs.f.supply_panel.hide()
	old_pause=get_tree().paused
	get_tree().paused=true
	selected=-1
	pinned=false
	page.show()
	sync_routes()
	start_motion(1)
	layout()
	page.queue_redraw()

func sync_routes():
	for k in [SEA,LAND]:
		var id=F.find(customs.f,k) if customs else -1
		var chosen="Тир" if k==SEA else "Дамаск"
		reasons[k]="Нет здания «"+F.TYPES[k]+"»" if customs else "Обзор миссии"
		if id>=0:
			chosen=customs.f.buildings[id].get("partner129",chosen)
			reasons[k]=F.reason(customs.f,id)
		partners[k]=1 if k==SEA else 2
		for i in PLACES.size():
			if PLACES[i][0]==chosen: partners[k]=i

func close_map():
	if direction<0 or not page.visible: return
	drag=false
	selected=-1
	pinned=false
	start_motion(-1)

func layout():
	var dim=get_viewport().get_visible_rect().size
	viewport_box=Rect2(0,60,dim.x,maxf(1,dim.y-106))
	scale_map=minf(dim.x/SIZE.x,viewport_box.size.y/SIZE.y)*zoom
	var half=(viewport_box.size/(2*scale_map)).min(SIZE/2)
	center=center.clamp(half,SIZE-half)
func pos(v): return viewport_box.get_center()+(v-center)*scale_map
func magnify(rate,anchor):
	var before=(anchor-viewport_box.get_center())/scale_map
	zoom=clampf(zoom*rate,1,10)
	layout()
	center+=before-(anchor-viewport_box.get_center())/scale_map
	layout()
	if not pinned: selected=-1

func _process(dt):
	if step_scroll(dt): return
	if not customs and get_tree().has_group("customs129"):
		customs=get_tree().get_first_node_in_group("customs129")
		sync_routes()
	tick+=dt
	grace-=dt
	if not pinned and selected>=0 and grace<=0:
		var cursor=page.get_local_mouse_position()
		if not card.grow(5).has_point(cursor) and hit(cursor)<0: selected=-1
	var motion=Vector2(int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A)),int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W)))
	if motion!=Vector2.ZERO:
		if zoom==1: zoom=1.35
		center+=motion.normalized()*dt*560/scale_map
		selected=-1
		pinned=false
	layout()
	page.queue_redraw()

func hit(p):
	var best=-1
	var dist=28.0
	for pin in pins:
		var d=p.distance_to(pin[0])
		if d<dist or pin[2].has_point(p) and best<0:
			best=pin[1]
			dist=d
	return best

func _input(e):
	if not ready130: return
	var key=e is InputEventKey and e.pressed and not e.echo
	var map_key=key and (e.physical_keycode==KEY_M or e.keycode==KEY_M) and not e.shift_pressed and not e.alt_pressed
	var mouse=e is InputEventMouseButton and e.pressed
	if not page.visible:
		if game.hud.is_typing() or get_viewport().gui_get_focus_owner() is LineEdit: return
		if e is InputEventMouseButton and e.button_index==1 and not e.pressed and handle_rect().has_point(e.position) and not game._painting:
			get_viewport().set_input_as_handled()
			return
		if map_key or (mouse and e.button_index==1 and handle_rect().has_point(e.position)):
			get_viewport().set_input_as_handled()
			open_map(not map_key)
		return
	get_viewport().set_input_as_handled()
	if direction:
		if map_key or (key and e.keycode==KEY_ESCAPE and direction>0):
			exit_trade=""
			direction=-direction
		return
	if map_key:
		close_map()
		return
	if e is InputEventKey and e.pressed:
		match e.keycode:
			KEY_ESCAPE: close_map()
			KEY_EQUAL,KEY_PLUS,KEY_KP_ADD: magnify(1.3,viewport_box.get_center())
			KEY_MINUS,KEY_KP_SUBTRACT: magnify(1/1.3,viewport_box.get_center())
			KEY_HOME: action("reset")
			KEY_LEFT: action("prev131")
			KEY_RIGHT: action("next131")
	if e is InputEventMouseMotion:
		if drag:
			center-=e.relative/scale_map
			layout()
		elif not pinned and not (selected>=0 and card.has_point(e.position)):
			var i=hit(e.position)
			if i>=0:
				selected=i
				grace=0.4
			elif grace<=0: selected=-1
	if not e is InputEventMouseButton: return
	if not e.pressed:
		if e.button_index in [1,2,3]: drag=false
		return
	if e.button_index==1 and e.double_click and hit(e.position)==home:
		close_map()
		return
	if e.button_index==4 and not (selected>=0 and card.has_point(e.position)) and zoom>=3. and pos(PLACES[home][1]).distance_to(e.position)<68:
		close_map()
		return
	if e.button_index in [4,5]:
		magnify(1.25 if e.button_index==4 else 0.8,e.position)
		return
	if e.button_index==1:
		for a in actions:
			if a[0].has_point(e.position):
				action(a[1])
				return
		if selected>=0 and card.has_point(e.position): return
		selected=hit(e.position)
		pinned=selected>=0
		if pinned: return
	drag=true
	pinned=false
	selected=-1

func kind(i): return SEA if i in PORTS else LAND
func action(key):
	match key:
		"close": close_map()
		"reset":
			zoom=1
			center=SIZE/2
			action("clear")
		"clear":
			selected=-1
			pinned=false
		"+","-": magnify(1.4 if key=="+" else 1/1.4,viewport_box.get_center())
		"prev131": choose_transition(posmod(variant_id-1,11))
		"next131": choose_transition((variant_id+1)%11)
		"routes": show_routes=not show_routes
		"home","focus":
			zoom=4 if key=="home" else maxf(zoom,6)
			center=PLACES[home if key=="home" else selected][1]
			action("clear")
		"trade":
			var k=kind(selected)
			close_map()
			exit_trade=k
		"assign":
			var k=kind(selected)
			var id=F.find(customs.f,k)
			if id>=0:
				customs.f.buildings[id].partner129=PLACES[selected][0]
				customs.f.buildings[id].special129=[PLACES[selected][4],PLACES[selected][3]]
				sync_routes()
				pinned=true
				show_routes=true
	layout()

func box(r,c,edge=Color.TRANSPARENT):
	page.draw_rect(r,c)
	if edge.a: page.draw_rect(r,edge,false,1)
func label(s,p,n,c,align=false,outline=0):
	var v=p
	if align: v.x-=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x/2
	if outline: page.draw_string_outline(font,v,s,HORIZONTAL_ALIGNMENT_LEFT,-1,n,outline,Color("231a10"))
	page.draw_string(font,v,s,HORIZONTAL_ALIGNMENT_LEFT,-1,n,c)
func button(x,y,w,s,id,active=false):
	var r=Rect2(x,y,w,33)
	var hot=r.has_point(page.get_local_mouse_position())
	box(r,GOLD if hot else Color("34554c") if active else Color("193633"),GOLD if hot or active else Color("857452"))
	label(s,Vector2(x+w/2,y+22),15,INK if hot else MILK,true)
	actions.append([r,id])
const STYLES=["Свиток","Два валика","Чернила писца","Над облаками","Песчаная буря","Солнечная печать","Плетёный папирус","Морской прилив","Мозаика","Звёздная ночь","Кромка огня"]
var variant_id=0
var pieces
var traffic=[]
const PREF="user://map131.cfg"

func choose_transition(which):
	variant_id=which
	var prefs=ConfigFile.new()
	prefs.set_value("map","transition",which)
	prefs.save(PREF)
	page.queue_redraw()

func prepare_traffic():
	var img=Image.load_from_file("res://fleet131.png")
	img.generate_mipmaps()
	pieces=ImageTexture.create_from_image(img)
	page.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var prefs=ConfigFile.new()
	if prefs.load(PREF)==OK: variant_id=clampi(prefs.get_value("map","transition",0),0,10)

# Маршрут задан в координатах мира и не зависит от масштаба карты.
func route_curve(i):
	var key=Vector2i(home,i)
	if routes_cache.has(key): return routes_cache[key]
	var p=PackedVector2Array([PLACES[home][1]])
	if home!=0: p.append(PLACES[0][1])
	for v in PLACES[i][5]: p.append(Vector2(v[0],v[1]))
	p.append(PLACES[i][1])
	var curve=Curve2D.new()
	curve.bake_interval=1.2
	for j in p.size():
		var handle=Vector2.ZERO
		if j>0 and j<p.size()-1:
			handle=p[j-1].direction_to(p[j+1])*minf(p[j-1].distance_to(p[j]),p[j].distance_to(p[j+1]))*.22
		curve.add_point(p[j],-handle,handle)
	routes_cache[key]=curve
	return curve

func route(i,active,preview=false):
	var curve=route_curve(i)
	var sea=kind(i)==SEA
	var c=Color("94edf1") if sea else Color("ffbd8b")
	if not active: c=MILK if preview else Color("e2ddd49a")
	var length=curve.get_baked_length()
	if length<1.: return
	var stride=(12. if active else 17.)/scale_map
	for j in ceili(length/stride):
		var mark=pos(curve.sample_baked(j*stride))
		if not viewport_box.has_point(mark): continue
		page.draw_circle(mark,2.4,Color("14221bd4"),true,-1,true)
		page.draw_circle(mark,1.65,c,true,-1,true)
	if active: traffic.append([curve,sea,length])

func paint_traffic():
	for row in traffic:
		var curve=row[0]
		var sea=row[1]
		var length=row[2]
		var size=clampf(31.+zoom*6.,36.,76.) if sea else clampf(19.+zoom*4.5,23.,51.)
		var count=clampi(int(length/235.)+1,1,3) if sea else 1
		var herd=1 if sea else clampi(int(length*scale_map/(size*1.65)),1,4)
		var spacing=minf(size*.97/scale_map,length*.18)
		var speed=16. if sea else 10.
		var lap=length+(herd-1)*spacing
		for n in count:
			var d=fposmod(tick*speed+lap*(.46+float(n)/count),2.*lap)
			var way=1 if d<lap else -1
			var lead=d if way==1 else 2.*lap-d
			for j in herd:
				var at=lead-way*j*spacing-((herd-1)*spacing if way<0 else 0.)
				if at<0 or at>length: continue
				var point=pos(curve.sample_baked(at))
				if not viewport_box.grow(size).has_point(point): continue
				var dir=curve.sample_baked(maxf(0,at-3)).direction_to(curve.sample_baked(minf(length,at+3)))*way
				var face=1 if dir.x>=0 else -1
				var opacity=clampf(minf(at,length-at)*scale_map/18.,0.,1.)
				var tint=Color(1,1,1,opacity)
				var phase=tick*(2.8 if sea else 6.2)+j*2.2+n
				var wake=dir.orthogonal()
				if sea:
					for side in [-1,1]:
						var last=point
						for step in range(1,14):
							var behind=at-way*size*step*.115/scale_map
							var pt=pos(curve.sample_baked(clampf(behind,0.,length)))+wake*side*(step*.017*size+sin(step*.77-phase)*1.4)
							page.draw_line(last,pt,Color(1.,.98,.82,opacity*(14-step)*.052),1.75,true)
							last=pt
				else:
					for k in 5:
						var life=fposmod(tick*1.7+k*.2,1.)
						page.draw_circle(point-dir*life*size*.9+Vector2(0,-life*6),size*(.03+life*.1),Color(.95,.74,.46,.39*(1.-life)*opacity))
				page.draw_set_transform(point,0,Vector2(1.,.19))
				page.draw_circle(Vector2.ZERO,size*.41,Color(.11,.065,.024,.52*opacity),true,-1,true)
				page.draw_set_transform(point+Vector2(0,sin(phase)*size*.032),sin(phase)*.042,Vector2(face,1))
				var half=pieces.get_width()/2.
				page.draw_texture_rect_region(pieces,Rect2(-size*.5,-size*.86,size,size),Rect2(0 if sea else half,0,half,pieces.get_height()),tint)
				page.draw_set_transform(Vector2.ZERO)

func settlement(i,occupied):
	var place=PLACES[i]
	var p=pos(place[1])
	if not viewport_box.grow(-9).has_point(p): return
	var hot=i==selected
	var own=i==home
	var village=place[2]=="Посёлок" and not own
	var r=(10 if village else 16)+(4 if hot else 0)
	var accent=GOLD if own or hot else WATER if i in PORTS else MILK
	page.draw_circle(p+Vector2(1,3),r+2,Color("20180988"))
	page.draw_circle(p,r+1,INK)
	page.draw_circle(p,r,Color("903c23") if own else Color("17414d") if i in PORTS else Color("503b29"))
	page.draw_arc(p,r-1,0,TAU,40,accent,2,true)
	if hot or own: page.draw_arc(p,r+4+sin(tick*4),0,TAU,40,GOLD,2,true)
	if village:
		box(Rect2(p+Vector2(-4,-2),Vector2(8,6)),accent)
		page.draw_colored_polygon([p+Vector2(-6,-2),p+Vector2(0,-7),p+Vector2(6,-2)],accent)
	elif i in PORTS and not own:
		page.draw_colored_polygon([p+Vector2(-10,3),p+Vector2(10,3),p+Vector2(5,8),p+Vector2(-6,8)],accent)
		page.draw_colored_polygon([p+Vector2(-1,-10),p+Vector2(-1,1),p+Vector2(-9,1)],accent)
		page.draw_colored_polygon([p+Vector2(1,-8),p+Vector2(8,1),p+Vector2(1,1)],accent)
	else:
		for x in [-9,4]: box(Rect2(p+Vector2(x,-6),Vector2(5,13)),accent)
		box(Rect2(p+Vector2(-5,-3),Vector2(10,10)),accent)
		box(Rect2(p+Vector2(-2,2),Vector2(4,5)),INK)
		for x in [-9,-6,4,7]: box(Rect2(p+Vector2(x,-8),Vector2(2,3)),accent)
	var n=16 if own or hot else 14
	var w=font.get_string_size(place[0],HORIZONTAL_ALIGNMENT_LEFT,-1,n).x+14
	var tag=Rect2()
	for offset in [Vector2(0,r+15),Vector2(-r-w/2-4,0),Vector2(r+w/2+4,0),Vector2(0,-r-15)]:
		var test=Rect2(p+offset-Vector2(w/2,12),Vector2(w,24))
		if not viewport_box.encloses(test): continue
		if occupied.any(func(other):return other.intersects(test)): continue
		tag=test
		occupied.append(tag)
		box(tag,Color("122520ee"),GOLD if own else Color.TRANSPARENT)
		label(place[0],tag.get_center()+Vector2(0,5),n,accent,true)
		break
	pins.append([p,i,tag])

func paint():
	var dim=page.size
	layout()
	pins.clear()
	actions.clear()
	box(Rect2(Vector2.ZERO,dim),INK)
	page.draw_texture_rect(texture,Rect2(pos(Vector2.ZERO),SIZE*scale_map),false)
	if zoom<2.8:
		for title in [["В Е Л И К О Е   М О Р Е",431,496],["Е Г И П Е Т",428,761],["А Р А В И Я",1174,685],["А С С И Р И Я",1260,161],["А Р А М",1030,327],["М А Л А Я   А З И Я",676,135]]:
			label(title[0],pos(Vector2(title[1],title[2])),18,Color("ffe6ac"),true,5)
	traffic.clear()
	var order=[home]
	for k in [SEA,LAND]:
		var i=partners[k]
		if show_routes: route(i,reasons[k]=="")
		if i not in order: order.append(i)
	if selected>=0 and selected!=home and selected not in order and show_routes: route(selected,false,true)
	for i in range(1,PLACES.size()):
		if i in order: continue
		var p=pos(PLACES[i][1])
		if order.any(func(j):return p.distance_to(pos(PLACES[j][1]))<38): continue
		order.append(i)
	var occupied=[]
	for i in order: occupied.append(Rect2(pos(PLACES[i][1])-Vector2(13,13),Vector2(26,26)))
	for i in order: settlement(i,occupied)
	paint_traffic()
	box(Rect2(0,0,dim.x,60),INK)
	box(Rect2(0,58,dim.x,2),GOLD)
	label("E R E T Z",Vector2(22,37),23,GOLD)
	if dim.x>1070:
		button(154,13,38,"‹","prev131")
		button(200,13,235,"%02d  ·  %s"%[variant_id,STYLES[variant_id]],"next131")
		button(443,13,38,"›","next131")
	var x=dim.x-612
	button(x,13,130,"Пути   "+("✓" if show_routes else "—"),"routes",show_routes)
	button(x+139,13,121,"К поселению","home")
	button(x+269,13,38,"−","-")
	button(x+314,13,88,"%d %%"%roundi(zoom*100),"reset")
	button(x+409,13,38,"+","+")
	button(x+458,13,137,"Вернуться  Esc","close")
	var y=dim.y-46
	box(Rect2(0,y,dim.x,46),INK)
	box(Rect2(0,y,dim.x,1),GOLD)
	label("WASD  ·  Обзор      Колесо  ·  Масштаб      ← →  ·  Эффект M",Vector2(20,y+29),15,MILK)
	if dim.x>970:
		label("●  Море",Vector2(dim.x-417,y+29),15,WATER)
		label("●  Суша",Vector2(dim.x-310,y+29),15,ROAD)
		label("┄  Путь не действует",Vector2(dim.x-201,y+29),15,MILK)
	if selected>=0: draw_card()

func draw_card():
	var i=selected
	var v=PLACES[i]
	var p=pos(v[1])
	var k=kind(i)
	var own=i==home
	var w=344
	var h=213
	var x=clampf(p.x+22 if p.x+22+w<page.size.x else p.x-w-22,3,page.size.x-w-3)
	var y=clampf(p.y-72,64,page.size.y-h-50)
	card=Rect2(x,y,w,h)
	box(Rect2(card.position+Vector2(4,6),card.size),Color("00000055"))
	box(card,INK,GOLD)
	label(v[0],Vector2(x+16,y+33),23,GOLD)
	button(x+w-46,y+9,35,"×","clear")
	label(("Ваше поселение" if own else v[2]+("   /   Морской путь" if k==SEA else "   /   Сухопутный путь")),Vector2(x+17,y+57),15,MILK)
	box(Rect2(x+16,y+69,w-32,1),Color("92764d"))
	if own:
		for j in 2:
			var a=[SEA,LAND][j]
			label(F.TYPES[a]+"   ·   "+PLACES[partners[a]][0],Vector2(x+16,y+90+j*38),14,GOLD)
			label(reasons[a] if reasons[a] else "Путь действует",Vector2(x+16,y+107+j*38),14,MILK)
		button(x+16,y+165,149,"Приблизить","focus")
		button(x+174,y+165,153,"В поселение","close")
	else:
		var id=F.find(customs.f,k) if customs else -1
		var chosen=partners[k]==i
		label("Предлагает   ·   "+v[3],Vector2(x+16,y+93),16,MILK)
		label("Покупает   ·   "+v[4],Vector2(x+16,y+116),16,MILK)
		label(reasons[k] if reasons[k] else "Путь действует" if chosen else "Сейчас выбран город "+PLACES[partners[k]][0],Vector2(x+16,y+146),14,GOLD)
		if id>=0 and not chosen: button(x+16,y+165,154,"Выбрать путь","assign")
		else: button(x+16,y+165,154,"Приблизить","focus")
		if customs: button(x+179,y+165,148,"Торговля","trade")

# The atlas owns the transition and consumes input until both cameras settle.
var paper_fx=ColorRect.new()
var tab=Control.new()
var audio=AudioStreamPlayer.new()
var slide=0.0
var direction=0
var use_roll=false
var peek=0.0
var exit_trade=""


var ready130=false
var old_tints={}
var game:
	get: return get_parent()

func setup_scroll():
	texture=ImageTexture.create_from_image(Image.load_from_file("res://sea131.png"))
	prepare_traffic()
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://view/unroll130.gdshader")
	mat.set_shader_parameter("atlas",texture)
	paper_fx.material=mat
	add_child(paper_fx)
	move_child(paper_fx,0)
	paper_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	paper_fx.mouse_filter=Control.MOUSE_FILTER_IGNORE
	paper_fx.hide()
	add_child(tab)
	tab.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tab.mouse_filter=Control.MOUSE_FILTER_IGNORE
	tab.draw.connect(draw_handle)
	add_child(audio)
	audio.stream=rustle()
	audio.volume_db=-12
	page.hide()
	for frame in 7: await get_tree().process_frame
	ready130=true
	tab.queue_redraw()
	if "--atlas" in args: open_map()

func rustle():
	var wav=AudioStreamWAV.new()
	wav.mix_rate=22050
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	var bytes=PackedByteArray()
	bytes.resize(44100)
	var rng=RandomNumberGenerator.new()
	rng.seed=130
	var low=0.
	var high=0.
	for n in 22050:
		var t=n/22050.
		var noise=rng.randf_range(-1.,1.)
		low=lerpf(low,noise,.044)
		high=lerpf(high,noise,.47)
		var flutter=.52+.16*sin(31*t)+.19*sin(63*t+5*sin(8*t))
		var sound=(high-low)*flutter*pow(sin(PI*t),1.6)
		sound+=.28*sin(700*t)*exp(-48*absf(t-.13))
		bytes.encode_s16(n*2,clampi(int(sound*26200),-32767,32767))
	wav.data=bytes
	return wav

func handle_rect():
	return Rect2(8,tab.size.y*.55-87,56+peek*15,174)

func draw_handle():
	if not ready130 or page.visible: return
	var r=handle_rect()
	var p=r.get_center()
	var width=39.+peek*15.
	var left=p.x-width*.5
	tab.draw_rect(Rect2(left+4,r.position.y+7,width+3,165),Color("1e0d0599"))
	tab.draw_texture_rect_region(texture,Rect2(left,r.position.y,width,174),Rect2(1662,0,66,910))
	for sign_y in [-1,1]:
		var y=p.y+sign_y*75
		for j in 3:
			tab.draw_line(Vector2(left-2,y+j*2),Vector2(left+width+2,y+j*2),[Color("5b3015"),GOLD,Color("8d5020")][j],2)
	tab.draw_rect(Rect2(left-2,p.y-9,width+4,18),Color("673117"))
	for pair in [[24,"361904"],[22,"e4af52"],[20,"671f11"],[17,"aa3e1b"]]:
		tab.draw_circle(p,pair[0],Color(pair[1]),true,-1,true)
	for j in 8:
		var d=Vector2.from_angle(j*PI/4)
		var side=d.orthogonal()*3.2
		tab.draw_colored_polygon([p+d*15,p+d*5+side,p+d*3,p+d*5-side],GOLD)
	tab.draw_circle(p,3,GOLD)
	tab.draw_string_outline(font,p+Vector2(-8,50),"M",HORIZONTAL_ALIGNMENT_LEFT,-1,18,4,INK)
	tab.draw_string(font,p+Vector2(-8,50),"M",HORIZONTAL_ALIGNMENT_LEFT,-1,18,MILK)
	if peek>.45:
		var q=p+Vector2(34,-17)
		tab.draw_rect(Rect2(q,Vector2(151,34)),INK)
		tab.draw_rect(Rect2(q,Vector2(151,34)),GOLD,false)
		tab.draw_string(font,q+Vector2(12,23),"Карта мира  ·  M",HORIZONTAL_ALIGNMENT_LEFT,-1,16,MILK)

func restore_scene():
	if restore_3d:
		get_viewport().disable_3d=false
		restore_3d=false

func _exit_tree():
	restore_scene()

func start_motion(sign_dir):
	if sign_dir<0: restore_scene()
	direction=sign_dir
	paper_fx.show()
	audio.play()
	tab.hide()
	update_fx()

func update_fx():
	var dim=tab.size
	var t=slide
	var across=smoothstep(.045,.925,t)
	var grow=smoothstep(0.,.35,t)
	var r=handle_rect()
	var rad=lerpf(r.size.x*.355,clampf(dim.x*.024,20.,49.),grow)
	var seam=lerpf(r.get_center().x,dim.x+rad*6.,across)
	var mat=paper_fx.material
	mat.set_shader_parameter("style",0 if use_roll else variant_id)
	mat.set_shader_parameter("progress",t)
	mat.set_shader_parameter("radius",rad)
	mat.set_shader_parameter("seam",seam)
	mat.set_shader_parameter("height",lerpf(r.size.y,dim.y+16,grow))
	mat.set_shader_parameter("mid",lerpf(r.get_center().y,dim.y*.5,grow))
	layout()
	var extent=SIZE*scale_map
	mat.set_shader_parameter("sheet_origin",pos(Vector2.ZERO))
	mat.set_shader_parameter("sheet_size",extent)
	page.modulate.a=smoothstep(.9 if variant_id and not use_roll else .78,1.,t)
	for item in old_tints:
		if is_instance_valid(item): item.modulate.a=old_tints[item].a*(1.-smoothstep(.0,.30,t))
	page.queue_redraw()

func step_scroll(dt):
	if direction:
		slide=clampf(slide+direction*minf(dt,.055)/(1.55 if variant_id and not use_roll else 1.03),0.,1.)
		update_fx()
		if slide>=1. and direction>0:
			direction=0
			paper_fx.hide()
			# Только непрозрачная карта полностью закрывает вид на город.
			if not get_viewport().disable_3d:
				get_viewport().disable_3d=true
				restore_3d=true
		elif slide<=0. and direction<0:
			direction=0
			paper_fx.hide()
			page.hide()
			tab.show()
			tab.queue_redraw()
			use_roll=false
			get_tree().paused=old_pause
			if exit_trade!="" and customs: customs.open(exit_trade)
			exit_trade=""
			old_tints.clear()
		return true
	if not page.visible:
		var hover=handle_rect().has_point(tab.get_local_mouse_position())
		var next=move_toward(peek,1. if hover else 0.,dt*6.)
		if next!=peek:
			peek=next
			tab.queue_redraw()
		return true
	return false
