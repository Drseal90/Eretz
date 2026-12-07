extends RefCounted
## Картинки воды из assets/water/ (ChatGPT по art-prompts/water-system.md, фон убран
## скриптом). Файлы читаются прямо с диска, как картинки домов; пока файла нет,
## map_view рисует заглушку.

const FOLDER := "res://assets/water/"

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


## Верхняя грань плитки-ромба (2:1) в точках картинки. Левый угол грани — первая
## непрозрачная точка у левого края картинки; ниже него идёт боковая стенка плитки.
static func diamond(name: String) -> PackedVector2Array:
	texture(name)
	return _diamonds.get(name, PackedVector2Array())


static func _find_diamond(image: Image) -> PackedVector2Array:
	var w := float(image.get_width())
	var x := 2
	var y_left := image.get_height() * 0.5
	for y in image.get_height():
		if image.get_pixel(x, y).a > 0.5:
			y_left = y
			break
	var half_h := w * 0.25
	return PackedVector2Array([
		Vector2(w * 0.5, y_left - half_h), Vector2(w, y_left), Vector2(w * 0.5, y_left + half_h), Vector2(0, y_left),
	])
