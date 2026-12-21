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
	for j in 6:
		h.handle(e)
		for i in 6: await process_frame
		var b=f.buildings[f.selected]
		print("TEST ",b.type)
		var node=f.models[f.selected]
		var key=["ingot","sluice","chisel","slab","calcine","jar106"][j]
		var item=["Золотой слиток","Серебряный концентрат","Тёсаный блок","Базальтовая плита","Жжёный гипс","Пигмент"][j]
		b.batch=item
		b.last104=item
		b.processing=f.Works.PATH[item].split(" ").find(key)*3.+1.35
		f.due=0.
		for i in 6: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../"+b.type+".png"))
	f.yard.toggle()
	f.yard.toggle()
	for i in 6: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../Depot106.png"))
	quit()