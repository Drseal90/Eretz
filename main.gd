extends Node2D
## Главная сцена: связывает мир (sim), отрисовку (view) и панель (ui),
## разбирает мышь и клавиатуру.

const World = preload("res://sim/world.gd")
const MapGen = preload("res://sim/map_gen.gd")
const SaveGame = preload("res://sim/save_game.gd")
const Terrain = preload("res://sim/terrain.gd")
const Iso = preload("res://view/iso.gd")
const MapView = preload("res://view/map_view.gd")
const CursorView = preload("res://view/cursor_view.gd")
const WalkersView = preload("res://view/walkers_view.gd")
const OverlayView = preload("res://view/overlay_view.gd")
const WeatherView = preload("res://view/weather_view.gd")
const Land3D = preload("res://view/land3d.gd")
const ModelExport = preload("res://view/model_export.gd")
const Settle = preload("res://sim/settle.gd")
const Orbit = preload("res://view/orbit.gd")
const Wind = preload("res://view/wind.gd")
const Hud = preload("res://ui/hud.gd")
const Style = preload("res://ui/style.gd")
const Balance = preload("res://data/balance.gd")
const Calendar = preload("res://sim/calendar.gd")
const Roads = preload("res://sim/roads.gd")
const Clock = preload("res://sim/clock.gd")
const Month = preload("res://sim/month.gd")
const Water = preload("res://sim/water.gd")
const MapFile = preload("res://sim/map_file.gd")
const MapEdit = preload("res://sim/map_edit.gd")
const MapCheck = preload("res://sim/map_check.gd")
const Sea = preload("res://view/sea.gd")
const SeaStand = preload("res://tools/sea_stand.gd")

## Карта, с которой открывается игра; если её нет — пробная из генератора.
const FIRST_MAP := "giva"
## Приставка инструментов редактора карт.
const EDIT := "ed:"
const MAP_SIZE := 80
const FIRST_SEED := 1020
const SAVE_PATH := "user://saves/slot1.json"
const SETTINGS_PATH := "user://settings.cfg"
const PAN_SPEED := 900.0
const ZOOM_MIN := 0.15
const ZOOM_MAX := 2.5
const ZOOM_STEP := 1.15
const TURN_SPEED := 1.7
const TIP_SPEED := 0.8
const ORBIT_PER_PIXEL := 0.006
const CLICK_SLACK := 5.0

var world: RefCounted
var clock := Clock.new()
var walkers: Node2D
var weather: Node2D
var overlay: Node2D
var map_view: Node2D
var cursor: Node2D
var camera: Camera2D
var hud: CanvasLayer
var world3d: Node3D
var wind := Wind.new()
var _mode3d := false
var _orbiting := false
## Осмотр карты (ключ --view): панелей и инструментов нет, внизу — подсказка.
var _viewing := false
var _view_hint: CanvasLayer
var _view_label: Label
var engine_panel
func pause_nature():
	world3d.nature_paused=not world3d.nature_paused
	world3d.sea_paused=world3d.nature_paused
	weather.set_process(not world3d.nature_paused)
	_view_refresh()

func bird_camera(kind:int=0):
	_edge_armed=false
	if not world3d.nature_mode: world3d.flip_nature()
	if not world3d.wildlife: world3d.switch_layer(KEY_J)
	_set_classic(false,true)
	world3d.follow_bird=true
	world3d.sky_focus=kind
	var o=world3d.orbit
	o.goal_dist=[4.7,4.7,14.6,6.6][kind]
	o.goal_tilt=deg_to_rad([30.,39.,55.,40.][kind])
	o.goal_yaw=deg_to_rad(-45.)
	o.goal_target=world3d.motion.path(world3d.motion.phase+.38,2,world3d._sea_level) if kind==0 else world3d.motion._route(kind,0,world3d.motion.time,world.month>=6)
	o.snap()
	_view_refresh()

func animal_camera():
	_edge_armed=false
	world3d.follow_bird=false
	if not world3d.nature_mode: world3d.flip_nature()
	if not world3d.wildlife: world3d.switch_layer(KEY_J)
	var target=Vector2(32,30)
	for a in world3d._herds.animals:
		if a.show>.4 and (a.kind==8 or world3d.ridges):
			target=a.pos
			if a.kind==8: break
	_set_classic(false,true)
	world3d.focus(Vector2i(target),true)
	world3d.orbit.goal_target.x=target.x
	world3d.orbit.goal_target.z=target.y
	world3d.orbit.goal_dist=5.6
	world3d.orbit.goal_tilt=deg_to_rad(23.)
	world3d.orbit.snap()
	_view_refresh()

var _orbit_moved := 0.0
## Клавиши поворота или наклона были нажаты в прошлом кадре (для остановок камеры).
var _key_turning := false
var _last_look := []

var _tool := ""
var _painting := false
var _panning := false
var _hover := Iso.NO_CELL
var _mouse := Vector2.ZERO
var mouse_mode_index:=1
var wind_mode_index:=0
var _saved_wind:=NAN
var _edge_armed:=false

func _notification(what:int):
	if what==NOTIFICATION_WM_MOUSE_EXIT or what==NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_edge_armed=false
		_panning=false
		_orbiting=false

func _mouse_camera()->bool:
	return _viewing and _mode3d and world3d.nature_available and mouse_mode_index<2 and not (_panning or _orbiting or _painting) and (engine_panel==null or not engine_panel.visible)

func _scroll_edge(delta:float):
	if atlas and atlas.handle_rect().grow(9).has_point(_mouse): return
	var edge:=_edge_motion(_mouse,get_viewport().get_visible_rect().size)
	if edge.is_zero_approx(): return
	world3d.follow_bird=false
	var step:float=world3d.orbit.goal_dist*.49*minf(delta,.05)
	world3d.orbit.pan(edge.x*step,-edge.y*step)

func _edge_motion(at:Vector2,view:Vector2)->Vector2:
	if not Rect2(Vector2.ZERO,view).has_point(at): return Vector2.ZERO
	var margin:=clampf(view.y*.036,16.,42.)
	var left:=1.-smoothstep(0.,margin,at.x)
	var right:=1.-smoothstep(0.,margin,view.x-at.x)
	var top:=1.-smoothstep(0.,margin,at.y)
	var bottom:=1.-smoothstep(0.,margin,view.y-at.y)
	return Vector2(right-left,bottom-top).limit_length(1.)

## Включён ли редактор карт и какой стороной кисть.
var _editor := false
var _brush := 1


var atlas
func _ready() -> void:
	TranslationServer.set_locale("ru")
	map_view = MapView.new()
	add_child(map_view)
	overlay = OverlayView.new()
	add_child(overlay)
	walkers = WalkersView.new()
	add_child(walkers)
	overlay.relief = map_view.relief
	walkers.relief = map_view.relief
	weather = WeatherView.new()
	add_child(weather)
	weather.relief = map_view.relief
	weather.map_view = map_view
	weather.air = wind
	cursor = CursorView.new()
	cursor.relief = map_view.relief
	add_child(cursor)
	camera = Camera2D.new()
	add_child(camera)
	world3d = Land3D.new()
	world3d.relief = map_view.relief
	world3d.map_view = map_view
	world3d.walkers = walkers
	world3d.wind = wind
	world3d.weather = weather
	world3d.visible = false
	add_child(world3d)
	hud = Hud.new()
	add_child(hud)
	hud.tool_selected.connect(_on_tool_selected)
	hud.action_requested.connect(_on_action)
	_mouse = get_viewport().get_mouse_position()
	var first := MapFile.load_map(MapFile.ROOT.path_join(FIRST_MAP))
	_use_world(first if first != null else _new_world(FIRST_SEED))
	hud.set_speed(clock.speed)
	hud.set_brush(_brush)
	_set_3d(true)
	_restore_view()
	_run_debug_args()
	atlas = preload("res://view/atlas129.gd").new()
	add_child(atlas)
	if "--show131" in OS.get_cmdline_user_args(): add_child(preload("res://view/show131.gd").new())



func _new_world(seed_value: int) -> RefCounted:
	var w := World.new()
	MapGen.generate(w, MAP_SIZE, MAP_SIZE, seed_value)
	return w


func _use_world(w: RefCounted) -> void:
	world = w
	world.changed.connect(_update_counts)
	map_view.set_world(world)
	walkers.set_world(world)
	weather.set_world(world)
	overlay.set_world(world)
	clock.progress = 0.0
	var mid := Vector2i(world.width / 2, world.height / 2)
	map_view.relief.update(world)
	camera.position = map_view.relief.center(mid)
	world3d.set_world(world)
	world3d.focus(mid, true)
	_hover = Iso.NO_CELL
	if _editor:
		hud.set_editor(true, world.map_name, world.climate)
	_update_counts()


