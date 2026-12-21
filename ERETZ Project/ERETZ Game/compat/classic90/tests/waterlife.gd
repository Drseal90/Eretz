extends SceneTree
func _init(): call_deferred("run")
func run():
	var folder=OS.get_cmdline_user_args()[-1].trim_prefix("--output=")
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 14: await process_frame
	game._view_hint.visible=false
	var shore=game.world3d.riparian
	var life=shore.life
	var fail=0
	print("Fish ",life.fish.size()," dragonflies ",life.darts.size()," herons ",life.birds.size()," sites ",shore.edge_sites.size())
	if life.fish.size()!=30 or life.birds.size()!=3 or life.darts.size()<5: fail+=1
	var dry=0
	var closest=10.
	var fastest=0.
	for i in 360:
		var seen=[]
		for f in life.fish:
			var p=life.path(f[2],f[3],i*.05)
			for other in seen: closest=minf(closest,p.distance_to(other))
			seen.append(p)
			fastest=maxf(fastest,p.distance_to(life.path(f[2],f[3],i*.05+.05))/.05)
			var sample=preload("res://view/sea.gd").at(life.field,p)
			if sample[0]<=.21 or sample[1]<=.19: dry+=1
	print("Out of range ",dry)
	print("Spacing ",closest," Peak speed ",fastest)
	if dry or closest<.082 or fastest>2.: fail+=1
	if not is_instance_valid(game.world3d.water_reflection): fail+=1
	var old=life.fish[0][0].position
	game.world3d.nature_paused=true
	for i in 4: await process_frame
	if life.fish[0][0].position!=old: fail+=1
	game.world3d.nature_paused=false
	for i in 5: await process_frame
	if life.fish[0][0].position==old: fail+=1
	if "--clip" in OS.get_cmdline_user_args():
		for camera in [19,18,21,20]:
			game._nature_camera(camera)
			life.t=1.9
			for i in 5: await process_frame
			for j in 144:
				await RenderingServer.frame_post_draw
				if root.get_texture().get_image().save_jpg(folder.path_join("eco%d_%03d.jpg"%[camera,j]),.88)!=OK:
					quit(1)
					return
	print("FAILURES ",fail)
	quit(fail)