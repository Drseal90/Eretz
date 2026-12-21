extends SceneTree
var game
var folder="user://"
var failures=0
func _init(): call_deferred("start")
func key(code):
	var k=InputEventKey.new()
	k.keycode=code
	k.pressed=true
	root.push_input(k,true)
	for j in 5: await process_frame
func snap(id):
	for k in 12: await process_frame
	await RenderingServer.frame_post_draw
	var err=root.get_texture().get_image().save_png(folder.path_join(id+".png"))
	if err!=OK: failures+=1
	print("SAVE ",id," ",err)
func start():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--output="): folder=a.trim_prefix("--output=")
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	for j in 14: await process_frame
	var w=game.world
	var data=JSON.stringify(w.to_dict())
	var land=game.world3d
	var initial=land.settings()
	var meadow=preload("res://view/meadow.gd")
	for variant in 4:
		var close=meadow.mesh(variant,false)
		var distant=meadow.mesh(variant,true)
		if close.surface_get_array_len(0)<=distant.surface_get_array_len(0): failures+=1
		for lod in [close,distant]:
			var mesh_data=lod.surface_get_arrays(0)
			for v in mesh_data[Mesh.ARRAY_VERTEX]:
				if not v.is_finite() or v.y<0. or v.y>1.1: failures+=1
			for idx in mesh_data[Mesh.ARRAY_INDEX]:
				if idx<0 or idx>=mesh_data[Mesh.ARRAY_VERTEX].size(): failures+=1
	var roots=land.canopy.roots(w,[[Vector2(4.08,5.08),1.]])
	var density=roots.get_image()
	if density.get_pixel(24,30).r <= density.get_pixel(26,30).r: failures+=1
	if density.get_pixel(29,30).r != 0.: failures+=1
	if not density.has_mipmaps(): failures+=1
	var bot=preload("res://view/botany.gd").new()
	var flora=preload("res://view/flora.gd")
	for kind in ["palm","acacia","tamarisk","oleander","sage","burnet","broom"]:
		var full=bot.plant(flora,kind,0,false)
		var light=bot.plant(flora,kind,0,true)
		if full!=bot.plant(flora,kind,0,false): failures+=1
		if light.surface_get_array_len(0)>=full.surface_get_array_len(0): failures+=1
		var a=full.surface_get_arrays(0)
		# Changing distance must preserve the forks.
		if kind!="palm":
			var wood:=PackedVector3Array()
			var lod:=PackedVector3Array()
			var low=light.surface_get_arrays(0)
			for i in a[Mesh.ARRAY_VERTEX].size():
				if a[Mesh.ARRAY_TEX_UV][i].x>=0.: wood.append(a[Mesh.ARRAY_VERTEX][i])
			for i in low[Mesh.ARRAY_VERTEX].size():
				if low[Mesh.ARRAY_TEX_UV][i].x>=0.: lod.append(low[Mesh.ARRAY_VERTEX][i])
			if wood!=lod or wood.is_empty(): failures+=1
		var blades:=0
		for uv in a[Mesh.ARRAY_TEX_UV]:
			if uv.x<0.: blades+=1
		if blades<100: failures+=1
		for p in a[Mesh.ARRAY_VERTEX]:
			if not p.is_finite(): failures+=1
		print("BOTANY ",kind," foliage vertices ",blades)
	if land.canopy.humidity(Vector2(12,14))<=land.canopy.humidity(Vector2(34,15)): failures+=1
	await key(KEY_H)
	await key(KEY_F1)
	game.engine_panel.file_path="user://nature-engine-smoke.cfg"
	game.engine_panel.save_profile()
	game.engine_panel.change(2,"preset")
	game.engine_panel.load_profile()
	if land.settings()!=initial: failures+=1
	await snap("engines")
	await key(KEY_F1)
	await key(KEY_X)
	if land.relief.strata.preset!="mixed": failures+=1
	await key(KEY_SPACE)
	await key(KEY_O)
	if land.relief.strata.preset!="red": failures+=1
	await snap("high")
	await key(KEY_O)
	if land.settings()!=initial: failures+=1
	for i in land.relief.strata.profiles.size():
		await snap("ridge"+str(i))
		await key(KEY_F2)
	await key(KEY_SPACE)
	await key(KEY_2)
	for i in 3:
		await snap("garden"+str(i))
		await key(KEY_F3)
	await key(KEY_0)
	if land._herds.animals.is_empty(): failures+=1
	print("HERDS ",land._herds.animals.size())
	for i in 3:
		await snap("animal"+str(i))
		await key(KEY_F4)
	if land.settings()!=initial: failures+=1
	if OS.get_cmdline_user_args().has("--clip"):
		for k in 100:
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_jpg(folder.path_join("frame%03d.jpg"%k),.88)!=OK: failures+=1
	await key(KEY_Y)
	await snap("birds")
	if not land.follow_bird or not land.flock.visible: failures+=1
	for i in 3:
		await key(KEY_Z)
		await snap(["eagle","storks","grovebirds"][i])
		var group=land.air_groups[i]
		if land.sky_focus!=i+1 or not group.visible or not group.get_child_count(): failures+=1
		elif group.get_child_count()>0:
			var first=group.get_child(0)
			var pos=first.position
			await key(KEY_SPACE)
			var frozen=first.position
			for k in 6: await process_frame
			if first.position!=frozen: failures+=1
			await key(KEY_SPACE)
			if first.position==pos: failures+=1
	var data0=land.settings()
	data0[1].quality="invalid"
	if land.restore_engines(data0) or land.settings()!=initial: failures+=1
	for i in 3:
		game.engine_panel.change(i,"debug")
		game.engine_panel.change(i,"quality")
		if not land.engines()[i].debug or land.engines()[i].quality!=0: failures+=1
	await key(KEY_1)
	await snap("analysis")
	if not land.restore_engines(initial): failures+=1
	var t=land.motion.time
	for i in 12: await process_frame
	if land.motion.time<=t: failures+=1
	await key(KEY_SPACE)
	var clocks=[land.motion.time,land.canopy.time,land.sea.time]
	for i in 15: await process_frame
	if clocks!=[land.motion.time,land.canopy.time,land.sea.time]: failures+=1
	await key(KEY_SPACE)
	if data!=JSON.stringify(w.to_dict()): failures+=1
	print("ENGINE TEST ",land.settings()," FAILURES ",failures)
	quit(failures)

