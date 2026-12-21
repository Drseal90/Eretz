extends Node3D
## Лаборатория гор — Mountain Lab (ERETZ Mountain Engine): отдельная пробная сцена.
## Запуск:
##   Godot_Console.exe --path . res://mountain_lab.tscn
## или двойным щелчком — gory_lab.bat. Это не карта игры: в папку карт не попадает и
## ничего не сохраняет.
##
## На пробной карте 128 × 128 клеток (512 × 512 м) собрано всё, что просит ТЗ гор:
## тёмный зубчатый хребет с осыпями, красно-светлый слоистый останец, узкое ущелье,
## скальные столбы, сухое русло через светлую долину, дальние хребты и залив — море
## рисует ERETZ Water Engine (view/sea.gd, view/sea3d.gd). У гор и моря одна среда
## (view/env.gd): одно время, один ветер, одно солнце, одна погода.
##
## Клавиши — в подсказке внизу окна (строка MLAB_HELP). Ключи запуска после «--»:
##   --preset=<dawn|day|sunset|wind|rain|science>   профиль среды;
##   --off=<clouds,dust,haze,air,wet,relief,scree>  выключить эффекты;
##   --debug=<material|slope|source|normal|clouds|flow|wet|family>  служебный вид;
##   --classic       классика (без перспективы);    --hour=<час суток>;
##   --cam=<x,z> --yaw=<градусы> --tilt=<градусы> --dist=<клеток>  вид;
##   --time=<секунд> поставить время среды и остановить его;  --seed=<зерно>;
##   --dem=<карта> [--at=<x,y>] [--span=<клеток>]  вместо пробной карты — кусок карты
##                   с настоящими высотами (научный вид: форма только из карты);
##   --quality=<low|medium|high>, --no-sea, --no-hud, --shot=<файл.png>, --wait=<секунд>, --bench=<кадров>.

const Mountain = preload("res://view/mountain.gd")
const Mountain3D = preload("res://view/mountain3d.gd")
const Assets = preload("res://view/mountain_assets.gd")
const Env = preload("res://view/env.gd")
const Wind = preload("res://view/wind.gd")
const Orbit = preload("res://view/orbit.gd")
const Look = preload("res://view/look.gd")
const Sea = preload("res://view/sea.gd")
const Sea3D = preload("res://view/sea3d.gd")
const SeaAssets = preload("res://view/sea_assets.gd")
const World = preload("res://sim/world.gd")
const Terrain = preload("res://sim/terrain.gd")
const MapFile = preload("res://sim/map_file.gd")

const ORBIT_PER_PIXEL := 0.006
const ZOOM_STEP := 1.15
const PAN_SPEED := 0.9
const KEYS := {KEY_C: "clouds", KEY_P: "dust", KEY_H: "haze", KEY_G: "air", KEY_V: "wet", KEY_B: "relief", KEY_K: "scree", KEY_L: "plants", KEY_N: "rain"}

var env: RefCounted = Env.new()
var wind: RefCounted = Wind.new()
var sea: RefCounted = Sea.new()
var orbit: RefCounted = Orbit.new()
var mountains: Node3D
var field := {}
var paused := false

var _camera: Camera3D
var _sun: DirectionalLight3D
var _sky: Environment
var _label: Label
var _rain_mat: ShaderMaterial
var _sea_mat: ShaderMaterial
var _sea_field := {}
var _orbiting := false
var _panning := false
var _frozen := false
var _hud := true
var _dem_name := ""


