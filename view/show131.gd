extends Node
var a
func _ready():
	process_mode=Node.PROCESS_MODE_ALWAYS
	a=get_parent().atlas
	for j in 21: await get_tree().process_frame
	var h=get_parent().road_lab
	h.rate=1
	h.slot="demo-scroll-131"
	h.first90=0.
	var f=h.rain89.net.food
	f.trade.refresh(h)
	var depot=f.Foreign.find(f,"warehouse")
	for type in f.Foreign.TYPES:
		var c=Vector2i(28,46)
		if type=="caravan123":
			for y in range(12,33):
				for x in range(4,24):
					var p=Vector2i(x,y)
					var q=f.plan(h,p,type)
					if q.error: continue
					var roads=f.Roads.access(f,q.ids.map(func(i):return f.cell_of(i)))
					if f.Roads.nearest(f.routes[depot],roads)>=0: c=p
				if c.y!=46: break
		print("PLAN ",type,c,f.plan(h,c,type))
		f.supply_panel.toggle()
		f.customs.open(type)
		f.customs.focus_site()
		assert(h.mode==9 and f.kind==type)
		f.input(h,c,f.index_of(c))
		print("BUILT ",h.hint.text)
		h.choose(0)
		var id=f.Foreign.find(f,type)
		assert(id>=0)
		print("LINK ",f.Foreign.link(f,id), " ",f.Foreign.reason(f,id))
		assert(f.Foreign.link(f,id)==depot)

	h.port.closed81=false
	f.market.ledger.d.mode=2
	f.customs.hide()
	h.choose(0)
	a.open_map()
	a.action("home")
	a.selected=3
	a.action("assign")
	a.selected=2
	a.action("assign")
	a.action("clear")
	a.center=Vector2(828,439)
	a.zoom=3.4
	a.layout()
	while a.direction: await get_tree().process_frame
