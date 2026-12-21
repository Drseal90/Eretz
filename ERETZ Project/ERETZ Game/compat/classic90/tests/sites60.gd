extends SceneTree
var h
var t
var cam
var tag="53"
func _init(): call_deferred("run")
func run():
	change_scene_to_file("res://main.tscn")
	for f in 26: await process_frame
	h=current_scene.road_lab
	h.rate=0
	print("RUN START ",h.port.snapshot())
	h.land.nature_paused=true
	h.land.sea_paused=true
	t=h.homes
	cam=h.land.camera

	for c in t.plots: print("LOT ",[c.x,c.y,t.plots[c],t.life.families[c].plan,t.life.families[c].turn])
	for l in [7]:
		for x in range(1,80):
			for y in range(2,58):
				var c=Vector2i(x,y)
				for d in 4:
					var p=t.doorstep(c,t.size(l),d)
					if not h.w.in_bounds(p) or t.check(c,l,null).error!="": continue
					for i in range(1,6):
						var a=p+t.DIRECTIONS[d]*i
						if not h.w.in_bounds(a) or h.w.index_of(a) in t.taken: break
						if h.m.level(h.w.index_of(a))>=3:
							print("SITE ",[x,y,l,d,i])
							break
	quit()
