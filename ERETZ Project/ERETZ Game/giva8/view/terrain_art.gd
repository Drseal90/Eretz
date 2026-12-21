extends RefCounted
## Картинки земли и предметов от ChatGPT. Бесшовные текстуры земли лежат в
## assets/terrain/, предметы (дуб, маслина, куст, валун, родник) — в assets/objects/.
## Их готовит tools/prepare_art.gd из исходных картинок в assets/source/.
## Файлы читаются прямо с диска, как картинки домов. Пока файла нет, карта
## рисуется цветными ромбами.

const Terrain = preload("res://giva8/sim/terrain.gd")

const FOLDER := "res://giva8/assets/terrain/"
const OBJECTS := "res://giva8/assets/objects/"
## Сколько клеток по стороне покрывает одна картинка земли.
const TILE_CELLS := 8.0
const PROP_VARIANTS := 4

const GROUND := {
	Terrain.PLAIN: "plain", Terrain.FERTILE: "fertile", Terrain.PASTURE: "pasture",
	Terrain.ROCK: "rock", Terrain.FOREST: "forest", Terrain.SCRUB: "scrub",
	Terrain.SAND: "sand", Terrain.WATER: "water", Terrain.WADI: "wadi",
	Terrain.SPRING: "plain", Terrain.SEA: "water",
}

static var _textures := {}


## Земля для типа клетки или null.
static func ground(t: int) -> Texture2D:
	return _load(FOLDER + GROUND.get(t, "plain"))


static func road() -> Texture2D:
	return _load(FOLDER + "road")


static func cliff() -> Texture2D:
	return _load(FOLDER + "cliff")


## Предмет: kind — oak, olive, bush, boulder или spring; variant — номер картинки.
static func prop(kind: String, variant: int) -> Texture2D:
	return _load(OBJECTS + "%s_%d" % [kind, variant % PROP_VARIANTS])


static func _load(name: String) -> Texture2D:
	var path := name + ".png"
	if not _textures.has(path):
		_textures[path] = null
		if FileAccess.file_exists(path):
			var image := Image.load_from_file(ProjectSettings.globalize_path(path))
			if image != null and not image.is_empty():
				image.generate_mipmaps()
				_textures[path] = ImageTexture.create_from_image(image)
	return _textures[path]
