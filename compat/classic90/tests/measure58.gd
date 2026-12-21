extends SceneTree
const Map=preload("res://tools/sea_stand.gd")
func counts(w,center):
	var result=[0,0,0,0,0]
	var todo=[center]
	var island={}
	while todo.size():
		var c=todo.pop_back()
		if c in island or w.terrain_at(c) in [7,10]: continue
		island[c]=true
		for d in [Vector2i.LEFT,Vector2i.DOWN,Vector2i.UP,Vector2i.RIGHT]: todo.append(c+d)
	for i in w.terrain.size():
		var c=w.cell_of(i)
		if w.terrain[i]==10: continue
		if w.terrain[i]==7: result[3 if c.x>=61 else 4]+=1
		else: result[1 if c in island else (2 if c.x>=61 else 0)]+=1
	return result
func _init():
	var a=counts(Map.legacy(true,true),Map.ISLAND)
	var b=counts(Map.make(true),preload("res://tools/valley58.gd").ISLAND)
	print("FOOTHILLS ISLAND BANKS RIVER OASIS ",a," -> ",b)
	for i in a.size(): assert(b[i]==roundi(a[i]*1.30))
	print("AREA VERIFIED")
	quit()
