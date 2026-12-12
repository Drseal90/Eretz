extends RefCounted
## Выгрузка объёмной карты в файл модели .glb — его открывает Blender (Файл → Импорт →
## glTF) и «Средство 3D-просмотра» Windows. В файле: земля с раскраской, срез по краям,
## деревья и кусты по породам, камни, постройки, желоба и родники, вода. Одна клетка карты —
## одна единица длины. Движения (ветер, течение) в файле нет — это снимок карты.
##
## Запуск: Godot_Console.exe --path . -- --no-hud --map=<имя> --model=<файл.glb>

const Flora = preload("res://view/flora.gd")
const Water3D = preload("res://view/water3d.gd")
const Stones = preload("res://view/stones.gd")
const Look = preload("res://view/look.gd")

## Сторона картинки с раскраской земли, точек.
const TEXTURE := 4096
## Качество сжатия картинки земли (0…1).
const QUALITY := 0.90
## Цвет камней в файле модели по породе: известняк, кремень, корка (в игре — картинки).
const STONE_PAINT := [Color(0.70, 0.58, 0.44), Color(0.34, 0.25, 0.19), Color(0.60, 0.46, 0.33)]
## Формы камней, которые в файл модели не идут (мелочь, а весит много).
const STONES_SKIP := ["flint"]
## Лёгкий файл (ключ запуска --model-light): без пустынных камней, картинка земли
## вдвое мельче и сжата сильнее — чтобы архив
## карты с большим лесом проходил на телефон.
static var light := false
## Породы, которых нет в лёгком файле: шалфей, колючий кустарник, ракитник.
const LIGHT_SKIP := ["sage", "burnet", "broom"]
const SPECIES_NAMES := {
	"olive": "Оливы", "oak": "Дубы", "pine": "Сосны", "cypress": "Кипарисы",
	"fig": "Смоковницы", "pomegranate": "Гранаты", "acacia": "Акации",
	"tamarisk": "Тамариски", "palm": "Пальмы", "sage": "Шалфей",
	"burnet": "Колючий кустарник", "broom": "Ракитник", "oleander": "Олеандр",
}

static var _plants := {}


## Картинки без прозрачности пишутся в файл сжатыми (JPEG), с прозрачностью — как
## есть (PNG): земля большая и непрозрачная, листва маленькая и с вырезом.
class Mixed extends GLTFDocumentExtension:
	func _get_saveable_image_formats() -> PackedStringArray:
		return PackedStringArray(["Mixed"])

	func _serialize_image_to_bytes(_state: GLTFState, image: Image, image_dict: Dictionary, _image_format: String, lossy_quality: float) -> PackedByteArray:
		if image.detect_alpha() != Image.ALPHA_NONE:
			image_dict["mimeType"] = "image/png"
			return image.save_png_to_buffer()
		image_dict["mimeType"] = "image/jpeg"
		return image.save_jpg_to_buffer(lossy_quality)

	func _serialize_texture_json(_state: GLTFState, texture_json: Dictionary, gltf_texture: GLTFTexture, _image_format: String) -> Error:
		texture_json["source"] = gltf_texture.src_image
		return OK


static func _new_parts() -> Dictionary:
	return {"verts": PackedVector3Array(), "normals": PackedVector3Array(), "colors": PackedColorArray(),
		"uv": PackedVector2Array(), "order": PackedInt32Array()}