var last_storm_phase:=""
func _process(delta: float) -> void:
	replay_commands()
	if _viewing and world3d.nature_available and _rt_status()!=last_rt_status:
		last_rt_status=_rt_status()
		_view_refresh()
	if _viewing and world3d.nature_available and weather.storm.phase!=last_storm_phase:
		last_storm_phase=weather.storm.phase
		_view_refresh()
	for i in clock.tick(delta):
		var month_rep := Month.advance(world)
		if month_rep["caravan"] != "":
			hud.show_message(_caravan_text(), 12.0)
	# Под дождём люди на улицах спешат.
	walkers.speed = clock.multiplier() * (1.0 + 0.5 * weather.rain())
	# На паузе рябь моря стоит; на любой скорости игры идёт как в жизни.
	world3d.sea_paused = world3d.nature_paused if _viewing and world3d.nature_available else clock.speed == 0

	var move := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		move.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		move.x += 1
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		move.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		move.y += 1
	if _mode3d and not hud.is_typing():
		var orbit: RefCounted = world3d.orbit
		if _edge_armed and _mouse_camera() and get_window().has_focus() and move==Vector2.ZERO:
			_scroll_edge(delta)
		if move != Vector2.ZERO:
			move = move.normalized() * orbit.goal_dist * 0.75 * delta
			world3d.follow_bird=false
			orbit.pan(move.x, -move.y)
		# В классическом виде Q и E поворачивают сразу на четверть оборота (по нажатию).
		if Input.is_key_pressed(KEY_Q) and not orbit.is_classic():
			orbit.turn(-TURN_SPEED * delta)
		if Input.is_key_pressed(KEY_E) and not orbit.is_classic():
			orbit.turn(TURN_SPEED * delta)
		if Input.is_key_pressed(KEY_R):
			orbit.tip(TIP_SPEED * delta)
		if Input.is_key_pressed(KEY_F):
			orbit.tip(-TIP_SPEED * delta)
		# Клавиши поворота отпущены — камера встаёт на классическую остановку.
		var turning := Input.is_key_pressed(KEY_Q) or Input.is_key_pressed(KEY_E) or Input.is_key_pressed(KEY_R) or Input.is_key_pressed(KEY_F)
		if _key_turning and not turning:
			orbit.settle()
		_key_turning = turning
	elif move != Vector2.ZERO and not hud.is_typing():
		_move_camera(move.normalized() * PAN_SPEED * delta / camera.zoom.x)

	var cell: Vector2i
	if _mode3d:
		map_view.relief.lens_view = get_viewport().get_visible_rect().size
		var o: RefCounted = world3d.orbit
		var look := [o.target, o.yaw, o.tilt, o.dist, o.iso, o.narrow]
		if look != _last_look:
			_last_look = look
			overlay.queue_redraw()
			weather._mark_dirty()
		cell = world3d.pick(_mouse)
	else:
		cell = map_view.relief.pick(world, get_canvas_transform().affine_inverse() * _mouse)
	if cell != _hover:
		_hover = cell
		if _painting:
			_apply_tool(cell, false)
	_update_cursor()


## Положение указателя запоминаем по событиям мыши, в том числе над панелью.
# Keep input in order while a simulation tick is only partly committed.
# Camera motion and zoom do not change the economy.
var pending_commands: Array[InputEvent] = []

func replay_commands() -> void:
	if pending_commands.is_empty() or (road_lab and road_lab.month_job): return
	var events := pending_commands
	pending_commands = []
	for event in events:
		get_viewport().push_input(event, true)

func _input(event: InputEvent) -> void:
	if road_lab and (road_lab.month_job or not pending_commands.is_empty()):
		var command := event is InputEventKey
		if event is InputEventMouseButton:
			command = event.button_index == MOUSE_BUTTON_LEFT or (event.button_index == MOUSE_BUTTON_RIGHT and road_lab.mode != 0)
		if command:
			pending_commands.append(event.duplicate())
			get_viewport().set_input_as_handled()
			return
	if event is InputEventMouse:
		_mouse = event.position
		_edge_armed=false
		if event is InputEventMouseButton and not event.pressed:
			if event.button_index==MOUSE_BUTTON_MIDDLE: _panning=false
			if event.button_index==MOUSE_BUTTON_RIGHT: _orbiting=false


var road_lab
func _unhandled_input(event: InputEvent) -> void:
	if road_lab and road_lab.handle(event): return
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				get_viewport().gui_release_focus()
				_painting = event.pressed and _tool != ""
				if _painting:
					_apply_tool(_hover, true)
			MOUSE_BUTTON_RIGHT:
				if not _mode3d:
					if event.pressed:
						hud.select_tool("")
				elif event.pressed:
					_orbiting = true
					_orbit_moved = 0.0
				else:
					_orbiting = false
					if _orbit_moved < CLICK_SLACK:
						hud.select_tool("")
					else:
						world3d.orbit.settle()
			MOUSE_BUTTON_MIDDLE:
				_panning = event.pressed
			MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN:
				if event.pressed and not (_viewing and engine_panel!=null and engine_panel.visible):
					var ticks:=clampf(absf(event.factor),.01,5.) if event.factor!=0 else 1.
					_zoom(pow(ZOOM_STEP,ticks if event.button_index==MOUSE_BUTTON_WHEEL_UP else -ticks))
	elif event is InputEventMouseMotion and _orbiting and _mode3d:
		_orbit_moved += event.relative.length()
		world3d.orbit.turn(event.relative.x * ORBIT_PER_PIXEL)
		world3d.orbit.tip(event.relative.y * ORBIT_PER_PIXEL)
	elif event is InputEventMouseMotion and _panning and _mode3d:
		world3d.follow_bird=false
		world3d.orbit.drag(event.relative, get_viewport().get_visible_rect().size.y)
	elif event is InputEventMouseMotion and _panning:
		_move_camera(-event.relative / camera.zoom.x)
	elif event is InputEventMouseMotion and _mouse_camera() and event.button_mask==0:
		var viewport_size:=get_viewport().get_visible_rect().size
		if event.relative.is_zero_approx() or not Rect2(Vector2.ZERO,viewport_size).has_point(event.position): return
		_edge_armed=true

	elif event is InputEventKey and event.pressed and not event.echo:
		if _viewing and world3d.nature_available:
			match event.keycode:
				KEY_P:
					if event.ctrl_pressed:
						weather.force="calm" if weather.force=="rain" else "rain"
						_view_refresh()
						return
					_view_weather()
					return
				KEY_G:
					if event.shift_pressed: world3d.preview_mist=not world3d.preview_mist
					else: weather.toggle_sandstorm()
					_view_refresh()
					return
				KEY_F6:
					if event.ctrl_pressed and event.shift_pressed:
						world3d.live.inspect_paths=not world3d.live.inspect_paths
						_view_refresh()
						return
					if event.ctrl_pressed:
						world3d.live.requested_mode=(world3d.live.requested_mode+1)%4
						world3d.trace_enabled=true
						world3d.rtx.enabled=true
						world3d.live.enabled=true
						_view_refresh()
						return
					if not event.echo:
						if event.alt_pressed:
							world3d.live.enabled=not world3d.live.enabled
						elif event.shift_pressed:
							world3d.rtx.enabled=not world3d.rtx.enabled
							world3d.trace_enabled=true
						else: world3d.trace_enabled=not world3d.trace_enabled
						_view_refresh()
					return
				KEY_F9:
					if event.shift_pressed:
						_nature_camera(22+reflection_view)
						reflection_view=(reflection_view+1)%3
					else:
						_nature_camera(14+river_view)
						river_view=(river_view+1)%8
					return
				KEY_X:
					world3d.relief.strata.set_preset("mixed")
					world3d.configure_engine(0,"refresh")
					_nature_camera(2)
					return
				KEY_O:
					world3d.toggle_red()
					_view_refresh()
					return
				KEY_Z:
					bird_camera(1+world3d.sky_focus%3 if world3d.follow_bird and world3d.sky_focus>0 else 1)
					return
				KEY_Y:
					if event.shift_pressed and is_instance_valid(world3d.riparian):
						if not event.echo:
							var index=(-world3d.sky_focus)%3 if world3d.follow_bird and world3d.sky_focus<0 else 0
							_nature_camera(22)
							if not world3d.wildlife: world3d.switch_layer(KEY_J)
							world3d.follow_bird=true
							world3d.sky_focus=-1-index
							var focus=world3d.riparian.life.birds[index][0]
							world3d.orbit.goal_target=focus.position+Vector3.UP*.24
							world3d.orbit.goal_dist=5.8
							world3d.orbit.goal_yaw=deg_to_rad(-34.)
							world3d.orbit.goal_tilt=deg_to_rad(43.)
							world3d.orbit.snap()
							_view_refresh()
					else: bird_camera()
					return
				KEY_T:
					if wind_mode_index==0: _saved_wind=wind.fixed_power
					wind_mode_index=(wind_mode_index+1)%4
					wind.fixed_power=[_saved_wind,0.,.36,.82][wind_mode_index]
					_view_refresh()
					return
				KEY_C:
					mouse_mode_index=3-mouse_mode_index
					_edge_armed=false
					_view_refresh()
					return
				KEY_I:
					_nature_camera(13)
					return
				KEY_U:
					if event.shift_pressed: _nature_closeup()
					else: _nature_camera(12)
					return
				KEY_N:
					_nature_camera(10)
					return
				KEY_K:
					_nature_camera(11)
					return
				KEY_B:
					_nature_camera(9)
					return
				KEY_L:
					if event.shift_pressed:
						world3d.solar.running=not world3d.solar.running
					else:
						world3d.solar.running=false
						world3d.daylight=(world3d.daylight+1)%3
					_view_refresh()
					return
				KEY_F1:
					engine_panel.visible=not engine_panel.visible
					engine_panel.refresh()
					return
				KEY_F2,KEY_F3,KEY_F4:
					engine_panel.change(event.keycode-KEY_F2,"debug" if event.ctrl_pressed else ("quality" if event.shift_pressed else ("off" if event.alt_pressed else "preset")))
					return
				KEY_0:
					animal_camera()
					return
				KEY_SPACE:
					pause_nature()
					return
				KEY_M,KEY_V,KEY_J:
					if event.keycode==KEY_J: world3d.follow_bird=false
					world3d.switch_layer(event.keycode)
					_view_refresh()
					return
				KEY_TAB:
					world3d.follow_bird=false
					world3d.flip_nature()
					_view_refresh()
					return
				KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9:
					_nature_camera(event.keycode-KEY_1)
					return
				KEY_ESCAPE:
					get_tree().quit()
					return
		if event.keycode == KEY_F10:
			world3d.follow_bird=false
			_set_classic(not world3d.orbit.is_classic())
			return
		if event.keycode == KEY_F12 and event.ctrl_pressed and event.shift_pressed:
			# Горы из фотографий или прежний рисованный камень (ERETZ Mountain Engine).
			_mountain_switch()
			return
		if event.keycode == KEY_F12:
			# Служебные переключатели моря: F12 — профиль, Shift+F12 — качество,
			# Ctrl+F12 — служебный вид, Alt+F12 — море нового вида или прежняя вода.
			_sea_switch("debug" if event.ctrl_pressed else ("quality" if event.shift_pressed else ("off" if event.alt_pressed else "preset")))
			return
		if _mode3d and world3d.orbit.is_classic() and (event.keycode == KEY_Q or event.keycode == KEY_E):
			world3d.orbit.notch(1 if event.keycode == KEY_E else -1)
			return
		if _viewing:
			# При осмотре карты работают только камера, пауза и подсказка.
			match event.keycode:
				KEY_H: _view_hint.visible = not _view_hint.visible
				KEY_SPACE: clock.set_speed(0 if clock.speed != 0 else 1)
				KEY_HOME: world3d.orbit.home()
				KEY_F7: _view_switch("iso")
				KEY_F8: _view_switch("stops")
				KEY_F11: _view_switch("sun")
				KEY_P: _view_weather()
			return
		var number: int = event.keycode - KEY_1
		if number >= 0 and number < Hud.TOOLS.size():
			hud.select_tool(Hud.TOOLS[number])
			return
		match event.keycode:
			KEY_ESCAPE: hud.select_tool("")
			KEY_SPACE: _on_action("speed0" if clock.speed != 0 else "speed1")
			KEY_F1: _on_action("layer_water")
			KEY_F2: _on_action("layer_bread")
			KEY_F3: _on_action("layer_services")
			KEY_F4: _on_action("layer_troubles")
			KEY_F5: _on_action("save")
			KEY_F9: _on_action("load")
			KEY_G: _on_action("grid")
			KEY_Q:
				if not _mode3d:
					_turn_map(-1)
			KEY_E:
				if not _mode3d:
					_turn_map(1)
			KEY_F6: _on_action("view3d")
			KEY_F7: _view_switch("iso")
			KEY_F8: _view_switch("stops")
			KEY_F11: _view_switch("sun")
			KEY_HOME:
				if _mode3d:
					world3d.orbit.home()


