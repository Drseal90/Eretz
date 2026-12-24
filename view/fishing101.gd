extends Node3D
const Art=preload("res://view/fishing_art101.gd")
const Crew=preload("res://view/carrier89.gd")
const Sea=preload("res://view/sea.gd")
const PERIOD=30.
const Sim=preload("res://sim/shoals101.gd")
var shoal_view
var boats=[]
var dock
var slot
var quay=[]
var target
var rot
var rope_mat=StandardMaterial3D.new()
var rigged=false
func piece(parent,method,args=[]):
	var p=Art.new()
	parent.add_child(p)
	p.begin()
	p.callv(method,args)
	p.bake()
	return p
func locate(h,center):
	var water=h.land._sea_level
	if center.distance_to(Vector2(25,48))<.1:
		position=Vector3(28.08,water,53.47)
		rotation.y=1.07
		return true
	var best=INF
	for j in 32:
		var v=Vector2.from_angle(TAU*j/32.)
		for k in range(1,32):
			var start=center+v*(k*.25)
			if Sea.at(h.land._sea_field,start)[0]<0.: continue
			var extent=Sea.at(h.land._sea_field,start+v*9.)
			if extent[0]>3. and k<best:
				best=k
				position=Vector3(start.x,water,start.y)
				rotation.y=atan2(v.x,v.y)
			break
	return best<INF
func setup(h,id,center):
	top_level=true
	slot=id
	rigged=locate(h,center)
	if not rigged: return
	dock=piece(self,"pier")
	shoal_view=preload("res://view/shoal_water101.gd").new()
	add_child(shoal_view)
	target=to_global(Vector3(0,.25,2.69))
	rot=rotation.y-PI*.25-.4
	rope_mat.vertex_color_use_as_albedo=true
	rope_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	rope_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	for i in 2:
		var side=float(i*2-1)
		var boat=piece(self,"hull",[Art.SEA if i==0 else Art.RED])
		var sailor=Crew.new()
		boat.add_child(sailor)
		sailor.build(Art.FLAX if i==0 else Art.RED)
		sailor.jug.hide()
		sailor.scale=Vector3.ONE*1.23
		var net=MeshInstance3D.new()
		add_child(net)
		net.mesh=ImmediateMesh.new()
		net.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var catch_box=piece(boat,"cargo")
		catch_box.position=Vector3(0,.232,-.68)
		var landing=piece(self,"cargo")
		landing.position=Vector3(side*.39,.221,3.2+.16*i)
		quay.append(landing)
		var b={hull=boat,person=sailor,net=net,fish=catch_box,wake=piece(self,"wake"),oars=[piece(boat,"oar"),piece(boat,"oar")],side=side}
		b.home=Vector3(side*1.47,0,3.32)
		b.sea=Vector3(-2.90,0,6.23) if i==0 else Vector3(.35,0,8.22)
		if center.distance_to(Vector2(25,48))>.1: b.sea=Vector3(side*2.33,0,8.1)
		b.turn=b.home+Vector3(side*.25,0,2.82)
		b.from_angle=atan2(b.sea.x-b.turn.x,b.sea.z-b.turn.z)
		b.handle=b.sea-(b.sea-b.turn)*.52
		b.landing=landing
		b.base_sea=b.sea
		b.base_handle=b.handle
		b.base_angle=b.from_angle
		boats.append(b)

func thread(mesh,a,b,r,col):
	var tangent=(b-a).cross(Vector3.UP)
	if tangent.length_squared()<.000001: tangent=Vector3.RIGHT
	var w=tangent.normalized()*r
	mesh.surface_set_color(col)
	for p in [a-w,a+w,b+w,b+w,b-w,a-w]: mesh.surface_add_vertex(p)
