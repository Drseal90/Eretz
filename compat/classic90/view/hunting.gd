extends RefCounted
# Local, seeded behaviour. No dependence on the camera or wall clock.
const River=preload("res://view/east_river.gd")
const Sea=preload("res://view/sea.gd")
var field
var rng=RandomNumberGenerator.new()
var shoal=[]
var birds=[]
var sites=[]
var stamp=0.
var strikes=0
var catches=0
var flights=0
var escapes=0
var landings=0
var respawns=0
var owner_view
func random(lo,hi): return rng.randf_range(lo,hi)
func wet(p):
	var d=Sea.at(field,p)
	return d[0]>.205 and d[1]>.184
func bank(z,side):
	var x=River.axis(z)
	var lo=0.
	var hi=3.6
	for k in 10:
		var mid=.5*(lo+hi)
		if Sea.at(field,Vector2(x+mid*side,z))[0]>.42: lo=mid
		else: hi=mid
	return Vector2(x+side*lo,z)
func setup(view,seed_value):
	owner_view=weakref(view)
	field=view.field
	rng.seed=seed_value
	for f in view.fish:
		var p=view.path(f[2],f[3],0.)
		shoal.append({p=p,v=Vector2.ZERO,fright=0.,away=Vector2.ZERO,hide=0.,home=p})
	for side in [-1.,1.]:
		for k in 31:
			var z=8.85+.49*k
			var p=bank(z,side)
			if absf(Sea.at(field,p)[0]-.42)<.05: sites.append({p=p,side=side})
	for i in 3:
		var side=[1.,-1.,1.][i]
		var p=bank([11.6,19.5,22.7][i],side)
		birds.append({p=p,side=side,yaw=(PI if side>0. else 0.),state="watch",age=0.,timer=random(1.4,3.4),target=-1,aim=p,hit=false,origin=p,dest=p,next_side=side,travel=0.,pace=0.,wait=0.,patience=random(5.,10.),cool=0.,last=p,alarm=0.,memory=[],mark=p,mark_age=5.,mark_size=.2,reach=.65,steps=0,serial=0,meal=0.})
func flee(center,radius,alarm):
	for f in shoal:
		if f.hide>0.: continue
		var d=f.p.distance_to(center)
		if d>=radius: continue
		if f.fright<.1: escapes+=1
		var away=(f.p-center).normalized()
		var ahead=f.p+away*.28
		if not wet(ahead):
			var left=away.orthogonal()
			away=left if wet(f.p+left*.32) else -left
		f.away=away.rotated(random(-.26,.26))
		f.fright=maxf(f.fright,alarm*(1.-.49*d/radius))
func swim(dt):
	var host=owner_view.get_ref()
	for i in shoal.size():
		var f=shoal[i]
		var goal=host.path(i/5,i%5,stamp)
		if f.hide>0.:
			f.hide=maxf(0.,f.hide-dt)
			if f.hide==0.:
				f.p=goal if wet(goal) else f.home
				f.v=Vector2.ZERO
				f.fright=0.
				respawns+=1
			continue
		f.fright=maxf(0.,f.fright-dt)
		var next=host.path(i/5,i%5,stamp+.08)
		var normal=((goal-f.p)*2.05+(next-goal)/.08).limit_length(1.03)
		var v=normal.lerp(f.away*1.95,smoothstep(0.,.45,f.fright))
		for j in range(maxi(0,i-9),mini(shoal.size(),i+10)):
			if j==i or shoal[j].hide>0.: continue
			var diff=f.p-shoal[j].p
			if diff.length_squared()<.038: v+=diff.normalized()*maxf(0.,.194-diff.length())*6.
		if not wet(f.p+v*.16):
			var p=f.p
			var grad=Vector2(Sea.at(field,p+Vector2(.1,0))[0]-Sea.at(field,p-Vector2(.1,0))[0],Sea.at(field,p+Vector2(0,.1))[0]-Sea.at(field,p-Vector2(0,.1))[0]).normalized()
			v=v.slide(grad)+grad*.52
		f.v=f.v.lerp(v,1.-exp(-dt*(16. if f.fright>.1 else 6.))).limit_length(2.1)
		var candidate=f.p+dt*f.v
		if wet(candidate): f.p=candidate
		else: f.v*=.24
func best_site(b):
	var choice=null
	var best=-INF
	for s in sites:
		var dist=s.p.distance_to(b.p)
		if dist<1.3 or dist>6.2: continue
		var score=random(-.85,.85)-.24*dist
		if s.side!=b.side: score+=1.
		for f in shoal:
			if f.hide>0. or f.fright>.15: continue
			var d=s.p.distance_to(f.p)
			score+=maxf(0.,1.55-d)*1.38
		for other in birds:
			if is_same(b,other): continue
			if s.p.distance_to(other.dest if other.state=="fly" else other.p)<1.4: score-=8.
		for recent in b.memory:
			if recent.distance_to(s.p)<1.03: score-=4.
		if score>best:
			best=score
			choice=s
	return choice