## Служебные переключатели моря (view/sea.gd). Время моря при этом не сбрасывается.
func _sea_switch(what: String) -> void:
	var sea: RefCounted = world3d.sea
	match what:
		"preset":
			sea.preset = Sea.PRESET_ORDER[(Sea.PRESET_ORDER.find(sea.preset) + 1) % Sea.PRESET_ORDER.size()]
		"quality":
			sea.quality = (sea.quality + 1) % Sea.QUALITIES.size()
		"debug":
			sea.debug = (sea.debug + 1) % Sea.DEBUGS.size()
		"off":
			sea.enabled = not sea.enabled
			world.changed.emit()
	var text := tr("MSG_SEA") % [tr("SEA_ON") if sea.enabled else tr("SEA_OFF"), tr("SEA_PRESET_" + sea.preset.to_upper()),
		tr("SEA_QUALITY_" + Sea.QUALITIES[sea.quality].to_upper()), Sea.DEBUGS[sea.debug] if sea.debug > 0 else "—"]
	if not world3d.sea_problems.is_empty():
		text += "\n" + tr("MSG_SEA_PROBLEMS") % ", ".join(world3d.sea_problems)
	print("SEA: %s" % sea.snapshot())
	if _viewing:
		_view_label.text = text
	else:
		hud.show_message(text, 8.0)


## Погода при осмотре карты (клавиша P): по кругу — как идёт, ясно, дождь, гроза, пыльная
## буря. Так видно, как камень темнеет под дождём и как ветер поднимает пыль.
const VIEW_WEATHERS := ["", "calm", "rain", "storm", "dust"]

func _view_weather() -> void:
	weather.end_demo()
	var modes=VIEW_WEATHERS+["heat"] if world3d.nature_available else VIEW_WEATHERS
	weather.force=modes[(modes.find(weather.force)+1)%modes.size()]
	if weather.force=="heat":
		_view_label.text="Жара\n"+_nature_hint()
		return
	_view_label.text = tr("VIEW_WEATHER") % tr("VIEW_WEATHER_" + ("AUTO" if weather.force == "" else weather.force.to_upper()))
	if world3d.nature_available: _view_label.text += "\n" + _nature_hint()


## Выключатель гор из фотографий (Ctrl+Shift+F12): для сравнения с прежним камнем.
func _mountain_switch() -> void:
	world3d.mountains.enabled = not world3d.mountains.enabled
	map_view.photo_rock = world3d.mountains.enabled
	var text := tr("MSG_MOUNTAINS") % tr("MOUNTAINS_ON" if world3d.mountains.enabled else "MOUNTAINS_OFF")
	if not world3d.mountains_ready:
		text += "\n" + tr("MSG_MOUNTAINS_NO_ART")
	elif not world3d.mountains_shown() and world3d.mountains.enabled:
		text += "\n" + tr("MSG_MOUNTAINS_NO_CLIMATE")
	print("MOUNTAINS: %s, показаны: %s" % [world3d.mountains.snapshot(), world3d.mountains_shown()])
	if _viewing:
		_view_label.text = text
	else:
		hud.show_message(text, 8.0)


## Переключатели вида ERETZ Hybrid Engine (design/HYBRID.md, шаг 1) — пробные, чтобы
## руководитель сравнил на экране: iso — изометрия без перспективы, stops —
## классические остановки камеры, sun — свет привязан к экрану или к карте.
func _view_switch(what: String) -> void:
	if not _mode3d:
		return
	var orbit: RefCounted = world3d.orbit
	match what:
		"iso":
			orbit.flatten(not orbit.flat_goal())
		"stops":
			orbit.stops = not orbit.stops
			orbit.settle()
		"sun":
			world3d.sun_on_screen = not world3d.sun_on_screen
	if _viewing:
		_view_refresh()
	else:
		hud.show_message(_view_now())


## Одна клавиша (F10) — два вида одной и той же объёмной карты, как переключение
## графики в Diablo II: Resurrected: мир и правила одни, меняется только картинка.
## Классический вид — 2D-изометрия старых игр: без перспективы, наклон 30°, поворот
## четвертями, свет всегда слева сверху. Объёмный — перспектива и свободная камера.
## Переход плавный (Orbit.flatten); взгляд остаётся на том же месте карты.
## quiet — без сообщения и без записи выбора (для запуска и снимков).
func _set_classic(on: bool, quiet: bool = false) -> void:
	if not _mode3d:
		_set_3d(true)
	world3d.orbit.classic(on)
	world3d.sun_on_screen = on
	if quiet:
		world3d.orbit.snap()
		_view_refresh()
		return
	var settings := ConfigFile.new()
	settings.load(SETTINGS_PATH)
	settings.set_value("view", "classic", on)
	settings.save(SETTINGS_PATH)
	if _viewing:
		_view_refresh()
	else:
		hud.show_message(tr("MSG_CLASSIC_ON") if on else tr("MSG_CLASSIC_OFF"), 10.0)


## Вид, выбранный игроком в прошлый раз. Для снимков и выгрузки модели не читается:
## там вид задают ключи запуска.
func _lab_args()->PackedStringArray:
	var args=OS.get_cmdline_user_args()
	if args.is_empty():
		return PackedStringArray(["--sea-stand","--nature","--view","--cam=12,10","--dist=19","--yaw=-33","--tilt=31"])
	return args

func _restore_view() -> void:
	for arg in _lab_args():
		if arg.begins_with("--shot=") or arg.begins_with("--model=") or arg == "--classic" or arg == "--nature":
			return
	var settings := ConfigFile.new()
	if settings.load(SETTINGS_PATH) == OK and settings.get_value("view", "classic", false):
		_set_classic(true, true)


## Подсказка осмотра карты: вторая строка говорит, что сейчас включено.
var closeup_view:=0
func _nature_closeup():
	# Fixed viewpoints on the nature test map. Keep normal simulation and zoom controls.
	var stops=[Vector2(18.69231,10.73077),Vector2(65.73077,4.615385),20,23,12]
	var spot=stops[closeup_view]
	closeup_view=(closeup_view+1)%stops.size()
	if spot is int:
		_nature_camera(spot)
		return
	_nature_camera(12)
	var o=world3d.orbit
	o.goal_target=Vector3(spot.x,0.,spot.y)
	o.goal_dist=2.2
	o.goal_yaw=-.31
	o.goal_tilt=.67
	o.snap()
	_view_refresh()

var river_view:=0
var reflection_view:=0
func _nature_camera(i:int):
	world3d.follow_bird=false
	_edge_armed=false
	var views=[[33,20,26,-45,26],[12,10,19,-33,31],[41,9,36,-45,30],[44,44,25,-14,34],[22,28,24,16,32],[32,32,54,15,28],[28,19,10,12,33],[36,18,9,-58,25],[30,22,10,-50,42],[42,8,15,-18,29],[10,10,13,-29,25],[33,15,13,-39,26],[14,13,7,18,33],[16,11,6,35,29],[67,16,24,-21,43],[68,25,17,-62,36],[69,6,15,-18,37],[66,15,10,-51,31],[68,19,7,26,29],[65,12,8,-32,32],[65,12,5,-32,29],[12,9,9,153,43],[65,12,8,-18,24],[12,9,10,118,21],[69,6,12,67,19]]
	var p=views[i]
	_set_classic(false,true)
	world3d.focus(Vector2i(p[0],p[1]),true)
	world3d.orbit.goal_dist=p[2]
	world3d.orbit.goal_yaw=deg_to_rad(p[3])
	world3d.orbit.goal_tilt=deg_to_rad(p[4])
	world3d.orbit.snap()
	_view_refresh()

func _nature_hint()->String:
	if not world3d.nature_available:
		return tr("VIEW_HINT") + "\n" + tr("VIEW_HINT_MORE") + "\n" + _view_now()
	var title="ЗНАКОМСТВО    /    ПРИРОДА" if world3d.nature_mode else "ЗНАКОМСТВО    /    ИСХОДНЫЙ ВИД"
	if world3d.nature_mode:
		title+="    M Карта    Shift+M Горы %s    V Зелень %s    J Жизнь %s" % ["+" if world3d.ridges else "−","+" if world3d.gardens else "−","+" if world3d.wildlife else "−"]
	if weather.storm.phase!="Ясно": title="ПЕСОК   "+weather.storm.phase
	title+="    X Хребты    O  "+preload("res://view/engine_panel.gd").NAMES[world3d.relief.strata.preset]
	title+="    T  "+["Ветер по погоде","Штиль","Бриз","Порывы"][wind_mode_index]
	if world3d.preview_mist: title+="    Дымка"
	title+="    Shift+L "+("Цикл" if world3d.solar.running else "Ручной свет")
	title+="     Колесо  Масштаб    C  "+["У краёв","Вручную"][mouse_mode_index-1]
	title+="   Ctrl+F6 PT   F6 "+((_rt_status() if world3d.rtx.enabled else "Рельеф") if world3d.trace_enabled else "ВЫКЛ")
	return title+"\nF9 Река  Shift+F9 Отражения  G Буря    1 Берег    2 Оазис    3 Горы    4 Остров    5 Мыс    6 Панорама    7 Русло    8 Песок    9 Прибой\nI Листья  N Пальмы  K Роща  U Трава  Shift+U Макро  B Скалы  F1 Движки    0 Звери   Y Чайки  Shift+Y Цапли  Z Стаи    Пробел  Пауза    Tab  Сравнить       L  Свет     P  Погода       F10  Проекция       H  Подсказка       Esc  Выход"

