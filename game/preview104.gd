extends SceneTree
func _init(): call_deferred("run")
func run():
	change_scene_to_file("res://main.tscn")
	for i in 48: await process_frame
	var h=current_scene.road_lab
	h.rate=0
	var f=h.rain89.net.food
	h.set_process(false)
	f.roster.refresh(h,f)
	var o=h.land.orbit
	var folder=ProjectSettings.globalize_path("res://../../../work/film104/")
	DirAccess.make_dir_recursive_absolute(folder)
	h.hide()
	var layer=CanvasLayer.new()
	root.add_child(layer)
	layer.layer=120
	var caption=Label.new()
	layer.add_child(caption)
	caption.position=Vector2(32,28)
	caption.add_theme_font_size_override("font_size",23)
	caption.add_theme_color_override("font_color",Color("ffeaba"))
	var skin=StyleBoxFlat.new()
	skin.bg_color=Color("222623ec")
	skin.set_corner_radius_all(10)
	skin.set_content_margin_all(13)
	caption.add_theme_stylebox_override("normal",skin)
	var list=[["grove","Корзина"],["pit","Зернотёрка"],["kilns","Кирпич"],["joiner","Мебель"],["flax","Покрывало"],["hides","Сандалии"],["forge","Руда"],["forge","Орудия"],["cook","Лепёшка"],["milkroom","Сыр"],["press","Вино"],["dry","Вяленая рыба"]]
	var frame=0
	for spec in list:
		var k=spec[1]
		for i in f.roster.ids.size():
			var id=f.roster.ids[i]
			if f.buildings[id].type!=spec[0]: continue
			var b=f.buildings[id].duplicate(true)
			f.roster.visit(i)
			var m=f.models[id]
			var artisan=b.type in f.Works.SITES
			var path=(f.Works.PATH[k] if artisan else f.Works.FOOD[k]).split(" ")
			b.last104=k
			b.batch=k
			b.waiting=""
			b.queue104=[[k,2,3]]
			for j in 60:
				var progress=j/60.*path.size()
				b.processing=progress*(3. if artisan else .92)
				m.animate_site(b,1,0.)
				caption.text="%02d   /   %s     •     %s   ·   %s"%[frame/60+1,f.names[b.type],k,f.Works.TITLE[path[int(progress)]]]
				o.goal_dist=4.64-.43*sin(PI*j/60.)
				o.snap()
				await process_frame
				await RenderingServer.frame_post_draw
				var img=root.get_texture().get_image()
				img.save_jpg(folder+"%04d.jpg"%frame,.94)
				frame+=1
			print("TEST ",b.type," ",frame)
			break
	quit()
