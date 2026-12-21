extends SceneTree
## Живая проверка игры. Запускает настоящую игру в окне и «играет» в неё подставными
## мышью и клавишами, как человек: приближает, крутит и двигает камеру, включает слои,
## ставит на паузу, прокладывает дорогу, переключает плоский вид и обратно. По ходу
## снимает экран, меряет скорость и печатает, что получилось. Запуск:
##   Godot_Console.exe --path . --script res://tools/live_test.gd -- --map=giva_relief --settle --months=54 --out=<папка для снимков>
## Ключи игры (--map, --settle, --months …) действуют как обычно; --out — куда класть
## снимки (без него снимков нет). Проверка ничего не сохраняет: файл карты и
## сохранения не трогаются, проложенная дорога живёт только до закрытия окна.

var _out := ""
var _fails := 0
var _passed := 0


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
	change_scene_to_file("res://main.tscn")
	_run.call_deferred()


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _check(ok: bool, text: String) -> void:
	if ok:
		_passed += 1
	else:
		_fails += 1
	print("LIVE %s: %s" % ["да" if ok else "НЕТ", text])


func _shot(name: String) -> void:
	if _out == "":
		return
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png(_out.path_join(name + ".png"))


func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	await process_frame
	await process_frame


func _move(pos: Vector2, relative := Vector2.ZERO) -> void:
	var event := InputEventMouseMotion.new()
	event.position = pos
	event.global_position = pos
	event.relative = relative
	await _send(event)