func _rt_status():
	if world3d.live.enabled and world3d.rtx.ready: return world3d.live.label()
	return world3d.rtx.status
var last_rt_status=""
func _view_refresh() -> void:
	if engine_panel!=null: engine_panel.refresh()
	if _view_label != null:
		_view_label.text = _nature_hint()


## Строка «что сейчас включено» для переключателей вида.
func _view_now() -> String:
	var orbit: RefCounted = world3d.orbit
	return tr("VIEW_NOW") % [
		tr("VIEW_ISO_ON") if orbit.flat_goal() else tr("VIEW_ISO_OFF"),
		tr("VIEW_STOPS_ON") if orbit.stops else tr("VIEW_STOPS_OFF"),
		tr("VIEW_SUN_SCREEN") if world3d.sun_on_screen else tr("VIEW_SUN_MAP")]


## Осмотр карты (ключ --view, двойным щелчком — karta.bat): только карта и камера.
## Панелей и инструментов нет, ничего не строится и не сохраняется; внизу подсказка,
## как крутить, приближать и двигать (H — убрать её).
func _view_only() -> void:
	_viewing = true
	hud.visible = false
	hud.select_tool("")
	_view_hint = CanvasLayer.new()
	add_child(_view_hint)
	var panel := PanelContainer.new()
	panel.theme = Style.theme()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_bottom = -14.0
	_view_label = Label.new()
	_view_label.text = _nature_hint()
	_view_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_view_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(_view_label)
	_view_hint.add_child(panel)
	if world3d.nature_available:
		clock.set_speed(0)
		engine_panel=preload("res://view/engine_panel.gd").new()
		var layer=CanvasLayer.new()
		layer.layer=12
		add_child(layer)
		layer.add_child(engine_panel)
		engine_panel.setup(self)
		road_lab=preload("res://view/road_lab.gd").new()
		add_child(road_lab)
		road_lab.setup(self)
		engine_panel.hide()


## Поворачивает карту на четверть оборота (step: 1 — по часовой, -1 — против).
## Место, на которое смотрит камера, остаётся в середине экрана.
func _turn_map(step: int) -> void:
	var relief: RefCounted = map_view.relief
	relief.update(world)
	var seen: Vector2i = relief.pick(world, camera.position)
	relief.turn = posmod(relief.turn + step, 4)
	if seen != Iso.NO_CELL:
		camera.position = relief.center(seen)
	world.changed.emit()
	cursor.queue_redraw()


## Включает объёмную карту (плавный поворот, наклон, приближение) или возвращает
## плоскую. Взгляд остаётся на том же месте карты.
func _set_3d(on: bool) -> void:
	if on == _mode3d:
		return
	var relief: RefCounted = map_view.relief
	relief.update(world)
	if on:
		var seen: Vector2i = relief.pick(world, camera.position)
		if seen != Iso.NO_CELL:
			world3d.focus(seen, true)
	elif world.in_bounds(world3d.seen_cell()):
		relief.lens = null
		camera.position = relief.center(world3d.seen_cell())
	_mode3d = on
	_orbiting = false
	world3d.visible = on
	for node: Node2D in [map_view, walkers, cursor]:
		node.visible = not on
	# Overlays and weather stay 2D pictures, but in the 3D view they are placed
	# on the screen through the 3D camera.
	relief.lens = world3d.orbit if on else null
	camera.enabled = not on
	overlay.queue_redraw()
	weather._mark_dirty()
	weather.solid_water = on


func _move_camera(offset: Vector2) -> void:
	var reach := Vector2(world.width + world.height, world.width + world.height) * Vector2(Iso.HALF_W, Iso.HALF_H)
	var p := camera.position + offset
	camera.position = Vector2(clampf(p.x, -reach.x * 0.5, reach.x * 0.5), clampf(p.y, 0.0, reach.y))


func _zoom(factor: float) -> void:
	if _mode3d:
		if _viewing and world3d.nature_available:
			var pivot: Vector3 = world3d.ground_under(_mouse) if factor > 1.0 else Orbit.NO_HIT
			world3d.orbit.zoom(factor,pivot,2.9 if road_lab else 4.5,Orbit.CITY_MAX)
		else:
			world3d.orbit.zoom(factor, world3d.ground_under(_mouse) if factor > 1.0 else Orbit.NO_HIT)
		return
	var z := clampf(camera.zoom.x * factor, ZOOM_MIN, ZOOM_MAX)
	camera.zoom = Vector2(z, z)


func _apply_tool(cell: Vector2i, report: bool) -> void:
	var refusal: String
	if _tool.begins_with(EDIT):
		if cell == Iso.NO_CELL:
			return
		refusal = MapEdit.apply(world, _tool.trim_prefix(EDIT), _place_cell(cell), _brush)
	else:
		refusal = world.buy(_tool, _place_cell(cell))
	if refusal != "" and report:
		hud.show_message(tr(refusal))


func _check_tool(cell: Vector2i) -> String:
	if _tool == "":
		return ""
	cell = _place_cell(cell)
	if not _tool.begins_with(EDIT):
		return world.check_buy(_tool, cell)
	var tool := _tool.trim_prefix(EDIT)
	if tool == "entry" or tool == "exit":
		return world.check_gate(cell)
	if tool == "road":
		return world.check_road(cell)
	if tool.begins_with("old_"):
		return world.check_building(tool.trim_prefix("old_"), cell)
	return ""


## Клетка, от которой ставится постройка под указателем. При любом повороте карты
## участок растёт от указателя к зрителю, как в обычном виде.
func _place_cell(cell: Vector2i) -> Vector2i:
	var size := _tool_size()
	var building: bool = Balance.BUILDINGS.has(_tool) or _tool.begins_with(EDIT + "old_")
	if cell == Iso.NO_CELL or size <= 1 or not building:
		return cell
	return cell - map_view.relief.far_cell(Vector2i.ZERO, size)


## Сторона квадрата под указателем: постройка, кисть редактора или одна клетка.
func _tool_size() -> int:
	if Balance.BUILDINGS.has(_tool):
		return Balance.BUILDINGS[_tool]["size"]
	var tool := _tool.trim_prefix(EDIT)
	if not _tool.begins_with(EDIT):
		return 1
	if tool.begins_with("old_"):
		return Balance.BUILDINGS[tool.trim_prefix("old_")]["size"]
	if tool.begins_with("h_") or tool == "erase" or (tool.begins_with("t_") and tool != "t_%d" % Terrain.SPRING):
		return _brush
	return 1


func _update_cursor() -> void:
	overlay.set_preview(_tool, _place_cell(_hover))
	if _hover == Iso.NO_CELL:
		cursor.show_cell(Iso.NO_CELL, 0, CursorView.NEUTRAL)
		world3d.show_mark(Land3D.NO_CELL, 0, CursorView.NEUTRAL)
		hud.set_info("")
		return
	var color: Color = CursorView.NEUTRAL
	if _tool != "":
		color = CursorView.ALLOWED if _check_tool(_hover) == "" else CursorView.REFUSED
	var size := _tool_size()
	# Кисть редактора — квадрат вокруг клетки под указателем.
	var brush_shift := Vector2i(size / 2, size / 2) if _tool.begins_with(EDIT) and not _tool.begins_with(EDIT + "old_") else Vector2i.ZERO
	var corner := _place_cell(_hover) - brush_shift
	map_view.relief.update(world)
	cursor.show_cell(corner, map_view.relief.height_at(Vector2(corner) + Vector2(size, size) * 0.5), color, size)
	if _mode3d:
		world3d.show_mark(corner if hud.visible else Land3D.NO_CELL, size, color)
	var info := " · ".join(_cell_info(_hover))
	if World.cost_of(_tool) > 0:
		info = tr("INFO_COST") % [tr("TOOL_" + _tool.to_upper()), world.cost_at(_tool, _place_cell(_hover))] + " · " + info
		if _tool == "well" and Water.is_on(world):
			info += " · " + (tr("INFO_WELL_DEPTH") % [Water.well_depth(world, _hover), world.cost_at(_tool, _hover)] if Water.can_dig_well(world, _hover) else tr("INFO_WELL_NO"))
	hud.set_info(info)


