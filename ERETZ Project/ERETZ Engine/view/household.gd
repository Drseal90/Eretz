extends RefCounted
# The registry is derived from occupied tiles, never stored as a second inventory.
var units={}
var walls=[]
func members(c): return units.get(c,[c])
func rebuild(life):
	units.clear()
	walls.clear()
	var t=life.t
	for c in t.plots:
		var n=t.size(t.plots[c])
		var d=life.families[c].get("turn",0)
		var behind=-t.DIRECTIONS[d]
		var tangent=Vector2i(1,0) if behind.x==0 else Vector2i(0,1)
		var start=c+behind.max(Vector2i.ZERO)*(n-1)
		var edges={}
		for k in n:
			var p=start+tangent*k+behind
			if not life.h.w.in_bounds(p): continue
			var b=t.taken.get(life.h.w.index_of(p))
			if b==null or c>b or life.families[b].get("turn",0)!=(d+2)%4: continue
			if b not in edges: edges[b]=[]
			edges[b].append(p)
		for b in edges:
			var group=members(c).duplicate()
			if not b in group:
				group.append_array(members(b))
				group.sort()
				for m in group: units[m]=group
			var mid=(Vector2(edges[b].front()+edges[b].back()-behind)+Vector2.ONE)*.5
			walls.append([c,b,mid,edges[b].size(),behind.x!=0])
func draw(life):
	for edge in walls:
		var a=edge[0]
		var b=edge[1]
		var p=life.t.nodes[a]
		var q=life.t.nodes[b]
		var low=mini(life.t.plots[a],life.t.plots[b])
		var high=maxi(life.t.plots[a],life.t.plots[b])
		if not p.visible or not q.visible: continue
		var pos=Vector3(edge[2].x,minf(p.position.y,q.position.y),edge[2].y)
		var wall=life.prop(["joint",a,b,low,high,edge[3]],"join_wall",[edge[3],low,high],pos)
		wall.rotation.y=PI*.5 if edge[4] else 0.
		if low>=2 and edge[3]>=2 and not life.t.cut:
			var kind=posmod(a.x+2*b.y,3)
			var annex=life.prop(["bay",a,b,edge[3],low,kind,high],"joint_bay",[edge[3],low,kind,high],pos)
			annex.rotation.y=wall.rotation.y
func summary(life,c):
	var data={stock=0,goods=0,sales=0,capacity=0,storage=0,pots=[],jobs=[],levels=[],ages=[],notes=[],gather=false,scar=false,closed=false,area=0}
	for m in members(c):
		var f=life.families[m]
		for key in ["stock","goods","sales"]: data[key]+=f[key]
		for key in ["gather","scar","closed"]: data[key]=data[key] or f[key]
		data.capacity+=5
		if f.job<5: data.storage+=8
		data.pots.append_array(f.pots)
		data.jobs.append(life.JOBS[f.job])
		data.notes.append(f.note)
		data.ages.append(str(f.age+1))
		data.levels.append(life.t.ROMAN[life.t.plots[m]])
		data.area+=life.t.size(life.t.plots[m])**2
	return data
func share(life):
	for c in units:
		var group=units[c]
		if group[0]!=c: continue
		var data=summary(life,c)
		# Redistribute only consumables. Goods retain their producing trade.
		for k in group.size():
			var f=life.families[group[k]]
			f.stock=data.stock/group.size()+int(k<data.stock%group.size())
			f.closed=data.closed
			f.gather=data.gather
			f.scar=data.scar
func produce(life,c,amount):
	var f=life.families[c]
	if c not in units:
		f.goods=mini(8,f.goods+amount)
		return
	var data=summary(life,c)
	f.goods+=clampi(data.storage-data.goods,0,amount)
func supply(life,c,amount):
	for m in members(c):
		var f=life.families[m]
		var accepted=mini(amount,5-f.stock)
		f.stock+=accepted
		amount-=accepted
		if amount<=0: return
func eat_local(life,c):
	for m in members(c):
		var store=life.families[m]
		if store.goods<1: continue
		store.goods-=1
		life.families[c].stock=1
		life.families[c].note="Питание из общего запаса"
		return
func connect_access(access):
	for c in units:
		if c not in access or c not in units: continue
		for m in units[c]:
			if not access.has(m): access[m]=access[c]
	return access