func netting(b,t,hand):
	var node=b.net
	node.visible=t>=10.35 and t<17.95 and b.gear.cast
	if not node.visible: return
	var cast=clampf((t-10.48)/1.55,0.,1.)
	var pull=smoothstep(14.25,17.91,t)
	var forward=Vector3(sin(b.from_angle),0,cos(b.from_angle))
	var spot=b.gear.aim
	spot.y=.092
	var center=hand.lerp(spot,cast*(1.-pull))
	center.y+=sin(cast*PI)*.95
	var radius=.054+1.26*smoothstep(0.,.89,cast)*(1.-pull)
	var height=.32*sin(cast*PI)+.065+.53*sin(pull*PI)
	var mesh=node.mesh
	mesh.clear_surfaces()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,rope_mat)
	var top=center+Vector3.UP*height
	thread(mesh,hand,top,.011,Color("f1cc83"))
	var last=[]
	for j in 7:
		var row=[]
		var u=j/6.
		for k in 24:
			var a=TAU*(k+.5*(j%2))/24.+cast*1.7
			var dir=Vector3(cos(a),0,sin(a))
			var p=center+dir*radius*u*(1.+.037*sin(3.*a+2.*t)+.024*cos(7.*a-.8*t))
			p.y+=height*(1.-u)+.023*sin(a*4.+t*3.)*u
			row.append(p)
		if j>0:
			for k in 24:
				var p=row[k]
				var q=row[(k+1)%24]
				for prev in [last[k],last[posmod(k+(1 if j%2 else -1),24)]]:
					if j==6 or posmod(k*31+j*71,100)>=int((100.-b.gear.quality)*.48): thread(mesh,prev,p,.0065,Color("e6bd82"))
				if j==6:
					thread(mesh,p,q,.013,Color("ffe4af"))
					thread(mesh,p,p.lerp(q,.21),.031,Color("d47736") if k%3==0 else Color("fff1cc"))
		last=row
	var ripple=clampf((t-11.91)/1.52,0.,1.)
	if ripple>0. and ripple<1.:
		for k in 48:
			var a=TAU*k/48.
			var d=Vector3(cos(a),0,sin(a))
			var p=spot+d*(1.21+ripple*.92)
			thread(mesh,p,p+Vector3(-d.z,0,d.x)*.165,.026*(1.-ripple),Color("d2ece3"))
			if k%2==0:
				p.y+=.215*maxf(0.,sin(ripple*PI*2.))
				thread(mesh,p,p+d*.043,.017*(1.-ripple),Color("fffcda"))
	mesh.surface_end()

func pose(b,t,clock):
	var hull=b.hull
	var reach=smoothstep(1.3,9.9,t)-smoothstep(20.,27.97,t)
	var mid=b.home.bezier_interpolate(b.turn,b.handle,b.sea,reach)
	var tangent=b.home.bezier_derivative(b.turn,b.handle,b.sea,reach)
	var yaw=atan2(tangent.x,tangent.z)+PI*smoothstep(18.,20.22,t)
	yaw+=PI*smoothstep(23.4,25.36,t)
	var phase=clock*4.42+b.side
	var speed=sin(PI*reach)
	var chop=1.+b.wind*.78
	var dip=smoothstep(9.92,10.54,t)-smoothstep(10.54,11.42,t)
	var haul=smoothstep(14.22,14.73,t)-smoothstep(17.42,17.95,t)
	var lean=sin(phase)*.118*speed+.44*dip+haul*(.22+.25*sin(phase))
	hull.position=mid+Vector3.UP*(.03+.019*chop*sin(clock*2.4+b.side)+.01*sin(phase)*speed)
	hull.rotation=Vector3(.023*sin(clock*2.24)-.033*lean,yaw,.041*chop*cos(clock*1.82+b.side))
	b.wake.visible=speed>.22 and t<23.86
	b.wake.position=mid+Vector3.UP*.067
	b.wake.rotation.y=yaw
	b.wake.scale.x=.88+.14*speed+.043*sin(phase*2.)
	b.fish.visible=b.gear.aboard>0 and t>=17.2 and t<28.65
	var lift=smoothstep(17.2,18.42,t)
	b.fish.position=Vector3(0,.232,1.34-2.02*lift)
	b.fish.position.y+=.51*sin(lift*PI)
	b.fish.scale=Vector3(1.,.42+.115*b.gear.aboard,1.)*(.24+.76*lift)
	if t>27.94 and t<28.65:
		var unloading=smoothstep(27.94,28.65,t)
		b.fish.position=b.fish.position.lerp(hull.transform.affine_inverse()*b.landing.position,unloading)+Vector3.UP*.28*sin(unloading*PI)
	var man=b.person
	var net_pose=smoothstep(9.25,10.29,t)-smoothstep(17.84,18.75,t)
	man.position=Vector3(0,.124,-.14+.39*net_pose)
	man.body.position=Vector3(0,.155,.014)
	man.body.rotation=Vector3(lean,-.33*dip+.49*sin(t*2.6)*smoothstep(1.3,2.8,t)*(1.-smoothstep(6.,8.5,t)),0)
	for i in 2:
		var side=i*2-1
		man.feet[i].position=Vector3(.063*side,.138,side*.052)
		var shoulder=man.body.transform*Vector3(.075*side,.111,0)
		var grip=Vector3(.117*side,.215+.03*cos(phase),.05+.108*sin(phase)*speed)
		var pull=Vector3(.077*side,.243+.038*cos(phase),.155+.076*dip+.078*sin(phase)*haul)
		var palm=grip.lerp(pull,net_pose)
		var elbow=shoulder.lerp(palm,.48)+Vector3(.052*side,-.052,0)
		man.span(man.arms[i][0],shoulder,elbow)
		man.span(man.arms[i][1],elbow,palm)
		var oar=b.oars[i]
		var rest=maxf(net_pose,1.-smoothstep(.23,.53,reach))
		if t>23.: rest=maxf(rest,smoothstep(23.,23.62,t))
		var pivot=Vector3(.411*side,.366,-.11)
		var aim=Vector3(.58*side,-.282-.128*cos(phase),-.363*sin(phase)).normalized()
		oar.position=pivot.lerp(Vector3(side*.32,.395,-.38),rest)
		oar.basis=Basis(Quaternion(Vector3.BACK,aim.lerp(Vector3.BACK,rest).normalized()))
		if i==1: netting(b,t,hull.transform*(man.transform*palm))