## Что известно о клетке под указателем.
func _cell_info(c: Vector2i) -> PackedStringArray:
	var parts := PackedStringArray([
		tr(Terrain.name_key(world.terrain_at(c))),
		"%s %d" % [tr("INFO_LEVEL"), world.level_at(c)],
	])
	var id: int = world.building_at(c)
	if c == world.entry:
		parts.append(tr("INFO_ENTRY"))
	if c == world.exit_point:
		parts.append(tr("INFO_EXIT"))
	if world.terrain_at(c) == Terrain.SPRING:
		parts.append(tr("INFO_SERVES") % Water.spring_jugs(world, world.month))
	elif world.has_road(c):
		parts.append(tr("INFO_ROADBLOCK") if world.has_roadblock(c) else tr("INFO_ROAD"))
	elif world.has_house(c):
		var hs: Dictionary = world.houses[world.index_of(c)]
		if not world.house_has_road(c):
			parts.append(tr("INFO_PLOT"))
		elif hs["people"] == 0:
			var dry: bool = world.report.has("arrived") and not hs["water_ok"]
			parts.append(tr("INFO_PLOT_NO_WATER") if dry else tr("INFO_PLOT_EMPTY"))
		else:
			parts.append(tr("HOUSE_%d" % hs["level"]))
			parts.append(tr("INFO_PEOPLE") % [hs["people"], world.house_capacity(hs["level"])])
			# Причины: что пропало и чего не хватает для роста.
			var fading := PackedStringArray()
			for pair in Month.fading(hs):
				fading.append(_need_text(hs, pair[0]))
			if not fading.is_empty():
				parts.append(tr("INFO_FADING") % ", ".join(fading))
			elif hs["level"] >= Balance.MAX_HOUSE_LEVEL:
				parts.append(tr("INFO_MAX_LEVEL"))
			elif not hs["status"].is_empty():
				var missing := PackedStringArray()
				for need in Month.next_level_missing(hs):
					missing.append(_need_text(hs, need))
				parts.append(tr("INFO_NEXT") % ", ".join(missing))
			if hs["people"] < world.house_capacity(hs["level"]) and hs["water_room"] == 0 and world.report.has("arrived"):
				parts.append(tr("INFO_NO_WATER_ROOM"))
			parts.append(tr(["INFO_WATER_NONE", "INFO_WATER_LOW", "INFO_WATER_FULL"][hs["water"]]))
			parts.append(tr("INFO_BREAD") % hs["bread"])
			if hs["tax"] > 0:
				parts.append(tr("INFO_TAX_PAID") % maxi(1, roundi(hs["tax"] * Balance.TAX_RATE * Calendar.MONTHS / 200.0)))
			elif hs["tax"] < 0:
				parts.append(tr("INFO_TAX_NONE"))
			if world.cistern_capacity(hs["level"]) > 0:
				parts.append(tr("INFO_CISTERN") % hs["cistern"])
			if hs["level"] >= Balance.MAX_HOUSE_LEVEL - 1:
				parts.append(tr("INFO_APPEAL") % [world.appeal_at(c), Balance.APPEAL_FOR_NOBLE])
			var in_house := PackedStringArray()
			for good in World.wanted_goods(hs["level"]):
				in_house.append("%s %d" % [tr("GOOD_" + good.to_upper()), hs["goods"].get(good, 0)])
			if not in_house.is_empty():
				parts.append(tr("INFO_HOUSE_GOODS") % ", ".join(in_house))
	elif id != 0:
		var b: Dictionary = world.buildings[id]
		var type: String = b["type"]
		parts.append(tr("BUILD_" + type.to_upper()))
		var need: int = Balance.BUILDINGS[type]["workers"]
		if need > 0:
			parts.append(tr("INFO_WORKERS") % [b["workers"], need])
			if b["workers"] > 0:
				parts.append(tr("INFO_WAGES") % roundi(b["workers"] * Balance.WAGES_PER_10_YEAR / 10.0))
		if Balance.BUILDINGS[type].has("service"):
			parts.append(tr("NEED_" + Balance.BUILDINGS[type]["service"].to_upper()))
			parts.append(tr("INFO_WALKER") % Balance.SERVICE_REACH)
		match type:
			"garden": parts.append(tr("INFO_GARDEN"))
			"zion_fort", "spring_tower", "city_wall": parts.append(tr("INFO_" + type.to_upper()))
			"well":
				if Water.is_on(world):
					parts.append(tr("INFO_WELL_FLOW") % Water.well_jugs(world))
					parts.append(tr("INFO_LINKED") if Water.linked(world, id) else tr("INFO_NOT_LINKED"))
				else:
					parts.append(tr("INFO_SERVES") % Water.well_jugs(world))
			"source":
				var feeds: int = Water.feeders(world, id).size()
				if feeds == 0:
					parts.append(tr("INFO_SOURCE_NONE"))
				else:
					parts.append(tr("INFO_SOURCE") % [feeds, b["stock"], Balance.CARRIER_JUGS * b["workers"]])
				if b["workers"] == 1:
					parts.append(tr("INFO_SOURCE_ONE") % ceili(Balance.CARRIER_JUGS * Balance.CARRIER_BUSY_SHARE))
				parts.append(tr("INFO_WALKER") % Balance.CARRIER_REACH)
			"lime_kiln": parts.append(tr("INFO_KILN"))
			"pool", "cistern", "flood_store":
				parts.append(tr("INFO_POOL") % [b["stock"], Water.capacity(world, id)])
				if Water.is_on(world):
					parts.append(tr("INFO_LINKED") if Water.linked(world, id) else tr("INFO_NOT_LINKED"))
					if type == "flood_store":
						parts.append(tr("INFO_FLOOD"))
					else:
						parts.append(tr("INFO_CATCH") % Water.catchments(world)[id])
					if type in Balance.PLASTER_TYPES:
						if b["plaster"]:
							parts.append(tr("INFO_PLASTERED"))
						elif Water.in_rock(world, id):
							parts.append(tr("INFO_HOLDS_ROCK"))
						else:
							parts.append(tr("INFO_LEAKS") % Balance.LEAK_SHARE)
					if Water.canal_gain(world, id) > 0:
						parts.append(tr("INFO_CANAL") % Water.canal_gain(world, id))
					if b["silt"] > 0:
						parts.append(tr("INFO_SILT") % b["silt"])
			"field":
				parts.append(tr("INFO_FIELD") % [roundi(world.field_fertility(id) * 100), roundi(b["sown"] * 100), b["stock"]])
			"granary": parts.append(tr("INFO_GRANARY") % [b["stock"], Balance.GRANARY_CAPACITY])
			"quern": parts.append(tr("INFO_FLOUR") % b["stock"])
			"bakery": parts.append(tr("INFO_BREAD") % b["stock"])
			"lentil_field":
				parts.append(tr("INFO_SOWN") % [roundi(world.field_fertility(id) * 100), roundi(b["sown"] * 100)])
			"pasture":
				parts.append(tr("INFO_PASTURE_LAND") % roundi(world.land_share(id, Terrain.PASTURE) * 100))
			"caravan_yard":
				parts.append(tr("INFO_CARAVAN_YARD") % Balance.GOODS_REACH)
			"warehouse":
				var shelf := PackedStringArray()
				for good in Balance.STORED:
					if b["goods"].get(good, 0) > 0:
						shelf.append("%s %d" % [tr("GOOD_" + good.to_upper()), b["goods"][good]])
				if shelf.is_empty():
					parts.append(tr("INFO_WAREHOUSE_EMPTY") % Balance.GOODS_REACH)
				else:
					parts.append(tr("INFO_WAREHOUSE") % [", ".join(shelf), Balance.WAREHOUSE_PER_GOOD])
		if Balance.ORCHARDS.has(type):
			var wait: int = world.years_to_bear(id)
			if wait == 0 and int(b["planted"]) + Balance.ORCHARDS[type]["bears_year"] - 1 == world.year and b["stock"] == 0 and Balance.ORCHARDS[type]["bears_year"] > 1:
				parts.append(tr("INFO_YOUNG_SOON"))
			elif wait == 0:
				parts.append(tr("INFO_BEARS") % Balance.ORCHARDS[type]["harvest"])
			else:
				parts.append(tr("INFO_YOUNG") % wait)
		if Balance.FIELDS.has(type) or type in Balance.TOOLS_MONTHLY_USERS:
			parts.append(tr("INFO_TOOLED") if b["tooled"] else tr("INFO_NO_TOOLS"))
		if Water.is_on(world):
			if Balance.WATER_USERS.has(type):
				parts.append(tr("INFO_DRY_WORK") if b["dry"] else tr("INFO_NEEDS_WATER") % Balance.WATER_USERS[type])
			if Balance.FIELDS.has(type):
				parts.append(tr("INFO_CROP_RAIN") % roundi(Water.crop_factor(world) * 100))
			elif Balance.ORCHARDS.has(type) or type == "pasture":
				parts.append(tr("INFO_CROP_RAIN") % roundi(Water.tree_factor(world) * 100))
		if Balance.WORKSHOPS.has(type):
			parts.append(tr("INFO_TAKES_FROM") % tr("BUILD_" + Balance.WORKSHOPS[type]["from"].to_upper()))
		var product := World.product_of(type)
		if product != "" and type != "field":
			if Balance.FIELDS.has(type) or Balance.ORCHARDS.has(type):
				parts.append("%s: %d" % [tr("GOOD_" + product.to_upper()), b["stock"]])
			else:
				parts.append(tr("INFO_PRODUCT") % [tr("GOOD_" + product.to_upper()), b["stock"], World.stock_cap(type)])
	return parts


## Название потребности, а для товара — ещё и причина, почему его нет.
func _need_text(hs: Dictionary, need: String) -> String:
	var text := tr("NEED_" + need.to_upper())
	var why := Month.need_reason(hs, need)
	return text if why == "" else "%s — %s" % [text, tr(why)]