func _button(pos: Vector2, button: MouseButton, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = pressed
	event.position = pos
	event.global_position = pos
	await _send(event)


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	await _send(event)


func _tap(code: Key) -> void:
	await _key(code, true)
	await _key(code, false)


## Средняя скорость за время: кадров в секунду.
func _speed(seconds: float) -> float:
	var frames := Engine.get_frames_drawn()
	var from := Time.get_ticks_msec()
	await _wait(seconds)
	return (Engine.get_frames_drawn() - frames) * 1000.0 / maxf(Time.get_ticks_msec() - from, 1.0)


func _run() -> void:
	while current_scene == null or current_scene.get("world3d") == null:
		await process_frame
	var game: Node = current_scene
	# Первые секунды игра строит карту и проживает месяцы пробного поселения.
	await _wait(8.0)
	var view: Vector2 = root.get_visible_rect().size
	var mid := view * 0.5
	var orbit: RefCounted = game.world3d.orbit
	print("LIVE карта %s: %d×%d клеток, жителей %d, дорог %d, построек %d, окно %d×%d" % [
		game.world.map_name, game.world.width, game.world.height, game.world.population(), game.world.road_count(),
		game.world.buildings.size(), int(view.x), int(view.y)])
	# Проверка идёт от объёмного вида, каким бы ни был выбор игрока в прошлый раз.
	var was_classic: bool = orbit.is_classic()
	game._set_classic(false, true)
	_check(game._mode3d, "игра открылась в объёмном виде")
	await _move(mid)
	await _shot("1_start")
	var fps_far := await _speed(4.0)
	_check(fps_far >= 30.0, "скорость на общем виде — %d кадров в секунду" % int(fps_far))

	# Колесо мыши: приближение.
	var dist0: float = orbit.goal_dist
	for i in 9:
		await _button(mid, MOUSE_BUTTON_WHEEL_UP, true)
	await _wait(1.5)
	_check(orbit.goal_dist < dist0 * 0.6, "колесо мыши приближает (с %d до %d клеток)" % [int(dist0), int(orbit.goal_dist)])
	await _shot("2_blizko")
	var fps_near := await _speed(4.0)
	_check(fps_near >= 30.0, "скорость вблизи — %d кадров в секунду" % int(fps_near))

	# Правая кнопка мыши: поворот и наклон.
	var yaw0: float = orbit.goal_yaw
	var tilt0: float = orbit.goal_tilt
	await _button(mid, MOUSE_BUTTON_RIGHT, true)
	for i in 30:
		await _move(mid + Vector2(i * 8.0, i * 2.0), Vector2(8.0, 2.0))
	await _button(mid + Vector2(240, 60), MOUSE_BUTTON_RIGHT, false)
	await _wait(1.0)
	_check(absf(orbit.goal_yaw - yaw0) > 0.5 and absf(orbit.goal_tilt - tilt0) > 0.05, "правая кнопка мыши крутит и наклоняет карту (поворот на %d°)" % int(rad_to_deg(absf(orbit.goal_yaw - yaw0))))
	await _shot("3_povorot")

	# Клавиши: E — поворот, W — вперёд, колесо назад — удаление.
	yaw0 = orbit.goal_yaw
	await _key(KEY_E, true)
	await _wait(1.2)
	await _key(KEY_E, false)
	_check(absf(orbit.goal_yaw - yaw0) > 0.5, "клавиша E поворачивает карту (на %d°)" % int(rad_to_deg(absf(orbit.goal_yaw - yaw0))))
	var at0: Vector3 = orbit.goal_target
	await _key(KEY_W, true)
	await _wait(0.8)
	await _key(KEY_W, false)
	_check(orbit.goal_target.distance_to(at0) > 1.0, "клавиша W двигает камеру (на %.1f клетки)" % orbit.goal_target.distance_to(at0))
	for i in 5:
		await _button(mid, MOUSE_BUTTON_WHEEL_DOWN, true)
	await _wait(1.5)
	await _shot("4_krugom")

	# Слои: вода и хлеб.
	await _tap(KEY_F1)
	await _wait(0.6)
	_check(game.overlay.layer != "", "F1 включает слой воды")
	await _shot("5_sloj_vody")
	await _tap(KEY_F1)
	await _wait(0.3)
	_check(game.overlay.layer == "", "F1 ещё раз — слой выключен")

	# Пауза.
	var speed0: int = game.clock.speed
	await _tap(KEY_SPACE)
	_check(game.clock.speed == 0, "пробел ставит игру на паузу")
	await _tap(KEY_SPACE)
	_check(game.clock.speed != 0, "пробел снова — игра идёт (скорость %d, была %d)" % [game.clock.speed, speed0])

	# Дорога: клавиша 1 и провести мышью с зажатой левой кнопкой.
	await _tap(KEY_HOME)
	await _wait(1.5)
	var roads0: int = game.world.road_count()
	await _tap(KEY_1)
	_check(game._tool == "road", "клавиша 1 берёт инструмент «дорога»")
	var from := Vector2.ZERO
	# Ищем на экране место, где дорогу можно проложить и где карту не закрывает панель.
	for y in range(int(view.y * 0.20), int(view.y * 0.80), 40):
		for x in range(int(view.x * 0.10), int(view.x * 0.80), 60):
			if from != Vector2.ZERO:
				break
			var open := true
			for k in [0, 7, 14]:
				var p := Vector2(x + k * 9.0, y + k * 3.0)
				var cell: Vector2i = game.world3d.pick(p)
				if not game.world.in_bounds(cell) or game.world.check_road(cell) != "":
					open = false
			if not open:
				continue
			await _move(Vector2(x, y))
			var first: Control = root.gui_get_hovered_control()
			await _move(Vector2(x + 126, y + 42))
			if first == null and root.gui_get_hovered_control() == null:
				from = Vector2(x, y)
	_check(from != Vector2.ZERO, "на экране есть место для дороги")
	if from != Vector2.ZERO:
		await _move(from)
		await _wait(0.2)
		await _button(from, MOUSE_BUTTON_LEFT, true)
		for i in 14:
			await _move(from + Vector2(i * 9.0, i * 3.0), Vector2(9.0, 3.0))
			await _wait(0.03)
		await _button(from + Vector2(126, 42), MOUSE_BUTTON_LEFT, false)
		await _wait(0.5)
		_check(game.world.road_count() > roads0, "дорога прокладывается мышью (%d клеток)" % (game.world.road_count() - roads0))
		await _shot("6_doroga")
	await _tap(KEY_ESCAPE)
	_check(game._tool == "", "Esc убирает инструмент")

	# Плоский вид и обратно.
	await _tap(KEY_F6)
	await _wait(1.5)
	_check(not game._mode3d, "F6 включает плоскую карту")
	await _shot("7_ploskaya")
	await _tap(KEY_F6)
	await _wait(1.5)
	_check(game._mode3d, "F6 ещё раз — снова объёмная карта")

	# Одна клавиша: классическая 2D-изометрия и обратно. Взгляд остаётся на месте.
	await _move(mid)
	var seen: Vector2i = game.world3d.pick(mid)
	await _tap(KEY_F10)
	await _wait(0.3)
	_check(orbit.narrow > 0.0 and not orbit.iso, "F10: перспектива уходит плавно, не щелчком")
	await _shot("7a_perehod")
	await _wait(1.5)
	_check(orbit.iso and orbit.is_classic() and game.world3d.sun_on_screen, "F10 включает классическую 2D-изометрию: без перспективы, свет слева сверху")
	var part: float = orbit.yaw / (PI * 0.5)
	_check(absf(part - roundf(part)) < 0.01 and absf(orbit.tilt - PI / 6.0) < 0.01, "классика: вид «ромбом», наклон 30°")
	var kept: Vector2i = game.world3d.pick(mid)
	_check(absi(kept.x - seen.x) + absi(kept.y - seen.y) <= 2, "классика: в середине экрана то же место (%s → %s)" % [seen, kept])
	await _shot("7b_klassika")
	var quarter0: float = orbit.goal_yaw
	await _tap(KEY_E)
	await _wait(1.0)
	_check(absf(orbit.yaw - quarter0 - PI * 0.5) < 0.01, "классика: E поворачивает ровно на четверть оборота")
	await _shot("7c_klassika_povorot")
	await _tap(KEY_F10)
	await _wait(1.8)
	_check(not orbit.iso and orbit.narrow == 0.0 and not orbit.is_classic() and not game.world3d.sun_on_screen, "F10 ещё раз — снова объёмный вид с перспективой")
	kept = game.world3d.pick(mid)
	_check(absi(kept.x - seen.x) + absi(kept.y - seen.y) <= 2, "объёмный вид: взгляд на том же месте (%s → %s)" % [seen, kept])
	if was_classic:
		await _tap(KEY_F10)
		await _wait(1.0)

	# Время идёт: за несколько секунд календарь сдвигается, люди ходят.
	game.clock.set_speed(3)
	var stamp := [game.world.year, game.world.month]
	await _wait(12.0)
	_check([game.world.year, game.world.month] != stamp, "время идёт: был месяц %d года %d, стал месяц %d года %d" % [stamp[1], stamp[0], game.world.month, game.world.year])
	await _shot("8_konec")
	print("LIVE итог: пройдено %d, не прошло %d" % [_passed, _fails])
	quit(1 if _fails > 0 else 0)
