extends RefCounted
const T=preload("res://sim/terrain.gd")
static func dry(v): return v not in [T.SEA,T.WATER,T.SPRING]
# The north edge is fixed. Distribute whole cells according to each
# coastal column's depth, tapering into the existing river mouth.
static func grow(w,second=true):
	var weights=[]
	var total=0.
	var land=0
	var cols=[]
	for x in w.width:
		var last=-1
		for y in 35:
			var v=w.terrain_at(Vector2i(x,y))
			if dry(v):
				land+=1
				last=y
		var depth=22.5+5.*sin(x/9.)
		var weight=depth*smoothstep(2.,8.,absf(x-66.))
		if x>=61 and w.terrain_at(Vector2i(x,last+1))==T.WATER: weight=0.
		total+=weight
		weights.append(weight)
		cols.append(last)
	var target=roundi(land*.30)
	if second: target+=roundi((land+target)*.30)
	var used=0
	var order=[]
	var gain=[]
	for x in w.width:
		var quota=weights[x]*target/total
		gain.append(floori(quota))
		used+=gain[x]
		order.append([quota-gain[x],x])
	order.sort_custom(func(a,b): return a[0]>b[0] or (a[0]==b[0] and a[1]<b[1]))
	for i in target-used: gain[order[i][1]]+=1
	if second:
		# Keep the twelve-cell sea buffer, returning the quota to the outer coast.
		var spare=0
		for x in range(33,56):
			while Vector2i(x,cols[x]+gain[x]).distance_to(Vector2i(44,44))<12.:
				gain[x]-=1
				spare+=1
		for pair in order:
			if spare==0: break
			var x=pair[1]
			if x<33 and gain[x]==floori(weights[x]*target/total):
				gain[x]+=1
				spare-=1
		assert(spare==0)
	for x in w.width:
		var tip=cols[x]+gain[x]
		if gain[x]==0: continue
		for y in range(maxi(0,cols[x]-11),tip+1):
			var idx=y*w.width+x
			var old=w.terrain[idx]
			if old==T.WATER or (old==T.SEA and y<=cols[x]): continue
			if x in [20,21] and y>=25:
				w.terrain[idx]=T.ROCK if y>=(45 if second else 34) else T.PLAIN
			elif y>cols[x] or old==T.SAND:
				w.terrain[idx]=T.SAND if y>tip-2 else T.PLAIN
