extends RefCounted
## Картинки земли и предметов из папки assets/terrain/ (сняты в Blender,
## скрипт tools/relief/terrain_tiles.py). Файлы читаются прямо с диска, как
## картинки домов. Пока файла нет, карта рисуется цветными ромбами.
##   ground_<вид>.png — бесшовный кусок земли сверху, на TILE_CELLS×TILE_CELLS клеток
##   oak_N, bush_N, stone_N.png — дерево, куст, камень в изометрии; центр клетки
##   приходится на точку ANCHOR от левого верхнего угла картинки

const Terrain = preload("res://sim/terrain.gd")

const FOLDER := "res://assets/terrain/"
## Сколько клеток по стороне покрывает одна картинка земли.
const TILE_CELLS := 4.0
## Где в картинке предмета стоит центр клетки (от нижнего края).
const PROP_FOOT := {"oak": 24.0, "bush": 20.0, "stone": 20.0}
const PROP_VARIANTS := 3

const GROUND := {
	Terrain.PLAIN: "plain", Terrain.FERTILE: "fertile", Terrain.PASTURE: "pasture",
	Terrain.ROCK: "rock", Terrain.FOREST: "forest", Terrain.SCRUB: "scrub",
	Terrain.SAND: "sand", Terrain.WATER: "water", Terrain.WADI: "wadi",
	Terrain.SPRING: "plain", Terrain.SEA: "water",
}

static var _textures := {}


## Земля для типа клетки или null.
static func ground(t: int) -> Texture2D:
	return _load("ground_" + GROUND.get(t, "plain"))


static func road() -> Texture2D:
	return _load("ground_road")


static func cliff() -> Texture2D:
	return _load("ground_cliff")


## Предмет: kind — oak, bush или stone; variant — номер картинки.
static func prop(kind: String, variant: int) -> Texture2D:
	return _load("%s_%d" % [kind, variant % PROP_VARIANTS])


static func _load(name: String) -> Texture2D:
	var path := FOLDER + name + ".png"
	if not _textures.has(path):
		_textures[path] = null
		if FileAccess.file_exists(path):
			var image := Image.load_from_file(ProjectSettings.globalize_path(path))
			if image != null and not image.is_empty():
				image.generate_mipmaps()
				_textures[path] = ImageTexture.create_from_image(image)
	return _textures[path]