## Дерево породы для файла модели: {"wood": части, "leaf": части}. В игре клуб листвы —
## одна точка, которую видеокарта разворачивает к камере; в файле камеры нет, поэтому
## каждый клуб становится тремя скрещёнными листами — крона объёмна с любой стороны.
static func plant_parts(species: String, shape: int) -> Dictionary:
	var key := [species, shape % Flora.SHAPES]
	if _plants.has(key):
		return _plants[key]
	# В файл карты идут облегчённые копии деревьев: полные модели на всю карту весят
	# слишком много (сами они лежат в blender/flora.blend).
	var src: Dictionary = Flora.grow(species, key[1], true)
	var wood := _new_parts()
	var leaf := _new_parts()
	var wood_seen := {}
	var leaf_seen := {}
	var order: PackedInt32Array = src["order"]
	for t in range(0, order.size(), 3):
		var first: int = order[t]
		var leafy: bool = src["colors"][first].a > 0.001
		var card: bool = src["uv2"][first].length_squared() > 0.0
		for plane in (3 if card else 1):
			for k in 3:
				var i: int = order[t + k]
				if leafy:
					leaf["order"].append(_copy(src, i, plane if card else -1, leaf, leaf_seen))
				else:
					wood["order"].append(_copy(src, i, -1, wood, wood_seen))
	_plants[key] = {"wood": wood, "leaf": leaf}
	return _plants[key]


## Перенести вершину дерева в части to; plane 0…2 — какой из трёх листов клуба.
static func _copy(src: Dictionary, i: int, plane: int, to: Dictionary, seen: Dictionary) -> int:
	var key := i * 4 + plane + 1
	if seen.has(key):
		return seen[key]
	var at: Vector3 = src["verts"][i]
	var normal: Vector3 = src["normals"][i]
	var c: Color = src["colors"][i]
	if plane >= 0:
		var corner: Vector2 = src["uv2"][i]
		var turn := at.dot(Vector3(17.1, 9.3, 13.7))
		var a := Vector3(cos(turn), 0, sin(turn))
		var b := Vector3(-sin(turn), 0, cos(turn))
		var axes: Array = [[a, Vector3.UP], [b, Vector3.UP], [a, b]][plane]
		var out: Vector3 = axes[0] * corner.x + axes[1] * corner.y
		at += out
		# Край клуба отвёрнут от середины — клуб круглится на свету.
		normal = (normal + out.normalized() * 0.45).normalized()
	else:
		# Древесина в игре светлее своей краски (см. шейдер растений).
		var gain := 1.0 if c.a > 0.001 else 1.35
		c = Color(c.r * gain, c.g * gain, c.b * gain)
	var at_index: int = to["verts"].size()
	to["verts"].append(at)
	to["normals"].append(normal)
	to["colors"].append(Color(minf(c.r, 1.0), minf(c.g, 1.0), minf(c.b, 1.0), 1.0))
	to["uv"].append(src["uv"][i])
	seen[key] = at_index
	return at_index


## Добавить части from в общие части to: с переносом xform и подкраской tint.
static func _append(to: Dictionary, from: Dictionary, xform: Transform3D, tint: Color) -> void:
	var base: int = to["verts"].size()
	var turn := xform.basis.orthonormalized()
	var verts: PackedVector3Array = from["verts"]
	var normals: PackedVector3Array = from["normals"]
	var colors: PackedColorArray = from["colors"]
	var has_normals := normals.size() == verts.size()
	var has_colors := colors.size() == verts.size()
	for i in verts.size():
		to["verts"].append(xform * verts[i])
		to["normals"].append(turn * normals[i] if has_normals else Vector3.UP)
		var c: Color = colors[i] if has_colors else Color.WHITE
		# Краска игры задана «как видит глаз», а файл модели ждёт её в линейном виде:
		# без перевода кора, камни и постройки выходят в Blender белёсыми.
		to["colors"].append(Color(minf(c.r * tint.r, 1.0), minf(c.g * tint.g, 1.0), minf(c.b * tint.b, 1.0), 1.0).srgb_to_linear())
	if from["uv"].size() == verts.size():
		to["uv"].append_array(from["uv"])
	else:
		for i in verts.size():
			to["uv"].append(Vector2.ZERO)
	for i: int in from["order"]:
		to["order"].append(base + i)


