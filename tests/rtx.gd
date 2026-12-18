extends SceneTree
func _init(): call_deferred("run")
func run():
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 13: await process_frame
	var land=game.world3d
	var r=land.rtx
	print("MAP ",r.root," pid ",r.pid," status ",r.status)
	for j in 1300:
		if r.pid<=0: break
		await process_frame
	print("READY ",r.ready," ",r.status)
	quit(0 if r.ready else 1)