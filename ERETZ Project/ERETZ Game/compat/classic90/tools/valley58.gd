extends RefCounted
const T=preload("res://sim/terrain.gd")
const River=preload("res://view/east_river.gd")
const ISLAND=Vector2i(44,56)
static func expand(old):
	var w=preload("res://sim/world.gd").new()
	w.setup(River.SIZE,River.SIZE)
	w.map_name=old.map_name
	w.climate=old.climate
	w.terrain.fill(T.SEA)
	var sum=0
	var added=0
	var water=[]
	for x in 76:
		var last=-1
		for y in 76:
			var c=Vector2i(x,y)
			if c.distance_to(Vector2i(44,44))<6.: continue
			var v=old.terrain_at(c)
			if v==T.SEA: continue
			w.terrain[w.index_of(c)]=v
			if v==T.WATER: continue
			last=y
			if x<61: sum+=1
			elif y<26: water.append([River.shore(Vector2(c)+Vector2(.5,.5)),w.index_of(c)])
		if x>=61: continue
		var gain=roundi(sum*.3)-added
		added+=gain
		if x in [20,21]: gain-=5
		if x in [17,18,19,22,23]: gain+=2
		for y in range(last-10,last+gain+1):
			var i=w.index_of(Vector2i(x,y))
			if x in [20,21]: w.terrain[i]=T.ROCK if y>=last+gain-7 else T.PLAIN
			elif y>last or w.terrain[i]==T.SAND: w.terrain[i]=T.SAND if y>last+gain-2 else T.PLAIN
	# Extend the eastern bank and the delta. Convert 26 marginal cells to water.
	for x in range(76,87):
		var depth=[39,34,29,23,18,10,0,0,0,0,0][x-76]
		for y in depth: w.terrain[y*w.width+x]=T.SAND if y>=depth-2 else T.PLAIN
	water.sort_custom(func(a,b): return a[0]>b[0])
	for j in 26: w.terrain[water[j][1]]=T.WATER
	for item in [[ISLAND,90],[Vector2i(12,9),48]]:
		var center=item[0]
		var ring=[]
		for dx in range(-6,7):
			for dz in range(-6,7):
				var c=center+Vector2i(dx,dz)
				ring.append([c.distance_squared_to(center)*100+posmod(hash(c),99),c])
		ring.sort_custom(func(a,b): return a[0]<b[0])
		for k in item[1]:
			var c=ring[k][1]
			w.terrain[w.index_of(c)]=T.WATER if center.x==12 else (T.ROCK if k<9 else (T.PLAIN if k<54 else T.SAND))
	# Restore the eleven dry cells displaced by the enlarged oasis.
	for x in range(31,42):
		for y in range(28,58):
			if w.terrain[y*w.width+x]==T.SEA:
				w.terrain[y*w.width+x]=T.SAND
				break
	return preload("res://tools/coast79.gd").grow(w)
