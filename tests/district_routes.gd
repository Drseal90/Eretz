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
	check_dispatch()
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

var rain89={}
func ground(i):
	var c=w.cell_of(i)
	return Vector3(c.x,0,c.y)

func check_dispatch():
	rain89={net={food=f}}
	var water=preload("res://sim/water108.gd").new()
	var left=Vector2i(0,0)
	var right=Vector2i(6,0)
	var dest=Vector2i(3,0)
	for stock in [90.,99.]:
		var tanks={left:{ "stock":90. },right:{ "stock":stock },dest:{ "stock":20. }}
		var s={fleet=[],serial=0}
		water.schedule(self,s,tanks)
		assert(f.routing_depth==0)
		assert(s.fleet.size()==1)
		var source=left if stock==90. else right
		assert(s.fleet[0].source==source)
		var start=PackedInt32Array([w.index_of(source+water.ENTRY)])
		var end=PackedInt32Array([w.index_of(dest+water.ENTRY)])
		assert(s.fleet[0].road==Roads.path(f,start,end))
		assert(tanks[source].stock==stock-water.LOAD)
