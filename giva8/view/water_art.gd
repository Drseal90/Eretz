extends RefCounted
## Картинки воды из assets/water/ (ChatGPT по art-prompts/water-system.md, фон убран
## скриптом). Файлы читаются прямо с диска, как картинки домов; пока файла нет,
## map_view рисует заглушку.

const FOLDER := "res://giva8/assets/water/"

static var _textures := {}
## Плитка -> ромб её верхней грани в точках картинки: [верх, право, низ, лево].
static var _diamonds := {}


static func texture(name: String) -> Texture2D:
	var path := FOLDER + name + ".png"
	if not _textures.has(path):
		_textures[path] = null
		if FileAccess.file_exists(path):
			var image := Image.load_from_file(ProjectSettings.globalize_path(path))
			if image != null and not image.is_empty():
				_diamonds[name] = _find_diamond(image)
				image.generate_mipmaps()
				_textures[path] = ImageTexture.create_from_image(image)
	return _textures[path]


## Верхняя грань плитки-ромба (2:1) в точках картинки: левый и правый углы грани —
## крайние непрозрачные столбцы картинки (их верхние точки), ниже идут боковые стенки.
static func diamond(name: String) -> PackedVector2Array:
	texture(name)
	return _diamonds.get(name, PackedVector2Array())


static func _find_diamond(image: Image) -> PackedVector2Array:
	var w := image.get_width()
	var h := image.get_height()
	var x0 := 0
	var x1 := w - 1
	while x0 < w - 1 and _top_opaque(image, x0) < 0:
		x0 += 1
	while x1 > 0 and _top_opaque(image, x1) < 0:
		x1 -= 1
	var y_mid := (_top_opaque(image, mini(x0 + 1, w - 1)) + _top_opaque(image, maxi(x1 - 1, 0))) * 0.5
	var width := float(x1 - x0)
	var cx := x0 + width * 0.5
	return PackedVector2Array([
		Vector2(cx, y_mid - width * 0.25), Vector2(x1, y_mid), Vector2(cx, y_mid + width * 0.25), Vector2(x0, y_mid),
	])


## Верхняя непрозрачная точка столбца x; -1 — столбец пуст.
static func _top_opaque(image: Image, x: int) -> float:
	for y in image.get_height():
		if image.get_pixel(x, y).a > 0.5:
			return y
	return -1.0
