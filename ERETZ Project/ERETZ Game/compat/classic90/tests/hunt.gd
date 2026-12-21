extends SceneTree
func _init(): call_deferred("run")
func run():
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 12: await process_frame
	var life=game.world3d.riparian.life
	var failures=0
	for seed_id in [2805,2807,2812]:
		var h=preload("res://view/hunting.gd").new()
		h.setup(life,seed_id)
		var positions={}
		var jumps=0
		var dry=0
		var old=h.birds[0].p
		var prior=0
		for j in 2160:
			h.advance(1./30.,0.)
			var b=h.birds[0]
			if old.distance_to(b.p)>.14: jumps+=1
			old=b.p
			if b.state=="fly": positions[b.dest]=true
			if j%5==0:
				for f in h.shoal:
					if f.hide==0. and not h.wet(f.p): dry+=1
			if prior!=h.strikes and j<660:
				print("strike ",j/30.," bird ",h.birds.find_custom(func(x):return x.state=="strike" and x.age<.05))
			prior=h.strikes
		print(seed_id," strikes ",h.strikes," catches ",h.catches," escapes ",h.escapes," flights ",h.flights," unique ",positions.size()," respawns ",h.respawns," dry ",dry," jumps ",jumps)
		if jumps or dry or h.strikes==0 or h.catches==0 or h.catches>=h.strikes or h.escapes==0 or positions.size()<2: failures+=1
	print("FAILURES ",failures)
	quit(failures)