func tick(f,b,dt):
	if not rigged: return
	if not b.has("voyages"): b.voyages=[0.,-8.]
	var weather=f.host.get_ref().game.weather
	Sim.init(b,boats)
	b.lookout=f.Edu.known(f,15)
	b.wide=f.Edu.known(f,12)
	b.twine=f.Edu.known(f,16)
	b.sea_clock=b.get("sea_clock",0.)+dt
	var visible_here=f.host.get_ref().paint109 and global_position.distance_squared_to(f.host.get_ref().land.orbit.target)<3600.
	for school in b.shoals: Sim.advance(school,dt)
	for i in 2:
		var boat=boats[i]
		var prev=b.voyages[i]
		var t=prev
		var g=b.gear[i]
		boat.wind=clampf(weather.wind(),0.,1.)
		if dt>0 and (b.workers>i or prev>0.):
			if g.repair>0.:
				g.repair=maxf(0.,g.repair-dt*(2. if f.Edu.known(f,14) else 1.))
				if g.repair<=0.: g.net=100.
			else:
				t+=dt*(1.1 if f.Edu.known(f,13) else 1.)
				if t>=3.5 and t<=8.9 and g.school<0:
					Sim.scan(b,boat,i,t,weather)
					if g.school>=0: g.search=t
				Sim.aim(b,boat,i,t)
				if prev<10.35 and t>=10.35:
					if g.school<0:
						t=18.
					else:
						g.quality=g.net
						g.rain=clampf(weather.rain(),0.,1.)
						g.wind=boat.wind*(.5 if f.Edu.known(f,17) else 1.)
						g.cast=true
				if prev<14.25 and t>=14.25: Sim.close_net(b,i)
				if prev<28.65 and t>=28.65:
					var amount=g.aboard
					g.last=amount
					g.aboard=0
					if amount>0:
						amount=mini(amount,maxi(0,24-f.Industry.lots(b)))
						f.diet.add(b,"Рыба",amount,2 if b.get("kit104",{}).get("Верёвка",0) else 1)
						f.state.output["Рыба"]=f.state.output.get("Рыба",0)+amount
						b.made+=amount
						b.landed=b.get("landed",0)+amount
						for id in f.buildings:
							var yard=f.buildings[id]
							if yard.type=="dry": f.diet.process_goods(id,yard)
				if t>=PERIOD:
					var fresh=Sim.blank()
					fresh.net=g.net
					fresh.last=g.last
					if fresh.net<45.: fresh.repair=Sim.REPAIR
					g=fresh
					b.gear[i]=g
					t=0.
				b.voyages[i]=t
		boat.gear=g
		Sim.aim(b,boat,i,t)
		quay[i].visible=f.diet.count_of(b,"Рыба")>i*3
		if visible_here:
			pose(boat,maxf(t,0.),b.sea_clock)
			boat.person.visible=b.workers>i or t>0.
	if visible_here: shoal_view.update_fish(b)
func report(b,i):
	if not b.has("gear"): return "Подготовка"
	var g=b.gear[i]
	var state=Sim.status(g,b.voyages[i]) if b.workers>i or b.voyages[i]>0 else "Нет рыбака"
	var line="Лодка %d  ·  %s  ·  Сеть %d%%"%[i+1,state,roundi(g.net)]
	if g.school>=0: line+="\nКосяк %d  ·  Рыбы %d"%[g.school+1,b.shoals[g.school].n]
	if g.last>=0: line+="   ·   Привезено %d"%g.last
	return line
