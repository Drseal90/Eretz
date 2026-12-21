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
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://frames106"))
	var shots={}
	var n=0
	var captured=false
	f.trade.refresh(h)
	for month in 4:
		for tick in 100:
			var j=0
			if month==0: j=0 if tick<40 else 1 if tick<60 else 2 if tick<80 else 3
			elif month==1: j=4 if tick<37 else 5 if tick<68 else 0
			else: j=1 if month==2 else 0
			f.due=0.
			f.tick(h,.15,.15)
			h.rain89.update(h,.15)
			var at=-1
			for id in f.buildings:
				var b=f.buildings[id]
				if b.type==f.Works.MINES[j]: at=id
				if b.type in f.Works.MINES and b.has("loading102") and b.loading102.time>.9 and not captured:
					captured=true
					print("TEST load ",b.type)
			if f.selected!=at:
				f.roster.refresh(h,f)
				f.roster.visit(f.roster.ids.find(at))
			var b=f.buildings[at]
			if b.has("loading102"): print("TEST video ",n," ",b.loading102.k)
			await process_frame
			await RenderingServer.frame_post_draw
			var im=root.get_texture().get_image()
			im.save_jpg(ProjectSettings.globalize_path("res://frames106/%04d.jpg"%n),.92)
			n+=1
		f.advance(h)
		h.m.next_day(h.game.weather.rain())
		h.homes.life.advance()
	print("TEST captured ",n)
	quit()