func _ready() -> void:
	TranslationServer.set_locale("ru")
	var args := {}
	for arg: String in OS.get_cmdline_user_args():
		var parts := arg.trim_prefix("--").split("=", true, 1)
		args[parts[0]] = parts[1] if parts.size() > 1 else ""
	env.set_preset(args.get("preset", "day"))
	if args.has("hour"):
		env.hour = float(args["hour"])
	wind.fixed_power = env.wind_power
	# Поле: пробная карта или кусок карты с настоящими высотами.
	if args.has("dem"):
		var world: RefCounted = MapFile.load_map(MapFile.ROOT.path_join(args["dem"]))
		if world != null:
			var at := Vector2i(0, 0)
			if args.has("at"):
				var xy: PackedStringArray = args["at"].split(",")
				at = Vector2i(int(xy[0]), int(xy[1]))
			field = Mountain.from_world(world, at, int(args.get("span", "96")))
			_dem_name = args["dem"]
		if field.is_empty():
			print("ГОРЫ: у карты «%s» нет настоящих высот — показываю пробную карту" % args["dem"])
	if field.is_empty():
		field = Mountain.lab(int(args.get("seed", "1227")))
	if not args.has("no-sea"):
		_prepare_sea()
	field["has_sea"] = not _sea_field.is_empty()
	mountains = Mountain3D.new()
	add_child(mountains)
	mountains.setup(field)
	for name: String in args.get("off", "").split(",", false):
		if mountains.state.effects.has(name):
			mountains.state.effects[name] = false
	mountains.state.set_debug(args.get("debug", ""))
	mountains.state.set_quality(args.get("quality", "high"))
	mountains.plant(wind)
	_build_sea()
	_build_stage()
	# Вид.
	var cells: float = field["cells"]
	orbit.goal_target = Vector3(cells * 0.5, 0.0, cells * 0.55)
	orbit.goal_dist = 150.0
	orbit.goal_yaw = -0.35
	orbit.goal_tilt = 0.52
	if args.has("cam"):
		var xz: PackedStringArray = args["cam"].split(",")
		orbit.goal_target = Vector3(float(xz[0]), 0.0, float(xz[1]))
	if args.has("yaw"):
		orbit.goal_yaw = deg_to_rad(float(args["yaw"]))
	if args.has("tilt"):
		orbit.goal_tilt = deg_to_rad(float(args["tilt"]))
	if args.has("dist"):
		orbit.goal_dist = float(args["dist"])
	_ground_target()
	if args.has("classic"):
		orbit.classic(true)
	orbit.snap()
	if args.has("time"):
		_step(float(args["time"]))
		_frozen = true
	_hud = not args.has("no-hud")
	_build_hud()
	print("ГОРЫ: %s" % Mountain.summary(field))
	print("ГОРЫ: треугольников в сетках %d тыс.; материалы: %s" % [mountains.triangles / 1000,
		"из фотографий" if mountains.problems.is_empty() else "ровный цвет (%s)" % ", ".join(mountains.problems)])
	if args.has("shot") or args.has("bench"):
		_shoot(args.get("shot", ""), float(args.get("wait", "0")), int(args.get("bench", "0")))


## Поле моря по полю гор: клетка — море, если её середина ниже воды.
func _prepare_sea() -> void:
	if not SeaAssets.load_set().get("ok", false):
		return
	var cells: int = field["cells"]
	var n: int = field["n"]
	var sub := (n - 1) / cells
	var world := World.new()
	world.setup(cells, cells)
	var any := false
	for y in cells:
		for x in cells:
			var wet: bool = field["family"][mini(y * sub + sub / 2, n - 1) * n + mini(x * sub + sub / 2, n - 1)] == Mountain.SEA
			world.terrain[y * cells + x] = Terrain.SEA if wet else Terrain.PLAIN
			any = any or wet
	if not any:
		return
	_sea_field = Sea.field(world)
	Mountain.fit_shore(field, func(g: Vector2) -> float: return Sea.at(_sea_field, g)[0])


func _build_sea() -> void:
	if _sea_field.is_empty():
		return
	var wob := Mountain3D.noise_texture()
	_sea_mat = Sea3D.material(false)
	Sea3D.prepare(_sea_mat, SeaAssets.load_set(), false)
	Sea3D.share_field(_sea_mat, ImageTexture.create_from_image(_sea_field["image"]), wob, Vector2(field["cells"], field["cells"]), true)
	for mesh: ArrayMesh in Sea3D.build(_sea_field, field["sea_level"] / field["cell_m"], 20):
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = _sea_mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)


func _build_stage() -> void:
	_camera = Camera3D.new()
	add_child(_camera)
	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	_sun.shadow_blur = Look.SHADOW_BLUR
	_sun.shadow_bias = 0.06
	_sun.shadow_normal_bias = 1.2
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	_sun.directional_shadow_blend_splits = true
	add_child(_sun)
	_sky = Environment.new()
	_sky.background_mode = Environment.BG_COLOR
	_sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	var holder := WorldEnvironment.new()
	holder.environment = _sky
	add_child(holder)


