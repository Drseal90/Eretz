extends RefCounted
const T=preload("res://sim/terrain.gd")
const SPEED=[1.,1.05,1.15,1.35,1.55,1.8,2.]
const NAMES=["Целина","Следы","Тропа","Грунтовая","Укреплённая","Мощёная","Магистраль"]
const WIDTH=[0.,.12,.23,.38,.47,.56,.73]
const COST=[0,0,0,0,2,4,7]
var w
class TerrainGraph extends AStar2D:
	var world
	func _compute_cost(a:int,b:int)->float:
		return 1.+.6*absi(world.levels[a]-world.levels[b])

var net=TerrainGraph.new()
var cells={}
var lines=[]
var jobs=[]
var rain=0.
var day=0
var stock=240
var dynamic_mud88=false
var dirty=true
var blocked={}
var bridges={}
var delivered=0

func setup(world,trees={}):
	w=world
	net.world=w
	blocked=trees
	for i in w.terrain.size():
		open_cell(i,true)

func open_cell(i,initial=false):
	var c=w.cell_of(i)
	if i in blocked or w.terrain[i] in [T.ROCK,T.WATER,T.SEA,T.SPRING] or w.has_roadblock(c): return
	if not w.has_road(c) and not w.is_free(c): return
	if w.has_road(c): state(i).hits=200.
	net.add_point(i,Vector2(c))
	for d in [Vector2i.LEFT,Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN]:
		if initial and (d.x>0 or d.y>0): continue
		if not w.in_bounds(c+d): continue
		var j=w.index_of(c+d)
		if net.has_point(j) and j not in bridges and absi(w.levels[i]-w.levels[j])<=1: net.connect_points(i,j)
	refresh(i)

func state(i):
	if not cells.has(i):
		cells[i]={hits=0.,built=0,hp=100.,last=day,flow=0,links=[],mud=0.}
	return cells[i]

func level(i):
	if i in bridges: return 3
	if not cells.has(i): return 0
	var s=cells[i]
	if s.built: return s.built
	return 3 if s.hits>=200 else (2 if s.hits>=50 else (1 if s.hits>=10 else 0))

func refresh(i):
	var l=level(i)
	var t=w.terrain[i]
	var base=1.6 if t==T.SAND else (2. if t==T.FOREST else (1.4 if t==T.WADI else 1.))
	var s=cells.get(i)
	var mud=s.mud if s else 0.
	var busy=maxf(0.,float(s.flow)/(30.+l*18.)-1.) if s else 0.
	var cost=lerpf(base,1.,float(l)/6.)*(1.+mud*(.12 if l>=4 else 1.)+minf(.95,busy*.4))/SPEED[l]
	net.set_point_weight_scale(i,cost*2.)
	if s and i not in bridges: w.roads[i]=1 if l>=3 else 0

func route(a,b):
	if not net.has_point(a) or not net.has_point(b) or a==b: return PackedInt64Array()
	return net.get_id_path(a,b)

func connect_trip(a,b):
	var path=route(a,b)
	if path.is_empty(): return false
	lines.append({a=a,b=b,path=path,k=0,f=0.,trips=0})
	return true

func visit(i,amount,prev=-1):
	if not net.has_point(i): return
	var s=state(i)
	var old=level(i)
	s.hits=minf(320.,s.hits+amount)
	s.flow+=amount
	if amount>0: s.last=day
	if prev>=0 and net.are_points_connected(i,prev):
		for pair in [[i,prev],[prev,i]]:
			var links=state(pair[0]).links
			if not pair[1] in links:
				links.append(pair[1])
				# A latent connection has no pixels until both ends are visible.
				# Crossing the trail threshold below will repaint it then.
				if level(i)>0 and level(prev)>0: dirty=true
	if old!=level(i): dirty=true
	refresh(i)

func move(line,dt):
	while dt>0.:
		var a=line.path[line.k]
		var b=line.path[line.k+1]
		var duration=.31*net.get_point_weight_scale(b)*(1.+.6*absi(w.levels[a]-w.levels[b]))
		var left=(1.-line.f)*duration
		if dt<left:
			line.f+=dt/duration
			break
		dt-=left
		if line.k==0: visit(a,10.)
		visit(b,10.,a)
		line.k+=1
		line.f=0.
		if line.k==line.path.size()-1:
			line.trips+=1
			delivered+=1
			line.path=route(b,line.path[0])
			line.k=0

var guard113=0.
func next_day(wet):
	rain=wet
	day+=1
	for i in cells.keys():
		var s=cells[i]
		var l=level(i)
		var previous_mud=s.mud
		s.mud=clampf(.55*s.mud+.64*rain,0.,1.)
		if day-s.last>2: s.hits=maxf(0.,s.hits-(5.+rain*4.)*(.45 if w.terrain[i]==T.SAND else 1.))
		if s.built>0:
			s.hp-=(1.-guard113)*(.45+rain*1.6+s.flow*.024)*4./s.built
			if s.hp<=0.:
				s.built=s.built-1 if s.built>4 else 0
				s.hp=100.
		s.flow=0
		refresh(i)
		if l!=level(i) or (not dynamic_mud88 and l>0 and previous_mud!=s.mud): dirty=true
		if level(i)==0 and s.hits==0 and day-s.last>4 and jobs.is_empty():
			for j in s.links:
				if j in cells: cells[j].links.erase(i)
			cells.erase(i)
			refresh(i)

func plan(path):
	if not jobs.is_empty() or path.is_empty(): return false
	var queue=[]
	var total=0
	for i in path:
		if i in bridges: continue
		if w.unusable89(i): return false
		var target=clampi(level(i)+1,4,6)
		if level(i)==6 and cells[i].hp>=99.: continue
		total+=COST[target]
		queue.append([i,target])
	if total>stock or queue.is_empty(): return false
	stock-=total
	jobs=queue
	for k in range(1,path.size()): visit(path[k],0.,path[k-1])
	return true

func work():
	if jobs.is_empty(): return
	if w.unusable89(jobs[0][0]): return
	var job=jobs.pop_front()
	var s=state(job[0])
	s.built=job[1]
	s.hp=100.
	s.hits=320.
	refresh(job[0])
	dirty=true

func bridge(c,restoring=false):
	if not w.in_bounds(c) or c.x<61 or w.terrain_at(c)!=T.WATER: return false
	var a=c
	var b=c
	while w.in_bounds(a) and w.terrain_at(a)==T.WATER: a.x-=1
	while w.in_bounds(b) and w.terrain_at(b)==T.WATER: b.x+=1
	if not w.in_bounds(a) or not w.in_bounds(b) or b.x-a.x>7: return false
	var start=w.index_of(a)
	var end=w.index_of(b)
	if not restoring and (w.unusable89(start) or w.unusable89(end)): return false
	if not net.has_point(start) or not net.has_point(end) or net.has_point(start+1) or stock<6*(end-start-1): return false
	stock-=6*(end-start-1)
	for i in range(start+1,end):
		bridges[i]=true
		net.add_point(i,Vector2(w.cell_of(i)),1.7)
		net.connect_points(i-1,i)
	net.connect_points(end-1,end)
	dirty=true
	return true
