extends RefCounted
## Картинки и 3D-модели домов из папки assets/houses/.
## Файлы читаются прямо с диска, поэтому новый файл достаточно положить в папку —
## открывать редактор Godot не нужно. Пока файла нет, игра рисует заглушку.
##   <вид>_closed.png — закрытый дом на карте
##   <вид>_open.png   — открытый дом (при наведении и в окне дома)
##   <вид>.glb        — 3D-модель для вращения в окне дома
## Вид дома: tent (шатёр), hut (хижина) — см. sim/house_info.gd.

const FOLDER := "res://assets/houses/"

static var _textures := {}


## Картинка дома или null, если её ещё нет.
static func texture(kind: String, open: bool) -> Texture2D:
	var path := FOLDER + kind + ("_open.png" if open else "_closed.png")
	if not _textures.has(path):
		_textures[path] = null
		if FileAccess.file_exists(path):
			var image := Image.load_from_file(ProjectSettings.globalize_path(path))
			if image != null and not image.is_empty():
				_textures[path] = ImageTexture.create_from_image(image)
	return _textures[path]


## Новая копия 3D-модели дома или null, если модели ещё нет.
static func model(kind: String) -> Node3D:
	var path := FOLDER + kind + ".glb"
	if not FileAccess.file_exists(path):
		return null
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(ProjectSettings.globalize_path(path), state) != OK:
		return null
	return doc.generate_scene(state) as Node3D