func _build_hud() -> void:
	# Струи дождя — поверх вида, под подписями.
	var rain_layer := CanvasLayer.new()
	rain_layer.layer = 0
	add_child(rain_layer)
	var rain := ColorRect.new()
	rain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rain_mat = Mountain3D.rain_material()
	rain.material = _rain_mat
	rain_layer.add_child(rain)
	var layer := CanvasLayer.new()
	add_child(layer)
	_label = Label.new()
	_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_label.offset_left = 14
	_label.offset_right = -14
	_label.offset_top = -150
	_label.offset_bottom = -10
	_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.add_theme_color_override("font_color", Color(1, 1, 1))
	_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_label.add_theme_constant_override("outline_size", 6)
	_label.add_theme_font_size_override("font_size", 15)
	_label.visible = _hud
	layer.add_child(_label)


func _ground_target() -> void:
	var m: float = field["cell_m"]
	var p := Vector2(orbit.goal_target.x, orbit.goal_target.z) * m
	orbit.goal_target.y = maxf(Mountain.height_at(field, p), field["sea_level"]) / m


## Шаг времени среды: один на горы и море.
func _step(delta: float) -> void:
	wind.fixed_power = env.wind_power
	wind.step(delta, env.rain, env.dust)
	env.step(delta, wind)
	sea.advance(delta, env.wind_power, env.sun_share(), env.wind_angle)


func _process(delta: float) -> void:
	var dir := Vector2((1.0 if Input.is_key_pressed(KEY_D) else 0.0) - (1.0 if Input.is_key_pressed(KEY_A) else 0.0),
		(1.0 if Input.is_key_pressed(KEY_W) else 0.0) - (1.0 if Input.is_key_pressed(KEY_S) else 0.0))
	if dir != Vector2.ZERO:
		var move: float = orbit.goal_dist * PAN_SPEED * delta
		orbit.pan(dir.x * move, dir.y * move)
	if not orbit.is_classic():
		orbit.turn(((1.0 if Input.is_key_pressed(KEY_E) else 0.0) - (1.0 if Input.is_key_pressed(KEY_Q) else 0.0)) * delta * 1.4)
	orbit.tip(((1.0 if Input.is_key_pressed(KEY_R) else 0.0) - (1.0 if Input.is_key_pressed(KEY_F) else 0.0)) * delta * 0.9)
	orbit.keep_inside(field["cells"], field["cells"])
	_ground_target()
	orbit.step(delta)
	if not paused and not _frozen:
		_step(delta)
	_sync()


func _sync() -> void:
	if orbit.iso:
		_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		_camera.size = orbit.span()
		_camera.near = 0.5
		_camera.far = orbit.depth() + 700.0
	else:
		_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		_camera.fov = orbit.fov()
		_camera.near = maxf(orbit.eye_dist() - orbit.reach() - 40.0, 0.5) if orbit.narrow > 0.0 else 0.5
		_camera.far = orbit.depth() + 900.0
	_camera.transform = Transform3D(orbit.basis(), orbit.eye())
	var from: Vector3 = env.sun_dir()
	_sun.look_at_from_position(from * 100.0, Vector3.ZERO)
	_sun.light_color = env.sun_light()
	_sun.light_energy = env.sun_energy()
	_sun.directional_shadow_max_distance = orbit.depth() + 60.0
	_sky.background_color = env.horizon_color().lerp(env.sky_color(), 0.35)
	_sky.ambient_light_color = env.shade_light()
	_sky.ambient_light_energy = env.shade_energy()
	mountains.sync(env, wind, orbit.eye_dist())
	if _rain_mat != null:
		mountains.sync_rain(_rain_mat, env)
	if _sea_mat != null:
		Sea3D.update(_sea_mat, sea, from)
	if _label != null and _label.visible:
		_label.text = _state_text() + "\n" + tr("MLAB_HELP")


