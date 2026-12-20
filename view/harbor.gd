extends RefCounted
const DOCKS=[Vector2i(30,50),Vector2i(54,48),Vector2i(39,56),Vector2i(49,56)]
const ANGLES=[0.,0.,-PI*.5,PI*.5]
const SITE=Vector2i(28,48)
const COST=8
const TIME=8.
const LEG=12.
var closed81=false
var blocked89=[false,false]
func navigable89(h,k):
	if endpoints.size()!=4 or h.w.shore89.is_empty(): return true
	var depth=h.fleet.pilot.field.depth
	for j in 17:
		var p=endpoints[k].lerp(endpoints[k+2],j/16.)
		var i=floori(p.z)*96+floori(p.x)
		if i<0 or i>=9216 or depth[i]<.18: return false
	return true
var count=0
var remaining=0.
var queued=0
var trips=[0,0]
var ages=[]
var hulls=[]
var logs=[]
var endpoints=[]
var label=Label.new()
var button
func snapshot():
	return [count,remaining,queued,trips.duplicate(),ages.duplicate()]
func restore(data):
	count=data[0]
	remaining=data[1]
	queued=data[2]
	trips=data[3].duplicate()
	ages=data[4].duplicate()
func is_island(c): return c.x>=38 and c.x<=50 and c.y>=50
func inside(c): return absi(c.x-SITE.x)<=1 and absi(c.y-SITE.y)<=1
func reserve(h):
	for x in range(-1,2):
		for y in range(-1,2):
			var i=h.w.index_of(SITE+Vector2i(x,y))
			if h.clearing.eligible(i): h.clearing.set_cleared(i,true)
			if h.m.net.has_point(i): h.m.net.remove_point(i)
func start(h,body):
	var row=HBoxContainer.new()
	body.add_child(row)
	label.add_theme_color_override("font_color",Color("ffd98f"))
	row.add_child(label)
	button=h.button(row,"+ Плот · 8 дерева",order.bind(h))
	button.tooltip_text="До двух плотов на каждой линии. Дерево даёт расчистка."
	h.w.harvested.wood+=2*COST
	order(h)
	order(h)
func order(h):
	if count+queued>=4 or h.w.goods_total("wood")<COST: return
	h.w._take_goods("wood",COST)
	h.update_resources()
	if queued==0: remaining=TIME
	queued+=1
	status(h)
func status(h):
	button.disabled=count+queued>=4 or h.w.goods_total("wood")<COST
	label.text="Верфь · "+("ещё %d с · " % ceili(remaining) if queued else "")+"Плоты %d/4 · Рейсы %d / %d" % [count,trips[0],trips[1]]
	if not closed81 and blocked89.has(true): label.text+=" · Мель на переправе"
func connect_ports(h,map):
	for k in 2:
		if trips[k]==0 or closed81 or blocked89[k]: continue
		var a=h.w.index_of(DOCKS[k])
		var b=h.w.index_of(DOCKS[k+2])
		if not a in map or not b in map or map[a]==map[b]: continue
		var old=map[b]
		for i in map:
			if map[i]==old: map[i]=map[a]
func deliver(h,k,outbound):
	if closed81: return
	# Only consume a cargo if a receiving family has room.
	var life=h.homes.life
	var src=DOCKS[k if outbound else k+2]
	var dst=DOCKS[k+2 if outbound else k]
	if h.m.level(h.w.index_of(src))<2 or h.m.level(h.w.index_of(dst))<2: return
	trips[k]+=1
	var access=life.roads()
	var sender=null
	var receiver=null
	for c in life.families:
		var f=life.families[c]
		if f.closed: continue
		if c not in access: continue
		if is_island(c)==is_island(src) and c.distance_to(src)<8 and f.goods>0 and (sender==null or c.distance_to(src)<sender.distance_to(src)): sender=c
		if is_island(c)==is_island(dst) and c.distance_to(dst)<8 and f.stock<5 and (receiver==null or life.families[receiver].stock>f.stock): receiver=c
	if sender!=null and receiver!=null and sender!=receiver:
		life.families[sender].goods-=1
		life.families[sender].sales+=1
		life.union58.supply(life,receiver,1)
		life.union58.share(life)
		life.families[receiver].note="Доставлено плотом"
	life.pending=true
