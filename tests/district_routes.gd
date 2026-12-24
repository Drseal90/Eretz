extends SceneTree

const Roads=preload("res://sim/roads.gd")
var w=preload("res://sim/world.gd").new()
var m=preload("res://sim/trails.gd").new()
var f=preload("res://sim/food91.gd").new()

func _init():
	w.setup(8,5)
	f.host=weakref(self)
	f.width=w.width
	f.height=w.height
	for i in 40:
		m.net.add_point(i,Vector2(w.cell_of(i)))
		m.state(i).hits=50
	check_routes()
	m.net.remove_point(11)
	m.cells[13].hits=49
	w.levels[14]=3
	check_routes()
	m.cells.erase(13)
	m.bridges[13]=true
	w.levels[14]=1
	check_routes()
	print("DISTRICT ROUTES OK")
	quit()

func check_routes():
	for destinations in [[],[3],[10,39],[11],[13],[14]]:
		var sources=PackedInt32Array(destinations)
		var start=PackedInt32Array([8,16])
		var expected=Roads.distances(f,sources)
		var path=Roads.path(f,start,sources)
		if destinations==[11] and not m.net.has_point(11): assert(path.is_empty())
		f.begin_routes(self)
		assert(Roads.distances(f,sources)==expected)
		assert(Roads.path(f,start,sources)==path)
		f.end_routes()
