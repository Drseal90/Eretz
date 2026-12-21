extends SceneTree
const T=preload("res://sim/terrain.gd")
func _init():
	var w=preload("res://tools/sea_stand.gd").make(true,true)
	var dry=0
	var out=FileAccess.open("user://terrain79.txt",FileAccess.WRITE)
	for y in w.height:
		var line=""
		for x in w.width:
			var v=w.terrain_at(Vector2i(x,y))
			if v not in [T.WATER,T.SEA]: dry+=1
			line+=".ppRpp:~ss "[v]
		out.store_line(line)
	out.close()
	print("DRY ",dry)
	assert(dry==4548)
	var island=0
	var sea_rocks=0
	var beach=0
	var master=0
	for i in w.terrain.size():
		var c=w.cell_of(i)
		if w.terrain[i] in [T.WATER,T.SEA]: continue
		if c.x in range(38,51) and c.y>=50: island+=1
		if w.terrain[i]==T.ROCK and c.x>=80 and w.beach_cell(c): sea_rocks+=1
		if w.terrain[i]!=T.SAND: continue
		beach+=1
		assert(w.check_house(c)==w.BEACH_REFUSAL)
		assert(w.beach_blocks(c,"warehouse"))
		for kind in w.SHORE_ONLY: assert(not w.beach_blocks(c,kind))
		for dx in range(-1,1):
			for dy in range(-1,1):
				var origin=c+Vector2i(dx,dy)
				if w.in_bounds(origin) and not w.beach_cell(origin) and w.check_building("warehouse",origin)==w.BEACH_REFUSAL: master+=1
	print("ISLAND ",island," MAINLAND ",dry-island," BEACH ",beach," SEA ROCKS ",sea_rocks," INLAND WAREHOUSE BLOCKS ",master)
	assert(island==108 and sea_rocks>0 and master>0)
	var port=preload("res://view/harbor.gd")
	for k in 2:
		var line=[]
		for j in [k,k+2]:
			var d=Vector3.BACK.rotated(Vector3.UP,port.ANGLES[j])
			line.append(Vector2(port.DOCKS[j])+Vector2(.5,.5)+Vector2(d.x,d.z)*3.11)
		var n=(line[1]-line[0]).normalized().orthogonal()
		for step in 101:
			var v=step*.01
			for offset in [-1.04,0.,1.04]:
				var p=line[0].lerp(line[1],v)+n*offset*(.69+.31*sin(PI*v))
				assert(w.terrain_at(Vector2i(p))==T.SEA)
	print("SHORE AND ROUTES VERIFIED")
	quit()