## Части из готовой сетки игры. still_water — сетка воды: ручьи стока в ней видны
## только в дождь, в файл модели они не идут.
static func _from_mesh(mesh: Mesh, still_water := false) -> Dictionary:
	var parts := _new_parts()
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var one := _new_parts()
		one["verts"] = arrays[Mesh.ARRAY_VERTEX]
		if arrays[Mesh.ARRAY_NORMAL] != null:
			one["normals"] = arrays[Mesh.ARRAY_NORMAL]
		if arrays[Mesh.ARRAY_COLOR] != null:
			one["colors"] = arrays[Mesh.ARRAY_COLOR]
		one["order"] = arrays[Mesh.ARRAY_INDEX]
		if still_water and arrays[Mesh.ARRAY_TEX_UV] != null:
			var kinds: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
			var kept := PackedInt32Array()
			var order: PackedInt32Array = one["order"]
			for t in range(0, order.size(), 3):
				if absf(kinds[order[t]].x - Water3D.RUNOFF) > 0.5:
					kept.append_array([order[t], order[t + 1], order[t + 2]])
			one["order"] = kept
		_append(parts, one, Transform3D.IDENTITY, Color.WHITE)
	return parts


static func _surface(mesh: ArrayMesh, parts: Dictionary, material: Material, with_uv: bool, with_colors := true) -> void:
	if parts["verts"].is_empty():
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = parts["verts"]
	arrays[Mesh.ARRAY_NORMAL] = parts["normals"]
	if with_colors:
		arrays[Mesh.ARRAY_COLOR] = parts["colors"]
	if with_uv:
		arrays[Mesh.ARRAY_TEX_UV] = parts["uv"]
	arrays[Mesh.ARRAY_INDEX] = parts["order"]
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(mesh.get_surface_count() - 1, material)


static func _node(root: Node3D, title: String, mesh: ArrayMesh) -> void:
	if mesh.get_surface_count() == 0:
		return
	mesh.resource_name = title + " · сетка"
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = mesh
	root.add_child(node)