## Обновляет панель: календарь, население, запасы, беды.
func _update_counts() -> void:
	var m: int = world.month
	var month_name := tr("MONTH_NUMBER") % m
	if Calendar.name_key(m) != "":
		month_name = "%s (%s)" % [tr(Calendar.name_key(m)), month_name]
	hud.set_calendar("%s, %s · %s · %s · %s" % [
		month_name, tr("INFO_YEAR") % world.year,
		tr("SEASON_RAINY") if Calendar.is_rainy(m) else tr("SEASON_DRY"),
		tr(Calendar.farm_key(m)),
		tr("INFO_MAP_TEST") if world.map_name == "" else tr("INFO_MAP") % world.map_name,
	])
	if Water.is_on(world):
		# Движок воды: какой год по дождю и на сколько месяцев хватит запаса.
		var rain: int = Water.rain_now(world)
		var store: int = Water.months_of_store(world)
		hud.set_calendar("%s, %s · %s · %s · %s\n%s" % [
			month_name, tr("INFO_YEAR") % world.year,
			tr("SEASON_RAINY") if Calendar.is_rainy(m) else tr("SEASON_DRY"),
			tr(Calendar.farm_key(m)),
			tr("INFO_MAP") % world.map_name if world.map_name != "" else tr("INFO_MAP_TEST"),
			tr("INFO_RAIN") % [tr(Water.YEAR_KEYS[Water.year_kind(rain, world.climate)]), rain]
				+ ("" if store < 0 else " · " + tr("INFO_WATER_STORE") % [store, Water.months_to_rain(m)]),
		])
	var people: int = world.population()
	hud.set_population(tr("INFO_POPULATION") % [
		people, world.free_housing(), world.fields_feed(), world.report.get("employed", 0), world.report.get("jobs", 0),
	])
	var rep: Dictionary = world.report
	var now: Dictionary = world.books
	var last: Dictionary = world.books_last
	hud.set_treasury(tr("INFO_TREASURY") % [world.treasury, rep.get("tax", 0), rep.get("sold", 0), rep.get("wages", 0), rep.get("interest", 0), rep.get("bought", 0), rep.get("built", 0), world.spent]
		+ "\n" + tr("INFO_TREASURY_YEAR") % [now["tax"], now["sold"], now["wages"], now["interest"], now["bought"], now["build"], last["tax"], last["sold"], last["wages"], last["interest"], last["bought"], last["build"]], world.treasury < 0)
	var goods := []
	for good in Balance.GOODS:
		goods.append(world.goods_total(good))
	var materials := []
	var stored := {}
	for good in Balance.MATERIALS:
		materials.append(world.goods_total(good))
	for good in Balance.STORED:
		stored[good] = world.goods_total(good)
	hud.set_stocks(tr("INFO_STOCKS") % [world.wheat_total(), world.flour_total(), world.bread_total(), world.water_stored()] + "\n" + tr("INFO_GOODS") % goods + "\n" + tr("INFO_MATERIALS") % materials)
	hud.update_trade(stored, world.trade, _caravan_text())
	var lines := PackedStringArray()
	for trouble in Month.troubles(world):
		var text := tr(trouble[0])
		lines.append(text % trouble[1] if text.contains("%d") else text)
	hud.set_troubles("\n".join(lines))


## Что принёс последний караван: одна строка для сообщения и окна «Торговля».
func _caravan_text() -> String:
	var deal: Dictionary = world.caravan_log
	if deal.is_empty():
		return tr("TRADE_NO_CARAVAN_YET")
	var parts := PackedStringArray()
	for pair in [["sold", "TRADE_SOLD"], ["bought", "TRADE_BOUGHT"]]:
		var items := PackedStringArray()
		for good in deal[pair[0]]:
			items.append("%s %d" % [tr("GOOD_" + good.to_upper()), deal[pair[0]][good]])
		if not items.is_empty():
			parts.append(tr(pair[1]) % ", ".join(items))
	return tr("MSG_CARAVAN") % [tr("CARAVAN_" + deal["name"].to_upper()), deal["income"], deal["spend"], deal["duty"]] + ("" if parts.is_empty() else " · " + " · ".join(parts))


func _on_tool_selected(tool: String) -> void:
	_tool = tool
	_painting = false


func _on_action(action: String) -> void:
	match action:
		"save":
			hud.show_message(tr("MSG_SAVED") if SaveGame.save(world, SAVE_PATH, {"sea": world3d.sea.to_dict(), "mountains": world3d.mountains.to_dict(), "env": world3d.env.to_dict()}) else tr("MSG_SAVE_FAILED"))
		"load":
			var loaded := SaveGame.load_world(SAVE_PATH,Input.is_key_pressed(KEY_SHIFT))
			if loaded == null:
				hud.show_message(SaveGame.notice)
				return
			_use_world(loaded)
			# Море продолжает с того же места; в старых сохранениях его времени нет.
			world3d.sea.from_dict(SaveGame.load_extra(SAVE_PATH, "sea"))
			# Горы и влага камня — тоже; в старых сохранениях их нет, остаётся как есть.
			world3d.mountains.from_dict(SaveGame.load_extra(SAVE_PATH, "mountains"))
			map_view.photo_rock = world3d.mountains.enabled
			world3d.env.from_dict(SaveGame.load_extra(SAVE_PATH, "env"))
			hud.show_message(SaveGame.notice)
		"new":
			_use_world(_new_world(randi() % 100000))
			hud.show_message(tr("MSG_NEW_MAP"))
		"grid":
			map_view.show_grid = not map_view.show_grid
			world3d.show_grid = map_view.show_grid
		"turn":
			if _mode3d:
				world3d.orbit.turn(PI * 0.5)
			else:
				_turn_map(1)
		"classic":
			_set_classic(not world3d.orbit.is_classic())
		"view3d":
			_set_3d(not _mode3d)
			hud.show_message(tr("MSG_VIEW3D_ON") if _mode3d else tr("MSG_VIEW3D_OFF"), 12.0)
		"trade":
			hud.toggle_trade()
		"maps":
			var names := MapFile.list_maps()
			if names.is_empty():
				hud.show_message(tr("MSG_NO_MAPS"))
				return
			var next: String = names[(names.find(world.map_name) + 1) % names.size()]
			_open_map(next)
		"editor":
			_editor = not _editor
			hud.set_editor(_editor, world.map_name, world.climate)
			if _editor:
				_on_action("speed0")
				hud.show_message(tr("MSG_EDITOR_ON"), 12.0)
			else:
				if _tool.begins_with(EDIT):
					hud.select_tool("")
				hud.show_message(tr("MSG_EDITOR_OFF"))
		"map_save":
			var map_name: String = hud.editor_name()
			if not MapFile.is_valid_name(map_name):
				hud.set_editor_report(tr("MSG_MAP_NAME_BAD"))
				return
			world.map_name = map_name
			var saved := MapFile.save(world, MapFile.ROOT.path_join(map_name))
			hud.set_editor_report(tr("MSG_MAP_SAVED") % map_name if saved else tr("MSG_MAP_SAVE_FAILED"))
			_update_counts()
		"map_climate":
			var kinds: Array = [""] + Balance.WATER_CLIMATES.keys()
			world.climate = kinds[(kinds.find(world.climate) + 1) % kinds.size()]
			hud.set_editor_climate(world.climate)
			_update_counts()
		"map_check":
			hud.set_editor_report(_map_check_text())
		"map_blank":
			var blank_name: String = hud.editor_name()
			_use_world(MapEdit.blank(Balance.MAP_MAX_SIZE, blank_name if MapFile.is_valid_name(blank_name) else "new_map"))
			hud.set_editor_report(tr("MSG_MAP_BLANK") % [world.width, world.height])
		"layer_water", "layer_bread", "layer_services", "layer_troubles":
			var layer := action.trim_prefix("layer_")
			overlay.set_layer("" if overlay.layer == layer else layer)
			hud.show_layer(overlay.layer)
			if overlay.layer == "":
				hud.show_message(tr("LAYER_OFF"))
			else:
				hud.show_message(tr("LAYER_%s_HINT" % layer.to_upper()), 12.0)
		"speed0", "speed1", "speed2", "speed3":
			clock.set_speed(int(action.trim_prefix("speed")))
			hud.set_speed(clock.speed)
		_:
			if action.begins_with("trade_"):
				world.cycle_trade(action.trim_prefix("trade_"))
			elif action.begins_with("brush_"):
				_brush = int(action.trim_prefix("brush_"))
				hud.set_brush(_brush)


## Открывает карту из папки missions/<имя>.
func _open_map(map_name: String) -> void:
	var loaded := MapFile.load_map(MapFile.ROOT.path_join(map_name))
	if loaded == null:
		hud.show_message(tr("MSG_MAP_BAD") % map_name)
		return
	_use_world(loaded)
	hud.show_message(tr("MSG_MAP_OPENED") % [map_name, world.width, world.height])


## Итог проверки карты: замечания по одному в строке и что доступно от входа.
func _map_check_text() -> String:
	var lines := PackedStringArray()
	var problems := MapCheck.check(world)
	for p in problems:
		var text := tr(p[0])
		lines.append("• " + (text % p.slice(1) if p.size() > 1 else text))
	if problems.is_empty():
		lines.append(tr("MAPCHECK_OK"))
	if world.entry != World.NO_CELL:
		var s := MapCheck.stats(world)
		lines.append(tr("MAPCHECK_STATS") % [s["buildable"], s["fertile"], s["springs"], s["wells"]])
	return "\n".join(lines)


# --- Отладка: запуск с параметрами после "--" ---
# --demo         построить пробную улицу с участками
# --town         ровная карта с продуманным городом: богатая улица, службы, рабочая улица
# --settle       пробное поселение на открытой карте (ставить после --map)
# --save, --load  сохранить или загрузить игру тем же путём, что и кнопки
# --paint-test   провести мышью с зажатой кнопкой и напечатать, что построилось
# --months=<N>   сразу прожить N месяцев
# --trade        открыть окно «Торговля»
# --info=<x,y>   напечатать строку сведений о клетке (то, что видно при наведении)
# --map=<имя>    открыть карту из missions/<имя>; --map=test — пробная из генератора
# --editor       включить редактор карт; --tool=<инструмент>, --brush=<N> — выбрать кисть
# --map-check    проверить карту и напечатать итог
# --cam=<x,y>    навести камеру на клетку
# --layer=<имя>  включить слой: water, bread, services, troubles
# --shot=<файл>  сохранить снимок экрана и выйти
# --model=<файл.glb>  выгрузить объёмную карту в файл модели (для Blender) и выйти
# --view         осмотр карты: без панелей и инструментов, внизу — как крутить и двигать

