extends RefCounted
# Движение задано в координатах пристани. Все переменные промысла сохраняются в здании.
const RANGE=2.68
const RADIUS=1.29
const REPAIR=7.5
static func blank():
	return {net=100.,repair=0.,school=-1,aim=Vector3.ZERO,cast=false,checked=false,aboard=0,last=-1,size=0,inside=0,wind=0.,rain=0.,quality=100.,search=0.}

static func init(b,boats):
	if b.has("shoals"): return
	b.shoals=[]
	b.gear=[blank(),blank()]
	for i in 2:
		var boat=boats[i]
		for j in 2:
			var dir=Vector3(sin(boat.base_angle),0,cos(boat.base_angle))
			var center=boat.base_sea+dir*RANGE
			if j==1: center+=Vector3(-1.52 if i else -.32,0,1.31 if i else 2.55)
			var n=[21,14,18,13][i*2+j]
			b.shoals.append({center=center,n=n,capacity=n,age=0.,phase=1.59*i+2.4*j,zone=i})
static func location(s,clock):
	var a=clock*.205+s.phase
	return s.center+Vector3(.52*sin(a),0,.49*cos(a*.94+s.phase))
static func fish_pos(s,clock,k):
	var a=k*2.39996+.16*clock+s.phase
	var d=sqrt((k+.45)/s.capacity)
	return location(s,clock)+Vector3(.99*d*cos(a)+.09*sin(3.4*clock+k),0,.82*d*sin(a)+.063*sin(5.*clock+k*3.))
static func advance(s,dt):
	if s.n>=s.capacity:
		s.age=0.
		return
	s.age+=dt
	while s.age>=7.5 and s.n<s.capacity:
		s.age-=7.5
		s.n+=1
static func scan(b,boat,i,t,weather):
	var g=b.gear[i]
	var u=smoothstep(1.3,9.9,t)
	var eye=boat.home.bezier_interpolate(boat.turn,boat.base_handle,boat.base_sea,u)
	var best=-INF
	var index=-1
	var visibility=(7.7 if b.get("lookout",false) else 5.7)-.65*weather.rain()-.65*weather.wind()
	for k in b.shoals.size():
		var s=b.shoals[k]
		if s.zone!=i or s.n<=0: continue
		var dist=eye.distance_to(location(s,b.sea_clock))
		if dist>visibility: continue
		var score=s.n-.95*dist
		if score>best:
			index=k
			best=score
	if index>=0: g.school=index
static func aim(b,boat,i,t):
	var g=b.gear[i]
	if g.school>=0 and t<10.35:
		var school=b.shoals[g.school]
		var estimate=location(school,b.sea_clock+minf(1.45,maxf(0.,12.-t)))
		g.aim=estimate
	var point=boat.base_sea
	if g.school>=0:
		var direction=(g.aim-boat.turn).normalized()
		point=g.aim-direction*RANGE
	var blend=smoothstep(g.search,9.9,t) if g.school>=0 else 0.
	boat.sea=boat.base_sea.lerp(point,blend)
	boat.handle=boat.sea-(boat.sea-boat.turn)*.52
	boat.from_angle=atan2(boat.sea.x-boat.turn.x,boat.sea.z-boat.turn.z)
static func yield_for(inside,quality,rain,wind):
	var efficiency=.47*clampf(1.-.31*rain-.34*wind,.30,1.)*clampf(quality/100.,0.,1.)
	return clampi(roundi(inside*efficiency),0,mini(inside,10))
static func close_net(b,i):
	var g=b.gear[i]
	if g.checked or not g.cast: return
	var s=b.shoals[g.school]
	g.size=s.n
	g.inside=0
	for k in s.n:
		if fish_pos(s,b.sea_clock,k).distance_to(g.aim)<=RADIUS*(1.15 if b.get("wide",false) else 1.): g.inside+=1
	g.aboard=yield_for(g.inside,g.quality,g.rain,g.wind)
	s.n-=g.aboard
	g.net=maxf(0.,g.net-(6.+4.*g.wind+2.*g.rain+.38*g.aboard)*(.75 if b.get("twine",false) else 1.))
	g.checked=true
static func status(g,t):
	if g.repair>0.: return "Починка · %.1f с"%g.repair
	if t<1.3 or t>=28.65: return "У причала"
	if t<10.35: return "Поиск косяка" if g.school<0 else "Подход к косяку"
	if not g.cast: return "Без улова"
	if t<12.1: return "Заброс сети"
	if t<14.25: return "Лов"
	if t<17.95: return "Выборка сети"
	return "Улов · %d"%g.aboard
