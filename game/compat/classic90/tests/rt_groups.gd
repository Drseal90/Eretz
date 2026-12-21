extends SceneTree
func _init(): call_deferred("run")
func run():
	var folder=OS.get_cmdline_user_args()[-1].trim_prefix("--output=")
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 14: await process_frame
	game._view_hint.visible=false
	var land=game.world3d
	game._nature_camera(22)
	var live=land.live
	for i in 250:
		if live.active or live.failed: break
		await process_frame
	print("RT ",live.active," ",live.folder," items ",live.items.size())
	if not live.active: quit(2);return
	land.nature_paused=true
	var errors=0
	for kind in [4,5,3,6,1,10,2]:
		var targets=[]
		var pos=Vector3.ZERO
		for entry in live.items:
			var n=entry[0]
			if entry[1]!=kind or not n.is_visible_in_tree(): continue
			if entry[2]>=0 and kind>=4 and n.multimesh.get_instance_custom_data(entry[2]).a<.5: continue
			if targets.is_empty():
				pos=n.global_position if entry[2]<0 else n.multimesh.get_instance_transform(entry[2]).origin
			targets.append([entry,n])
		if targets.is_empty(): print(kind," no visible instances");continue
		if kind in [1,2,10]: pos=Vector3(12.,0.,10.)
		land.orbit.target=pos
		land.orbit.goal_target=pos
		land.orbit.dist=13.
		land.orbit.goal_dist=13.
		for i in 14: await process_frame
		var first=live.atlas.get_image().get_data()
		for pair in targets: pair[0][0]=null
		for i in 12: await process_frame
		var last=live.atlas.get_image().get_data()
		for pair in targets: pair[0][0]=pair[1]
		var shadow=0
		var mirror=0
		for i in range(0,last.size(),4):
			if last[i]!=first[i]: mirror+=1
			if last[i+3]!=first[i+3]: shadow+=1
		print("kind ",kind," objects ",targets.size()," shadow ",shadow," reflection ",mirror)
		if not shadow or not mirror: errors+=1
	print("FAILURES ",errors)
	quit(errors)