func step(h,dt):
	var sea=h.land.sea
	var dust=h.game.weather.dust()
	if sea.amp>=1.38 or dust>.68 or h.game.weather.sea_event or h.game.weather.force=="storm": closed81=true
	elif sea.amp<1.05 and dust<.38: closed81=false
	if closed81:
		status(h)
		return
	for k in 2:
		blocked89[k]=not navigable89(h,k)
	for j in count:
		if blocked89[j%2]: continue
		var old=floori(ages[j]/LEG)
		ages[j]+=dt*clampf(1.-.38*sea.gust81-.28*dust,.44,1.)
		for n in range(old+1,floori(ages[j]/LEG)+1): deliver(h,j%2,n%2==1)
	if queued>0:
		remaining-=dt
		while queued>0 and remaining<=0:
			ages.append(0. if closed81 else -remaining)
			count+=1
			queued-=1
			remaining=TIME+remaining if queued>0 else 0.
			var life=h.homes.life
			if endpoints.size()==4 and life.stage88<0 and not life.pending:
				add_boat88(life,count-1)
			else: life.pending=true
	status(h)
func layout(life):
	if life.h.quarter: return
	var h=life.h
	var water=h.land._sea_level
	var p=h.ground(h.w.index_of(SITE))
	life.prop("wharf","yard",[],p)
	life.walk("craftsman",p+Vector3(.861,.05,1.076),p+Vector3(.846,.05,-.133),life.Props.RED,false)
	life.prop("sawyer","visitor",[life.Props.WOOL,false],p+Vector3(-.827,.056,.279)).rotation.y=1.57
	logs.clear()
	for j in 8:
		logs.append(life.prop(["log",j],"log_bundle",[],p+Vector3((j-3.5)*.152,.326,.523)))
	endpoints.clear()
	for k in DOCKS.size():
		var loc=h.ground(h.w.index_of(DOCKS[k]))
		loc.y=water+.155
		life.prop(["dock",k],"dock",[],loc).rotation.y=ANGLES[k]
		var forward=Vector3(0,0,1).rotated(Vector3.UP,ANGLES[k])
		life.walk(["buyer",k],loc+forward*.62+Vector3.UP*.06,loc+forward*1.63+Vector3.UP*.06,life.Props.FLAX,true)
		endpoints.append(loc+forward*3.11)
	for i in h.m.bridges:
		life.prop(["bridge",i],"span_unit",[],h.ground(i))
	hulls.clear()
	for j in count: add_boat88(life,j)
	for key in life.used:
		if (key is Array and key[0] in ["dock","bridge","boat","pilot","oar"]) or (key is String and key=="wharf"):
			for part in life.cached[key].get_children(): part.visibility_range_end=145

func add_boat88(life,j):
		var craft=life.prop(["boat",j],"ferry",[life.Props.RED if j%2==0 else life.Props.WOOL],endpoints[j%2])
		var pilot=life.prop(["pilot",j],"visitor",[life.Props.FLAX,false],craft.position)
		var oar=life.prop(["oar",j],"sweep",[],craft.position)
		hulls.append([craft,pilot,oar])
		for actor in [craft,pilot,oar]:
			for part in actor.get_children(): part.visibility_range_end=145
func animate(h):
	for j in logs.size(): logs[j].visible=queued>0 and j<=floori(8.*(1.-remaining/TIME))
	for j in hulls.size():
		var k=j%2
		var ship=hulls[j][0]
		var u=fposmod(ages[j]/LEG,2.)
		var v=smoothstep(.09,.94,minf(u,2.-u))
		var a=endpoints[k]
		var b=endpoints[k+2]
		var tangent=(b-a).normalized()
		var normal=Vector3(tangent.z,0,-tangent.x)
		var offset=(1.04 if j<2 else -1.04) if count>k+2 else .37
		ship.position=a.lerp(b,v)+normal*offset*(.69+.31*sin(v*PI) if count>k+2 else sin(v*PI))
		var wave=h.land.wave_height80(ship.position)
		ship.position.y=h.land._sea_level+.041+wave
		var yaw=atan2(tangent.x,tangent.z)+atan(offset*PI*cos(v*PI)/a.distance_to(b))
		ship.rotation=Vector3(atan(h.land.wave_height80(ship.position-tangent*.5)-h.land.wave_height80(ship.position+tangent*.5)),yaw,.034*h.land.sea.amp*cos(h.land.sea.cycles81*TAU))
		var delta85=h.fleet.hydro.tilt(-1-j)
		ship.position.y+=delta85.x
		ship.rotation+=Vector3(delta85.y,0,delta85.z)
		var pilot=hulls[j][1]
		pilot.position=ship.position+ship.basis*Vector3(.213,.14,.392)
		pilot.rotation=Vector3(ship.rotation.x,yaw,ship.rotation.z)
		pilot.rotation.y=yaw+PI*smoothstep(.93,1.08,u)*(1.-smoothstep(1.92,2.,u))


		var oar=hulls[j][2]
		oar.position=ship.position+ship.basis*Vector3(.397,.471,.328)
		oar.rotation=Vector3(.19*sin(ages[j]*3.8)+delta85.y,yaw+.35*cos(ages[j]*3.8),delta85.z)
