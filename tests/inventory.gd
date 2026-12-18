extends SceneTree
func _init(): call_deferred("run")
func run():
	var folder=OS.get_cmdline_user_args()[-1].trim_prefix("--output=")
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 14: await process_frame
	game._view_hint.visible=false
	var land=game.world3d
	game._nature_camera(24)
	for group in [land._plants,land._grass,land._fauna]:
		var stats={}
		for n in group.get_children():
			var key=str(n.get_meta("flora",[""])[0])+str(n.get_meta("fauna",-1))+" "+str(n.visibility_range_begin)
			if not stats.has(key): stats[key]=[0,0]
			var m=n.multimesh
			stats[key][0]+=m.instance_count
			stats[key][1]+=m.mesh.surface_get_array_len(0)*m.instance_count
		print(stats)
	print("Fish ",land.riparian.life.fish.size()," darts ",land.riparian.life.darts.size())
	quit()