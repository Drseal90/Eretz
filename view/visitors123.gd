extends Node3D
var ship
var wagons=[]
var path=[]
var visit=-1

func build_ship():
	ship=preload("res://view/fishing_art101.gd").new()
	add_child(ship)
	ship.begin()
	ship.hull(ship.SEA)
	ship.post(0,0,.1,1.77,ship.WOOD,.045)
	ship.rod(Vector3(-.87,1.57,0),Vector3(.87,1.57,0),.05,ship.WOOD)
	for j in 13:
		var x=(j-6)*.12
		ship.box(x,1.06,.13-.22*x*x,.123,.96,.037,ship.FOAM if j%4 else ship.SEA)
	ship.crate(.08,.22,.69)
	ship.bake()
	ship.scale=Vector3.ONE*1.45

func update(h,f,id,b):
	var t=b.until123
	visible=t>0.
	if not visible: return
	if b.type=="seaport":
		if not ship: build_ship()
		var a=clampf((t-3.)/3.,0.,1.)
		var z=clampf((2.7-t)/2.7,0.,1.)
		ship.global_position=Vector3(31.25+1.7*(a+z),h.land._sea_level+.055+.025*sin(t*4.),52.5+6.*(a+z))
		ship.rotation.y=.28+PI*smoothstep(2.65,3.35,t)
		ship.rotation.z=.025*sin(t*3.)
		return
	if visit!=b.visits:
		visit=b.visits
		var origin=-1
		var far=0
		var distances=f.routes[id]
		for i in distances.size():
			if distances[i]>far and distances[i]<=16:
				origin=i
				far=distances[i]
		path=[]
		if origin>=0:
			for c in f.Roads.path(f,PackedInt32Array([origin]),f.trade.dock(id)): path.append(h.ground(f.index_of(c)))
	if path.size()<2:
		hide()
		return
	if not wagons:
		for j in 3:
			var cart=preload("res://view/cart92.gd").new()
			add_child(cart)
			cart.assemble("artisan","Руно")
			wagons.append(cart)
	for j in wagons.size():
		var cart=wagons[j]
		var u=(6.-t)*3.7-j*1.22
		cart.visible=u>=0.
		u=clampf(u,0.,maxf(0.,path.size()-1.-j*1.22))
		var idx=mini(floori(u),path.size()-2)
		cart.global_position=path[idx].lerp(path[idx+1],u-idx)
		var dir=path[idx+1]-path[idx]
		cart.rotation.y=atan2(dir.x,dir.z)
		cart.roll(u*6.,u<path.size()-1.-j*1.22,3)