func change(b,mode,duration):
	b.state=mode
	b.timer=duration
	b.age=0.
func wake(b,p,size):
	b.mark=p
	b.mark_age=0.
	b.mark_size=size
func go(b):
	var s=best_site(b)
	if s==null: return
	b.memory.append(b.p)
	if b.memory.size()>3: b.memory.pop_front()
	b.origin=b.p
	b.dest=s.p
	b.next_side=s.side
	b.travel=clampf(1.6+b.p.distance_to(s.p)*.63,2.6,5.4)
	b.serial+=1
	b.target=-1
	b.alarm=0.
	change(b,"fly",b.travel+1.12)
	flights+=1
func think(b,dt,dust):
	b.age+=dt
	b.mark_age+=dt
	b.meal=maxf(0.,b.meal-dt)
	b.cool=maxf(0.,b.cool-dt)
	if b.state=="fly":
		var u=clampf((b.age-.52)/b.travel,0.,1.)
		b.p=b.origin.lerp(b.dest,smoothstep(0.,1.,u))
		b.p.y+=.19*pow(maxf(0.,sin(PI*u)),2.)
		var angle=-(b.dest-b.origin).angle()-.16*sin(TAU*u)
		if u>=1.: angle=PI if b.next_side>0. else 0.
		b.yaw=lerp_angle(b.yaw,angle,1.-exp(-dt*7.))
		if b.alarm==0. and u>0.:
			b.alarm=1.
			wake(b,b.origin,.38)
			flee(b.origin,1.15,.86)
		if b.alarm==1. and u>=.98:
			b.alarm=2.
			wake(b,b.dest,.44)
			flee(b.dest,1.24,1.02)
			landings+=1
		if b.age>=b.timer:
			b.side=b.next_side
			b.p=b.dest
			b.wait=0.
			b.steps=0
			b.patience=random(5.4,12.2)
			change(b,"watch",random(1.2,3.))
		return
	if b.state=="strike":
		if not b.hit and b.age>=.285:
			b.hit=true
			var f=shoal[b.target]
			wake(b,b.aim,.34)
			if f.hide<=0. and f.p.distance_to(b.aim)<.145:
				f.hide=random(14.,23.)
				b.meal=1.48
				catches+=1
				b.wait+=2.
			flee(b.aim,1.47,1.18)
		if b.age>=b.timer:
			b.cool=random(1.45,3.8)
			b.target=-1
			change(b,"watch",random(.9,2.4))
		return
	if dust>.57:
		b.target=-1
		change(b,"watch",1.3)
		return
	b.wait+=dt
	var nearest=INF
	var target=-1
	for i in shoal.size():
		var f=shoal[i]
		if f.hide>0. or f.fright>.26: continue
		var d=b.p.distance_to(f.p)
		if d<nearest and d>.33:
			nearest=d
			target=i
	if target>=0 and nearest<1.56:
		var f=shoal[target]
		var angle=-(f.p-b.p).angle()
		b.yaw=lerp_angle(b.yaw,angle,1.-exp(-dt*6.))
		if b.cool<=0. and nearest<.84 and absf(angle_difference(b.yaw,angle))<.18:
			var lead=f.p+f.v*.18
			b.reach=clampf(b.p.distance_to(lead),.44,.79)
			var aim=b.p+(lead-b.p).normalized()*b.reach
			if wet(aim):
				b.hit=false
				b.target=target
				b.yaw=-(aim-b.p).angle()
				b.aim=aim
				change(b,"strike",1.13)
				strikes+=1
				if f.v.length()>.52 or nearest<.48: flee(aim,.84,.86)
				return
	if b.meal<=0. and (b.wait>b.patience or (b.steps>=2 and nearest>1.65)):
		go(b)
		return
	if b.state=="walk":
		var u=clampf(b.age/b.timer,0.,1.)
		var q=bank(lerpf(b.origin.y,b.dest.y,smoothstep(0.,1.,u)),b.side)
		var delta=q-b.p
		if delta.length()>.0001 and nearest>.95: b.yaw=lerp_angle(b.yaw,-delta.angle(),1.-exp(-dt*5.))
		var step=b.pace
		b.pace+=delta.length()/.52
		if int(step*2.)!=int(b.pace*2.):
			wake(b,q,.178)
			flee(q,.44,.54)
		b.p=q
		if u>=1.: change(b,"watch",random(.75,2.2))
	elif b.age>=b.timer:
		var z=shoal[target].p.y if target>=0 and nearest<2. else b.p.y+random(-1.4,1.4)
		if absf(z-b.p.y)<.23: z+=random(-.76,.76)
		b.dest=bank(clampf(b.p.y+clampf(z-b.p.y,-1.,1.),8.75,23.58),b.side)
		b.origin=b.p
		b.steps+=1
		change(b,"walk",maxf(1.,b.dest.distance_to(b.p)/random(.24,.42)))
func advance(dt,dust):
	var frames=maxi(1,ceili(dt*30.))
	for k in frames:
		var step=dt/frames
		stamp+=step
		swim(step)
		for b in birds: think(b,step,dust)