func _run_debug_args() -> void:
	var shot := ""
	var model := ""
	var wait := 0.0
	var bench := 0
	for arg in _lab_args():
		if arg == "--sea-stand":
			# Пробный стенд моря (tools/sea_stand.gd): выдуманный берег, не карта.
			_use_world(SeaStand.make("--nature" in _lab_args()))
		elif arg == "--mountains-off":
			# Прежний рисованный камень вместо гор из фотографий (для сравнения).
			world3d.mountains.enabled = false
			map_view.photo_rock = false
		elif arg == "--sea-off":
			# Прежняя вода вместо моря нового вида (для сравнения и замера скорости).
			world3d.sea.enabled = false
			world.changed.emit()
		elif arg.begins_with("--sea="):
			# Профиль моря: auto, calm_harbor, aqaba_default, windy_bay — сразу, без перехода.
			if world3d.sea.set_preset(arg.trim_prefix("--sea=")):
				world3d.sea.advance(1000.0, wind.power, 1.0, wind.fixed_angle if not is_nan(wind.fixed_angle) else wind.angle)
				world3d.sea.time = 0.0
		elif arg.begins_with("--sea-quality="):
			world3d.sea.set_quality(arg.trim_prefix("--sea-quality="))
		elif arg.begins_with("--sea-debug="):
			world3d.sea.set_debug(arg.trim_prefix("--sea-debug="))
		elif arg.begins_with("--sea-time="):
			# Поставить время моря (секунды) и остановить его — для снимков одной фазы.
			world3d.sea.time = float(arg.trim_prefix("--sea-time="))
			clock.set_speed(0)
		elif arg.begins_with("--bench="):
			# Замер скорости: столько кадров после прогрева (нужен --disable-vsync).
			bench = int(arg.trim_prefix("--bench="))
		elif arg == "--demo":
			_build_demo()
		elif arg == "--town":
			_build_town()
		elif arg == "--settle":
			# Пробное поселение на открытой карте (sim/settle.gd); в файл карты не попадает.
			var settled: Dictionary = Settle.build(world)
			print("SETTLE %s: top=%s foot=%s houses=%d built=%s missed=%s" % [world.map_name, settled["top"], settled["foot"], settled["houses"], settled["built"], settled["missed"]])
		elif arg == "--save":
			_on_action("save")
		elif arg == "--load":
			_on_action("load")
		elif arg == "--paint-test":
			await _paint_test()
		elif arg == "--trade":
			_on_action("trade")
		elif arg == "--grid":
			map_view.show_grid = true
		elif arg == "--no-hud":
			hud.visible = false
		elif arg == "--view":
			_view_only()
		elif arg.begins_with("--put="):
			# Поставить постройку для снимка: --put=<вид>,<x>,<y>
			var put := arg.trim_prefix("--put=").split(",")
			if put.size() == 3:
				world.place_building(put[0], Vector2i(int(put[1]), int(put[2])))
		elif arg.begins_with("--months="):
			for i in int(arg.trim_prefix("--months=")):
				var rep := Month.advance(world)
				var levels := [0, 0, 0, 0, 0, 0, 0]
				for h in world.houses:
					if world.houses[h]["people"] > 0:
						levels[world.houses[h]["level"]] += 1
				var goods := []
				for good in Balance.STORED:
					goods.append(world.goods_total(good))
				if rep["caravan"] != "":
					print("CARAVAN %d/%d %s" % [world.month, world.year, _caravan_text()])
				print("MONTH %d/%d treasury=%d people=%d feed=%d wheat=%d flour=%d bread=%d levels=%s goods=%s %s" % [world.month, world.year, world.treasury, world.population(), world.fields_feed(), world.wheat_total(), world.flour_total(), world.bread_total(), levels.slice(1), goods, rep])
			for i in 30:
				walkers.spawn()
		elif arg.begins_with("--info="):
			var xy := arg.trim_prefix("--info=").split(",")
			print("INFO %s: %s" % [arg.trim_prefix("--info="), " · ".join(_cell_info(Vector2i(int(xy[0]), int(xy[1]))))])
		elif arg.begins_with("--layer="):
			_on_action("layer_" + arg.trim_prefix("--layer="))
		elif arg.begins_with("--map="):
			if arg == "--map=test":
				_use_world(_new_world(FIRST_SEED))
			else:
				_open_map(arg.trim_prefix("--map="))
		elif arg.begins_with("--climate="):
			# Включить движок воды: --climate=<hills|shephelah|negev|aravah>
			world.climate = arg.trim_prefix("--climate=")
			if world.map_name == "":
				_add_sources()
			world.changed.emit()
		elif arg.begins_with("--weather="):
			# Погода для снимка: rain, storm, dust, calm
			weather.force = arg.trim_prefix("--weather=")
		elif arg.begins_with("--flora="):
			# --flora=<species>: every plant is this species
			Land3D.Flora.only = arg.trim_prefix("--flora=")
			world.changed.emit()
		elif arg.begins_with("--wind="):
			# --wind=<deg>[,<percent>]
			var parts := arg.trim_prefix("--wind=").split(",")
			wind.fixed_angle = deg_to_rad(float(parts[0]))
			if parts.size() > 1:
				wind.fixed_power = float(parts[1]) / 100.0
		elif arg == "--editor":
			_on_action("editor")
		elif arg == "--map-check":
			_on_action("map_check")
			print("MAP-CHECK %s:\n%s" % [world.map_name, _map_check_text()])
		elif arg.begins_with("--tool="):
			hud.select_tool(arg.trim_prefix("--tool="))
		elif arg.begins_with("--brush="):
			_on_action("brush_" + arg.trim_prefix("--brush="))
		elif arg.begins_with("--cam="):
			var at := arg.trim_prefix("--cam=").split(",")
			var cam_cell := Vector2i(int(at[0]), int(at[1]))
			if world.in_bounds(cam_cell):
				camera.position = map_view.relief.center(cam_cell)
				world3d.focus(cam_cell, true)
		elif arg == "--3d":
			_set_3d(true)
		elif arg == "--flat":
			_set_3d(false)
		elif arg.begins_with("--yaw="):
			world3d.orbit.goal_yaw = deg_to_rad(float(arg.trim_prefix("--yaw=")))
			world3d.orbit.snap()
		elif arg.begins_with("--tilt="):
			world3d.orbit.goal_tilt = clampf(deg_to_rad(float(arg.trim_prefix("--tilt="))), Orbit.TILT_MIN, Orbit.TILT_MAX)
			world3d.orbit.snap()
		elif arg.begins_with("--dist="):
			world3d.orbit.goal_dist = clampf(float(arg.trim_prefix("--dist=")), Orbit.DIST_MIN, Orbit.DIST_MAX)
			world3d.orbit.snap()
		elif arg == "--classic":
			# Классическая 2D-изометрия (как F10)
			_set_classic(true, true)
		elif arg == "--iso":
			# Вид без перспективы (изометрия)
			world3d.orbit.iso = true
			_view_refresh()
		elif arg == "--stops":
			# Классические остановки камеры: вид сразу встаёт на ближайшую
			world3d.orbit.stops = true
			world3d.orbit.settle()
			world3d.orbit.snap()
			_view_refresh()
		elif arg.begins_with("--sun="):
			# --sun=<screen|map>: свет привязан к экрану или к карте
			world3d.sun_on_screen = arg.trim_prefix("--sun=") == "screen"
			_view_refresh()
		elif arg.begins_with("--turn="):
			# Повернуть карту: --turn=<1|2|3> четверти оборота (ставить до --cam)
			_turn_map(int(arg.trim_prefix("--turn=")))
		elif arg.begins_with("--zoom="):
			_zoom(float(arg.trim_prefix("--zoom=")) / camera.zoom.x)
		elif arg.begins_with("--wait="):
			wait = float(arg.trim_prefix("--wait="))
		elif arg.begins_with("--shot="):
			shot = arg.trim_prefix("--shot=")
		elif arg.begins_with("--model="):
			model = arg.trim_prefix("--model=")
		elif arg == "--model-light":
			# Лёгкий файл модели: без пустынных камней
			ModelExport.light = true
	if model != "":
		# Выгрузить объёмную карту в файл модели .glb (view/model_export.gd).
		for i in 12:
			await get_tree().process_frame
		var result: Error = await ModelExport.save(world3d, model)
		print("MODEL %s: %s" % [model, error_string(result)])
		if shot == "":
			get_tree().quit()
	if shot != "":
		for i in 12:
			await get_tree().process_frame
		if wait > 0.0:
			await get_tree().create_timer(wait).timeout
			# Сколько рисуется и как быстро (скорость честная только с --disable-vsync).
			print("SPEED: %d кадров/с, %d тыс. треугольников в кадре" % [Engine.get_frames_per_second(),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
		if bench > 0:
			# Время кадра: срединное и 95-й процентиль, в миллисекундах.
			var times := []
			var last := Time.get_ticks_usec()
			for i in bench:
				await get_tree().process_frame
				var now := Time.get_ticks_usec()
				times.append((now - last) / 1000.0)
				last = now
			times.sort()
			var view := get_viewport().get_visible_rect().size
			print("BENCH: кадров %d, срединное %.2f мс, 95%% %.2f мс, окно %d×%d, море %s, качество %s, память картинок %.0f МиБ, %s" % [bench,
				times[bench / 2], times[mini(bench * 95 / 100, bench - 1)], view.x, view.y,
				"новое" if world3d.sea.enabled and world3d.sea_problems.is_empty() else "прежнее", Sea.QUALITIES[world3d.sea.quality],
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0,
				RenderingServer.get_video_adapter_name()])
		get_viewport().get_texture().get_image().save_png(shot)
		get_tree().quit()


func _paint_test() -> void:
	var before: int = world.road_count()
	hud.select_tool("road")
	await _fake_mouse(Vector2(700, 520), -1)
	await _fake_mouse(Vector2(700, 520), 1)
	for i in 12:
		await _fake_mouse(Vector2(700 + i * 16, 520 + i * 8), -1)
	await _fake_mouse(Vector2(892, 616), 0)
	var painted: int = world.road_count() - before
	await _fake_mouse(Vector2(1100, 300), -1)
	var idle: int = world.road_count() - before - painted
	hud.select_tool("demolish")
	await _fake_mouse(Vector2(700, 520), 1)
	await _fake_mouse(Vector2(700, 520), 0)
	var after_demolish: int = world.road_count() - before
	hud.select_tool("field")
	await _fake_mouse(Vector2(900, 420), -1)
	await _fake_mouse(Vector2(900, 420), 1)
	await _fake_mouse(Vector2(900, 420), 0)
	print("PAINT-TEST painted=%d after_release=%d after_demolish_one=%d buildings=%d" % [painted, idle, after_demolish, world.buildings.size()])
	hud.select_tool("")


## Подставная мышь: state -1 — движение, 1 — нажать левую, 0 — отпустить.
func _fake_mouse(pos: Vector2, state: int) -> void:
	var event: InputEventMouse
	if state == -1:
		event = InputEventMouseMotion.new()
	else:
		var button := InputEventMouseButton.new()
		button.button_index = MOUSE_BUTTON_LEFT
		button.pressed = state == 1
		event = button
	event.position = pos
	event.global_position = pos
	Input.parse_input_event(event)
	await get_tree().process_frame
	await get_tree().process_frame


## Продуманный город на ровной пашне: слева дома у садов (растут до знати), в середине
## службы и хлеб, дальше рабочая улица и поля вдоль дороги, справа — хозяйство
## части 3а: склад, мастерские, сады, старые рощи и виноградники.
func _build_town() -> void:
	var w := World.new()
	w.setup(80, 24)
	w.terrain.fill(Terrain.FERTILE)
	# Дожди пробного города (нужны на карте с климатом): первые годы без засух.
	w.seed_value = 2
	# Пробный город строится даром: казна в нём — как у богатого старого города.
	_use_world(w)
	for x in 80:
		w.place_road(Vector2i(x, 10))
	# Южная улица хозяйственного квартала и три переулка к ней.
	for x in range(39, 80):
		w.place_road(Vector2i(x, 15))
	for x in [39, 68, 79]:
		for y in range(11, 15):
			w.place_road(Vector2i(x, y))
	for x in [2, 12, 22, 36, 28, 34, 0]:
		w.place_building("well", Vector2i(x, 9))
	for x in [12, 13, 22, 23]:
		w.place_building("well", Vector2i(x, 8))
	for x in range(5, 7):
		w.place_house(Vector2i(x, 9))
	for x in range(4, 8):
		w.place_building("garden", Vector2i(x, 8))
	for x in range(14, 22):
		w.place_house(Vector2i(x, 9))
		w.place_house(Vector2i(x, 8))
	for x in [0, 4, 8, 11, 32, 36]:
		w.place_building("field", Vector2i(x, 11))
	# Рабочая улица: здесь живут те, кто кормит город.
	for c in [Vector2i(37, 9), Vector2i(38, 9), Vector2i(39, 9), Vector2i(23, 11), Vector2i(25, 11), Vector2i(27, 11), Vector2i(30, 11), Vector2i(31, 11), Vector2i(35, 11)]:
		w.place_house(c)
	var plan := [
		["market", 14, 11], ["altar", 17, 11], ["court", 19, 11], ["scribe_house", 22, 11],
		["healer_house", 24, 11], ["guard_post", 26, 11], ["granary", 28, 11], ["tax_house", 16, 11],
		["granary", 28, 7], ["field", 24, 6], ["quern", 30, 9], ["bakery", 26, 9],
		["quern", 29, 9], ["quern", 31, 9], ["quern", 33, 9],
		["bakery", 23, 9], ["bakery", 25, 9], ["bakery", 27, 9],
	]
	for entry in plan:
		w.place_building(entry[0], Vector2i(entry[1], entry[2]))
	# Хозяйство части 3а. Между улицами — склад, мастерские, поля чечевицы, пастбища
	# и инжирные сады; над главной дорогой — старые рощи и виноградники (плодоносят
	# сразу) и молодой виноградник; на южной улице живут работники.
	var goods_plan := [
		["warehouse", 40, 11], ["clay_pit", 42, 11], ["pottery", 44, 11], ["oil_press", 45, 11],
		["spinnery", 46, 11], ["weaver", 47, 11], ["winery", 48, 11],
		["lentil_field", 50, 11], ["lentil_field", 53, 11], ["lentil_field", 56, 11], ["lentil_field", 59, 11],
		["pasture", 62, 11], ["pasture", 65, 11],
		["fig_orchard", 69, 11], ["fig_orchard", 71, 11], ["fig_orchard", 73, 11],
		["fig_orchard", 75, 11], ["fig_orchard", 73, 8], ["granary", 75, 8],
		["well", 48, 9], ["well", 49, 9], ["well", 50, 9],
		["bakery", 51, 9], ["quern", 52, 9], ["bakery", 53, 9], ["quern", 54, 9],
		["vineyard", 55, 7],
		["quern", 40, 16], ["bakery", 41, 16], ["quern", 42, 16], ["bakery", 43, 16], ["granary", 58, 16],
		["quern", 51, 16], ["bakery", 52, 16],
	]
	# Под пастбищами — луг: на нём шерсти вдвое больше.
	for cell in World.footprint(Vector2i(62, 11), 3) + World.footprint(Vector2i(65, 11), 3):
		w.terrain[w.index_of(cell)] = Terrain.PASTURE
	for entry in goods_plan:
		w.place_building(entry[0], Vector2i(entry[1], entry[2]))
	for x in [58, 61, 64, 67, 70]:
		w.place_building("field", Vector2i(x, 7))
	for x in [60, 63, 66, 69, 72]:
		w.place_building("field", Vector2i(x, 16))
	for entry in [["olive_grove", 40], ["olive_grove", 43], ["vineyard", 46], ["vineyard", 49]]:
		w.place_old(entry[0], Vector2i(entry[1], 6))
	# Сборщики налогов хозяйственного квартала: у верхней улицы и у южной.
	w.place_building("tax_house", Vector2i(47, 9))
	w.place_building("tax_house", Vector2i(60, 14))
	for x in range(40, 47):
		w.place_house(Vector2i(x, 9))
	for x in range(44, 60):
		w.place_house(Vector2i(x, 14))
	for x in range(44, 50):
		w.place_building("well", Vector2i(x, 16))
	# Часть 3в: квартал материалов и караванный двор на новой улице южнее. Скала —
	# для каменоломни, лес — для лесоруба. Торговля настроена: излишки продаём,
	# железо для кузницы покупаем.
	for y in range(16, 21):
		w.place_road(Vector2i(39, y))
	for y in range(16, 20):
		w.place_road(Vector2i(57, y))
	for x in range(40, 71):
		w.place_road(Vector2i(x, 20))
	for x in range(40, 45):
		w.terrain[w.index_of(Vector2i(x, 23))] = Terrain.ROCK
	for x in range(47, 53):
		w.terrain[w.index_of(Vector2i(x, 23))] = Terrain.FOREST
	for entry in [
		["quarry", 40, 21], ["clay_pit", 40, 18], ["woodcutter", 49, 21], ["brickyard", 43, 18], ["smithy", 46, 19],
		["caravan_yard", 52, 17], ["tax_house", 56, 19], ["quern", 45, 21], ["bakery", 46, 21],
		["well", 61, 21], ["well", 62, 21], ["field", 64, 21], ["field", 67, 21],
	]:
		w.place_building(entry[0], Vector2i(entry[1], entry[2]))
	for x in range(55, 61):
		w.place_house(Vector2i(x, 21))
	w.trade = {"oil": "sell", "wine": "sell", "cloth": "sell", "pottery": "sell", "lentils": "sell", "figs": "sell", "stone": "sell", "brick": "sell", "iron": "buy"}
	# Заставы: ходоки служб и торговец не уходят в хозяйственный квартал.
	w.place_roadblock(Vector2i(40, 10))
	w.place_roadblock(Vector2i(39, 12))


## Пробному городу на карте с климатом нужны источники (ТЗ C5): у каждого колодца,
## водоёма и цистерны, от которых ещё не идёт канал, ставим «Источник» на ближайшем
## свободном месте у дороги.
func _add_sources() -> void:
	for id: int in world.buildings.keys():
		var b: Dictionary = world.buildings[id]
		if not Water.FEED_ORDER.has(b["type"]) or Water.linked(world, id):
			continue
		var from := Vector2i(b["x"], b["y"])
		var placed := false
		for r in range(1, Balance.CHANNEL_REACH + 2):
			for dy in range(-r, r + 1):
				for dx in range(-r, r + 1):
					var c := from + Vector2i(dx, dy)
					if placed or maxi(absi(dx), absi(dy)) != r or world.check_building("source", c) != "":
						continue
					world.place_building("source", c)
					if Water.linked(world, id) and not Roads.access(world, world.building_cells(world.building_at(c))).is_empty():
						placed = true
					else:
						world.demolish(c)


func _build_demo() -> void:
	# Пробная улица строится на пробной карте из генератора.
	if world.map_name != "":
		_use_world(_new_world(FIRST_SEED))
	var mid := Vector2i(world.width / 2, world.height / 2)
	for d in range(-14, 15):
		world.place_road(mid + Vector2i(d, 0))
		world.place_road(mid + Vector2i(-6, d))
	for d in range(-12, 13, 1):
		if d % 3 != 0:
			world.place_house(mid + Vector2i(d, 1))
	# Постройки этапа 1: каждая ставится на первое годное место у дороги.
	for type in ["well", "well", "well", "pool", "field", "field", "field", "field", "field",
			"granary", "quern", "quern", "quern", "bakery", "bakery", "bakery",
			"market", "altar", "court", "scribe_house", "healer_house", "guard_post", "tax_house",
			"warehouse", "clay_pit", "pottery", "lentil_field", "fig_orchard", "fig_orchard",
			"oil_press", "winery", "pasture", "spinnery", "weaver", "brickyard", "smithy", "caravan_yard"]:
		_demo_building(type, mid)
	for d in range(-12, 13, 3):
		world.place_building("garden", mid + Vector2i(d, 1))


## Ставит постройку на ближайшее к mid место, с которого есть выход на дорогу.
func _demo_building(type: String, mid: Vector2i) -> void:
	var best := Iso.NO_CELL
	for y in range(mid.y - 16, mid.y + 17):
		for x in range(mid.x - 16, mid.x + 17):
			var c := Vector2i(x, y)
			if world.check_building(type, c) != "":
				continue
			if Roads.access(world, World.footprint(c, Balance.BUILDINGS[type]["size"])).is_empty():
				continue
			if best == Iso.NO_CELL or (c - mid).length_squared() < (best - mid).length_squared():
				best = c
	if best != Iso.NO_CELL:
		world.place_building(type, best)


