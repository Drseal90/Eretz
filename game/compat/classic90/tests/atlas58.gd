extends SceneTree
func _init():
	var w=preload("res://tools/sea_stand.gd").make(true)
	var totals=[0,0,0,0,0]
	for y in w.height:
		var line=""
		for x in w.width:
			var v=w.terrain_at(Vector2i(x,y))
			line+=".++#fbsw??~"[v]
			if v==7: totals[3 if x>=61 else 4]+=1
			elif v!=10: totals[2 if x>=61 else (1 if x>=38 and x<=50 and y>=50 else 0)]+=1
		if y<63: print("%02d "%y,line)
	print("AREA ",totals)
	quit()
