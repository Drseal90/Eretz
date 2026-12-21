extends SceneTree
const Map=preload("res://tools/sea_stand.gd")
const Coast=preload("res://tools/mainland.gd")
func measure(w,seed):
	var queue=[seed]
	var cells={}
	while queue:
		var c=queue.pop_back()
		if c in cells or not w.in_bounds(c) or not Coast.dry(w.terrain_at(c)): continue
		cells[c]=w.terrain_at(c)
		for d in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]: queue.append(c+d)
	return cells
func _init():
	var a=Map.make(true,false)
	Coast.grow(a,false)
	var b=Map.make(true)
	var one=measure(a,Vector2i.ZERO)
	var two=measure(b,Vector2i.ZERO)
	var island=measure(a,Map.ISLAND)
	print("AREA ",one.size()," ",two.size()," ISLAND ",island.size())
	assert(two.size()==one.size()+roundi(one.size()*.3))
	assert(island==measure(b,Map.ISLAND))
	for i in a.terrain.size():
		var c=a.cell_of(i)
		if c.distance_to(Map.ISLAND)<12 or a.terrain[i]==7: assert(a.terrain[i]==b.terrain[i])
		if Coast.dry(b.terrain[i]): assert(c in two or c in island)
	for y in range(21,50):
		var line=""
		for x in 64: line+=".++#fbs~w?~"[b.terrain_at(Vector2i(x,y))]
		print(y," ",line)
	print("SHORE OK")
	quit()


