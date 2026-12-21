extends SceneTree
func _init(): call_deferred("run")

func fail(message):
	push_error(message)
	quit(1)

func run():
	for flag in ["--sea-stand","--nature","--view","--quarter"]:
		if not OS.get_cmdline_user_args().has(flag):
			fail("Для демонстрации берега требуется "+flag)
			return
	set_meta("shore_demo89",true)
	if change_scene_to_file("res://main.tscn")!=OK:
		fail("Не удалось открыть сцену побережья")
		return
	for i in 52: await process_frame
	var h=current_scene.road_lab
	for i in 600:
		if h!=null and h.ready_map and h.fleet.hydro.available: break
		await process_frame
	if h==null or not h.ready_map or not h.fleet.hydro.available or not h.shore_demo89:
		fail("Не удалось подготовить рельеф и море")
		return
	# При каждом запуске показываем оригинал. F9 открывает запись игрока.
	if not h.restore(false,true):
		fail("Ошибка загрузки демонстрации побережья. "+h.hint.text)
		return
	var ocean=h.fleet.hydro.ocean
	if h.homes.plots.size()!=137 or h.m.cells.size()!=689 or h.fleet.ships.size()!=2 or h.rate!=0 or ocean.result.size()<=ocean.LEN+15 or ocean.result[ocean.LEN+15]<=0:
		fail("Неполное состояние демонстрации побережья")
		return
	var o=h.land.orbit
	o.goal_target=Vector3(68,0,26)
	o.goal_dist=44.
	o.goal_tilt=deg_to_rad(61.)
	o.goal_yaw=deg_to_rad(13.)
	o.snap()
	for i in 6: h.fleet.currents.pressed.emit()
	h.box.show()
	h.panel.show()
	h.hint.text="Нагон · оранжевым показана вода на суше. Нажмите ×1, чтобы продолжить."
	for i in 12: await process_frame
	if "--verify89" in OS.get_cmdline_user_args():
		if not h.box.is_visible_in_tree() or h.rate!=0 or ocean.result[ocean.LEN+15]<=0:
			fail("Нарушена пауза, состояние берега или видимость панели управления")
			return
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_jpg("user://demo89.jpg",.95)!=OK:
			fail("Не удалось сохранить контрольный кадр")
			return
		print("DEMO 89 VERIFIED ",h.homes.plots.size()," houses. Wet tiles ",ocean.result[ocean.LEN+15]," roads ",h.m.cells.size()," ships ",h.fleet.ships.size())
		quit()