static func _paint(title: String, rough := 1.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.resource_name = title
	mat.vertex_color_use_as_albedo = true
	mat.roughness = rough
	mat.metallic_specular = 0.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


## Собрать карту объёмного вида land (view/land3d.gd) в файл path. Ждёт два кадра:
## раскраску земли снимает видеокарта.
static func save(land: Node3D, path: String) -> Error:
	var w: int = land.world.width
	var h: int = land.world.height
	var root := Node3D.new()
	root.name = "Карта"
	# Что есть на карте: земля, срез, растения, постройки, каменные желоба, вода.
	var chunks := []
	var groups := {"skirt": _new_parts(), "town": _new_parts(), "works": _new_parts(), "water": _new_parts(), "stones": _new_parts()}
	var flora := {}
	_gather(land._land, land, "skirt", chunks, groups, flora)
	_gather(land._plants, land, "town", chunks, groups, flora)
	_gather(land._stones, land, "stones", chunks, groups, flora)
	_gather(land._town, land, "town", chunks, groups, flora)
	_gather(land._blocks, land, "town", chunks, groups, flora)
	_gather(land._works, land, "works", chunks, groups, flora)

	# Земля: одна сетка без швов, раскраска — картинкой, снятой сверху.
	var ground := _new_parts()
	var sub: int = land.SUB
	var seen := {}
	for chunk: MeshInstance3D in chunks:
		var arrays := chunk.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var remap := PackedInt32Array()
		remap.resize(verts.size())
		for i in verts.size():
			var v := verts[i]
			var key := roundi(v.x * sub) + roundi(v.z * sub) * (w * sub + 1)
			if not seen.has(key):
				seen[key] = ground["verts"].size()
				ground["verts"].append(v)
				ground["normals"].append(normals[i])
				ground["uv"].append(Vector2(v.x / w, v.z / h))
			remap[i] = seen[key]
		for i: int in arrays[Mesh.ARRAY_INDEX]:
			ground["order"].append(remap[i])
	var picture := await _bake(land, chunks, w, h)
	var soil := StandardMaterial3D.new()
	soil.resource_name = "Краска земли"
	soil.albedo_texture = ImageTexture.create_from_image(picture)
	soil.roughness = 1.0
	soil.metallic_specular = 0.0
	var ground_mesh := ArrayMesh.new()
	_surface(ground_mesh, ground, soil, true, false)
	_node(root, "Земля", ground_mesh)

	var stone := _paint("Камень и постройки")
	for item: Array in [["skirt", "Срез земли"], ["stones", "Камни"], ["town", "Постройки"], ["works", "Желоба и родники"]]:
		var mesh := ArrayMesh.new()
		_surface(mesh, groups[item[0]], stone, false)
		_node(root, item[1], mesh)

	var wet := _paint("Краска воды", 0.12)
	wet.albedo_color = Color(1, 1, 1, 0.86)
	wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var water_mesh := ArrayMesh.new()
	_surface(water_mesh, groups["water"], wet, false)
	_node(root, "Вода", water_mesh)

	# Растения: на каждую породу — своя сетка из двух частей, древесины и листвы.
	var bark := _paint("Кора")
	var leaves := _paint("Листва")
	var sheet: Image = Flora.leaf_sheet()
	if light:
		# В лёгком файле картинка листвы вдвое мельче.
		sheet = sheet.duplicate()
		sheet.resize(sheet.get_width() / 2, sheet.get_height() / 2, Image.INTERPOLATE_LANCZOS)
	leaves.albedo_texture = ImageTexture.create_from_image(sheet)
	leaves.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	leaves.alpha_scissor_threshold = 0.40
	for species: String in Flora.names():
		if not flora.has(species):
			continue
		var mesh := ArrayMesh.new()
		_surface(mesh, flora[species]["wood"], bark, false)
		_surface(mesh, flora[species]["leaf"], leaves, true)
		_node(root, "%s (%d)" % [SPECIES_NAMES.get(species, species), flora[species]["count"]], mesh)

	var extension := Mixed.new()
	GLTFDocument.register_gltf_document_extension(extension)
	var doc := GLTFDocument.new()
	doc.image_format = "Mixed"
	doc.lossy_quality = 0.80 if light else QUALITY
	var state := GLTFState.new()
	var err := doc.append_from_scene(root, state)
	if err == OK:
		err = doc.write_to_filesystem(state, path)
	GLTFDocument.unregister_gltf_document_extension(extension)
	root.free()
	return err


## Обойти узлы объёмного вида и разложить их по частям файла.
static func _gather(node: Node, land: Node3D, group: String, chunks: Array, groups: Dictionary, flora: Dictionary) -> void:
	if node is Node3D and not node.visible:
		return
	if node is MultiMeshInstance3D and node.has_meta("flora"):
		# У дерева на карте два вида — полный и облегчённый; в файл идёт один.
		if node.get_meta("far", false):
			return
		var kind: Array = node.get_meta("flora")
		var multi: MultiMesh = node.multimesh
		var base: Transform3D = land.global_transform.affine_inverse() * node.global_transform
		for i in multi.instance_count:
			_plant(flora, kind, base * multi.get_instance_transform(i), multi.get_instance_color(i))
	elif node is MultiMeshInstance3D and node.has_meta("stones"):
		# Осколки кремня — мелочь, видная только вблизи: в файл не идут.
		if light or Stones.SHAPES[node.get_meta("stones")]["name"] in STONES_SKIP:
			return
		# Камни: в игре их красит картинка, в файл идёт ровный цвет породы и облегчённая
		# копия формы — камней на карте тысячи.
		var multi: MultiMesh = node.multimesh
		var base: Transform3D = land.global_transform.affine_inverse() * node.global_transform
		var shape: Dictionary = Stones.build(node.get_meta("stones"), node.get_meta("variant", 0), true)
		shape["uv"] = PackedVector2Array()
		for i in multi.instance_count:
			var rock: Color = STONE_PAINT[clampi(roundi(multi.get_instance_custom_data(i).r), 0, STONE_PAINT.size() - 1)]
			_append(groups["stones"], shape, base * multi.get_instance_transform(i), rock * multi.get_instance_color(i))
	elif node is MeshInstance3D and node.mesh != null:
		var xform: Transform3D = land.global_transform.affine_inverse() * node.global_transform
		if node.has_meta("flora"):
			_plant(flora, node.get_meta("flora"), xform, Color.WHITE)
		elif node.material_override == land._land_mat:
			chunks.append(node)
		elif node.material_override == land._water_mat:
			_append(groups["water"], _from_mesh(node.mesh, true), xform, Color.WHITE)
		elif node.material_override == land._build_mat:
			# Общая краска построек чуть приглушает их цвета — как в игре.
			_append(groups[group], _from_mesh(node.mesh), xform, Look.BUILD_TONE)
	for child in node.get_children():
		_gather(child, land, group, chunks, groups, flora)


static func _plant(flora: Dictionary, kind: Array, xform: Transform3D, tint: Color) -> void:
	var species: String = kind[0]
	# В лёгкий файл мелкие кустики не идут: их сотни, а видны только вблизи.
	if light and species in LIGHT_SKIP:
		return
	if not flora.has(species):
		flora[species] = {"wood": _new_parts(), "leaf": _new_parts(), "count": 0}
	var parts := plant_parts(species, kind[1])
	_append(flora[species]["wood"], parts["wood"], xform, tint)
	_append(flora[species]["leaf"], parts["leaf"], xform, tint)
	flora[species]["count"] += 1


## Раскраска земли одной картинкой: земля снята строго сверху тем же шейдером, что
## в игре, но без света, ветра и сетки. Левый верхний угол картинки — клетка (0, 0).
static func _bake(land: Node3D, chunks: Array, w: int, h: int) -> Image:
	var view := SubViewport.new()
	view.own_world_3d = true
	var side := maxi(w, h)
	var texture := TEXTURE / 2 if light else TEXTURE
	view.size = Vector2i(texture * w / side, texture * h / side)
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var source: ShaderMaterial = land._land_mat
	var shader := Shader.new()
	shader.code = land.LAND_SHADER.replace("render_mode diffuse_lambert, specular_disabled;", "render_mode unshaded;")
	var flat := ShaderMaterial.new()
	flat.shader = shader
	for uniform: Dictionary in source.shader.get_shader_uniform_list():
		flat.set_shader_parameter(uniform["name"], source.get_shader_parameter(uniform["name"]))
	flat.set_shader_parameter("wind_power", 0.0)
	flat.set_shader_parameter("water_rain", 0.0)
	flat.set_shader_parameter("grid", 0.0)
	# Камень гор из фотографий запекается в картинку земли как есть: сухой, без теней
	# облаков — погода в файл модели не попадает.
	flat.set_shader_parameter("env_cloud_on", 0.0)
	flat.set_shader_parameter("env_wet", 0.0)
	flat.set_shader_parameter("mt_rock_wet", 0.0)
	for chunk: MeshInstance3D in chunks:
		var copy := MeshInstance3D.new()
		copy.mesh = chunk.mesh
		copy.material_override = flat
		view.add_child(copy)
	var eye := Camera3D.new()
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.size = h
	eye.near = 1.0
	eye.far = 200.0
	view.add_child(eye)
	land.add_child(view)
	eye.look_at_from_position(Vector3(w * 0.5, 100.0, h * 0.5), Vector3(w * 0.5, 0.0, h * 0.5), Vector3(0, 0, -1))
	eye.current = true
	for i in 3:
		await land.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var picture := view.get_texture().get_image()
	picture.convert(Image.FORMAT_RGB8)
	view.queue_free()
	return picture