func _state_text() -> String:
	var off := []
	for name: String in Mountain.EFFECTS:
		if not mountains.state.on(name, env.neutral):
			off.append(tr("MLAB_FX_" + name.to_upper()))
	var tail := ""
	if paused or _frozen:
		tail += tr("MLAB_PAUSED")
	if env.day_runs:
		tail += tr("MLAB_DAY_RUNS")
	if _dem_name != "" and field["source"] == "dem":
		tail += tr("MLAB_SOURCE_DEM") % _dem_name
	tail += tr("MLAB_QUALITY") % tr("MLAB_QUALITY_" + Mountain.QUALITIES[mountains.state.quality].to_upper())
	if not mountains.problems.is_empty():
		tail += tr("MLAB_FALLBACK") % ", ".join(mountains.problems)
	return tr("MLAB_STATE") % [tr("MLAB_PRESET_" + env.preset.to_upper()), "%d:%02d" % [int(env.hour), int(fposmod(env.hour, 1.0) * 60.0)],
		roundi(env.wind_power * 100.0), roundi(env.rain * 100.0), roundi(env.cloud * 100.0), roundi(env.wetness * 100.0),
		roundi(mountains.dust_power(env) * 100.0), roundi(mountains.haze_power(env) * 100.0),
		", ".join(off) if not off.is_empty() else tr("MLAB_NONE"),
		Mountain.DEBUGS[mountains.state.debug] if mountains.state.debug > 0 else "—",
		tr("MLAB_VIEW_CLASSIC") if orbit.is_classic() else tr("MLAB_VIEW_VOLUME"), tail]


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_RIGHT:
				_orbiting = event.pressed
				if not event.pressed:
					orbit.settle()
			MOUSE_BUTTON_MIDDLE:
				_panning = event.pressed
			MOUSE_BUTTON_WHEEL_UP:
				if event.pressed:
					orbit.zoom(ZOOM_STEP)
			MOUSE_BUTTON_WHEEL_DOWN:
				if event.pressed:
					orbit.zoom(1.0 / ZOOM_STEP)
	elif event is InputEventMouseMotion and _orbiting:
		orbit.turn(event.relative.x * ORBIT_PER_PIXEL)
		orbit.tip(event.relative.y * ORBIT_PER_PIXEL)
	elif event is InputEventMouseMotion and _panning:
		orbit.drag(event.relative, get_viewport().get_visible_rect().size.y)
	elif event is InputEventKey and event.pressed and not event.echo:
		press(event.keycode)


## Нажатие клавиши лаборатории (отдельной функцией — её зовут и проверки).
func press(key: int) -> void:
	if key >= KEY_1 and key <= KEY_6:
		env.set_preset(Env.PRESET_ORDER[key - KEY_1])
	elif KEYS.has(key):
		mountains.state.toggle(KEYS[key])
	elif key == KEY_SPACE:
		paused = not paused
	elif key == KEY_T:
		env.day_runs = not env.day_runs
	elif key == KEY_M:
		mountains.state.debug = (mountains.state.debug + 1) % Mountain.DEBUGS.size()
	elif key == KEY_F9:
		mountains.state.quality = (mountains.state.quality + 1) % Mountain.QUALITIES.size()
	elif key == KEY_F10:
		orbit.classic(not orbit.is_classic())
	elif key == KEY_HOME:
		orbit.home()
		orbit.goal_dist = 150.0
	elif orbit.is_classic() and (key == KEY_Q or key == KEY_E):
		orbit.notch(1 if key == KEY_E else -1)


func _shoot(shot: String, wait: float, bench: int) -> void:
	for i in 12:
		await get_tree().process_frame
	if wait > 0.0:
		await get_tree().create_timer(wait).timeout
		print("SPEED: %d кадров/с, %d тыс. треугольников в кадре" % [Engine.get_frames_per_second(),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
	if bench > 0:
		var times := []
		var last := Time.get_ticks_usec()
		for i in bench:
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			times.append((now - last) / 1000.0)
			last = now
		times.sort()
		var view := get_viewport().get_visible_rect().size
		print("BENCH: кадров %d, срединное %.2f мс, 95%% %.2f мс, окно %d×%d, профиль %s, выключено [%s], память картинок %.0f МиБ, %s" % [bench,
			times[bench / 2], times[mini(bench * 95 / 100, bench - 1)], view.x, view.y, env.preset,
			",".join(Mountain.EFFECTS.filter(func(e: String) -> bool: return not mountains.state.on(e, env.neutral))),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0,
			RenderingServer.get_video_adapter_name()])
	if shot != "":
		get_viewport().get_texture().get_image().save_png(shot)
	get_tree().quit()
