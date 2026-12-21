extends SceneTree
func _init(): call_deferred("run")
func run():
	change_scene_to_file("res://main.tscn")
	for i in 48: await process_frame
	var h=current_scene.road_lab
	h.rate=0
	h.first90=0.
	var f=h.rain89.net.food
	var e=InputEventKey.new()
	e.pressed=true
	e.shift_pressed=true
	e.keycode=KEY_5
	h.slot="user://preview107.dat"
	f.trade.refresh(h)
	f.roster.refresh(h,f)
	for k in ["gold","silver","ashlar","claybank","sand","salt"]:
		for id in f.buildings:
			if f.buildings[id].type!=k: continue
			f.roster.visit(f.roster.ids.find(id))
			var o=h.land.orbit
			o.goal_dist=12.
			o.goal_tilt=.94
			o.snap()
			for i in 7: await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../"+k+"107.png"))
	e.keycode=KEY_F10
	e.shift_pressed=false
	h.handle(e)
	for i in 7: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../stats107.png"))
	h.handle(e)
	for k in f.Works.MINES:
		f.choose(h,k)
		print("TEST ",k," available ",f.locations107.size()," inland ",f.plan(h,Vector2i(42,36),k).error)
		if k=="gold":
			e.keycode=KEY_G
			h.handle(e)
			for i in 5: await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../veins107.png"))
	print("TEST salt at lake ",preload("res://sim/geology107.gd").reason(h,Vector2i(12,14),"salt"))
	quit()