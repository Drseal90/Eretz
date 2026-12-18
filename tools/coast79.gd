extends RefCounted
const T=preload("res://sim/terrain.gd")
const City=preload("res://view/city58.gd")

const ISLAND=Vector2i(44,56)
static func dry(w):
	return w.terrain.size()-w.terrain.count(T.SEA)-w.terrain.count(T.WATER)
static func grow(w):
	var target=roundi(dry(w)*1.2)
	# Keep approaches to the four landings and the mouth of the river open.
	var coast=[]
	var east=[]
	for x in 61:
		var y=0
		while w.terrain_at(Vector2i(x,y))!=T.SEA: y+=1
		coast.append(y)
	for y in 48:
		var x=94
		while w.terrain_at(Vector2i(x,y))==T.SEA: x-=1
		east.append(x)
	# Buffer all existing coastal plots, including the island and the southern palace.
	for a in City.LOTS+[[15,57,7],[77,11,6],[73,33,6]]:
		var n=[0,2,2,3,3,3,4,5][a[2]]
		for x in range(a[0]-1,a[0]+n+1):
			for z in range(a[1]-1,a[1]+n+1):
				var i=w.index_of(Vector2i(x,z))
				if w.terrain[i]==T.SEA: w.terrain[i]=T.PLAIN
	# Smooth out the old masonry spur and fill narrow notches rather than elongating them.
	for x in 61:
		var total=0.
		for j in range(-3,4):
			var z=clampi(x+j,0,60)
			total+=minf(coast[z],62.)
		coast[x]=total/7.
	var choices=[]
	for y in w.height:
		for x in w.width:
			var c=Vector2i(x,y)
			var i=w.index_of(c)
			if w.terrain[i]==T.SAND: w.terrain[i]=T.PLAIN
			if w.terrain[i]!=T.SEA: continue
			var score=10.
			if x<61:
				var reach=1.-smoothstep(21.,31.,x)+smoothstep(54.,60.,x)
				if reach>0.: score=(y+.5-coast[x])/(coast[x]*reach)
				if x>=31 and x<=53 and y<=47 and (x<53 or y<47): score=(y+.5-coast[x])/(coast[x]*.62)
			elif y<48 and x>east[y]:
				score=(x-.5-east[y])/(east[y]*1.05)
			if x>=76 and x<85 and y>=48:
				score=(y-47.5)/46.+(x-76)*.018
			if c.distance_to(ISLAND)<5.83 or c in [Vector2i(44,50),Vector2i(44,62),Vector2i(41,51)]: score=.001
			if (x==30 and y>=51) or (x==54 and y>=49): continue
			if score<.4: choices.append([score+.005*sin(.74*x+.51*y),i])
	choices.sort_custom(func(a,b):return a[0]<b[0])
	var remaining=target-dry(w)
	for k in remaining: w.terrain[choices[k][1]]=T.PLAIN
	# A limestone headland with two crests and a lower shoulder facing the sea.
	for y in range(12,37):
		for x in range(80,94):
			var p=Vector2(x,y)
			var i=w.index_of(Vector2i(p))
			if w.terrain[i]==T.SEA: continue
			var r=minf(((p-Vector2(86,20))*Vector2(1.09,.69)).length()-3.95,((p-Vector2(85,26))*Vector2(.87,.83)).length()-3.05)
			if r<.45*sin(x*1.77+y*.68): w.terrain[i]=T.ROCK
	for i in w.terrain.size():
		if w.terrain[i]==T.PLAIN and w.beach_cell(w.cell_of(i)): w.terrain[i]=T.SAND
	return w
