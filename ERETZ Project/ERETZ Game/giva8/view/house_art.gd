extends RefCounted
## Картинки и 3D-модели домов из папки assets/houses/.
## Файлы читаются прямо с диска, поэтому новый файл достаточно положить в папку —
## открывать редактор Godot не нужно. Имена файлов — в assets/houses/README.md.
##   <вид>_closed.png — закрытый дом на карте
##   <вид>_open.png   — открытый дом (при наведении и в окне дома)
##   <вид>.glb        — 3D-модель; пока её нет, окно дома строит модель само
## Если одной из двух картинок нет, показывается другая.

const FOLDER := "res://giva8/assets/houses/"

static var _textures := {}


## Есть ли именно эта картинка (без подмены другой).
static func has_texture(kind: String, open: bool) -> bool:
	return _load(kind, open) != null


## Картинка дома; если нужной нет — вторая картинка того же дома; если нет обеих — null.
static func texture(kind: String, open: bool) -> Texture2D:
	var tex := _load(kind, open)
	return tex if tex != null else _load(kind, not open)


static func _load(kind: String, open: bool) -> Texture2D:
	var path := FOLDER + kind + ("_open.png" if open else "_closed.png")
	if not _textures.has(path):
		_textures[path] = null
		if FileAccess.file_exists(path):
			var image := Image.load_from_file(ProjectSettings.globalize_path(path))
			if image != null and not image.is_empty():
				image.generate_mipmaps()
				_textures[path] = ImageTexture.create_from_image(image)
	return _textures[path]


## Новая копия 3D-модели дома из файла или null, если файла нет.
static func model(kind: String) -> Node3D:
	var path := FOLDER + kind + ".glb"
	if not FileAccess.file_exists(path):
		return null
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(ProjectSettings.globalize_path(path), state) != OK:
		return null
	return doc.generate_scene(state) as Node3D
