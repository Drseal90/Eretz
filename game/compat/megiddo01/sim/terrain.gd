extends RefCounted
## Типы клеток карты (ТЗ, раздел C1).
## Числа записываются в сохранения и файлы карт: порядок не менять, новые добавлять в конец.

enum { PLAIN, FERTILE, PASTURE, ROCK, FOREST, SCRUB, SAND, WATER, WADI, SPRING, SEA, COUNT }

## Решение руководителя 2026-12-06: на карте два вида земли — зелёная трава
## (плодородная: фермы и выпас) и желтоватая земля; кустарника нет. Поэтому старые
## типы «пастбище» и «кустарник» остались только для прежних карт и сохранений:
## пастбище считается той же зелёной землёй, кустарник — той же равниной.
##
## key   — ключ перевода названия
## build — можно ставить постройки
## road  — можно вести дорогу
## color — цвет заглушки до появления настоящих тайлов
const INFO := {
	PLAIN: {"key": "TERRAIN_PLAIN", "build": true, "road": true, "color": Color(0.69, 0.66, 0.44)},
	FERTILE: {"key": "TERRAIN_FERTILE", "build": true, "road": true, "color": Color(0.50, 0.62, 0.30)},
	PASTURE: {"key": "TERRAIN_FERTILE", "build": true, "road": true, "color": Color(0.62, 0.68, 0.40)},
	ROCK: {"key": "TERRAIN_ROCK", "build": false, "road": false, "color": Color(0.62, 0.60, 0.56)},
	FOREST: {"key": "TERRAIN_FOREST", "build": false, "road": false, "color": Color(0.36, 0.50, 0.28)},
	SCRUB: {"key": "TERRAIN_PLAIN", "build": true, "road": true, "color": Color(0.58, 0.60, 0.38)},
	SAND: {"key": "TERRAIN_SAND", "build": true, "road": true, "color": Color(0.84, 0.76, 0.54)},
	WATER: {"key": "TERRAIN_WATER", "build": false, "road": false, "color": Color(0.30, 0.52, 0.70)},
	WADI: {"key": "TERRAIN_WADI", "build": false, "road": true, "color": Color(0.78, 0.74, 0.62)},
	SPRING: {"key": "TERRAIN_SPRING", "build": false, "road": false, "color": Color(0.69, 0.66, 0.44)},
	SEA: {"key": "TERRAIN_SEA", "build": false, "road": false, "color": Color(0.20, 0.40, 0.62)},
}

## Типы, которых на новых картах нет (в редакторе не показываются).
const RETIRED := [PASTURE, SCRUB]


static func is_valid(t: int) -> bool:
	return t >= 0 and t < COUNT


## Зелёная (плодородная) земля: на ней полный урожай полей и полный выпас.
static func is_green(t: int) -> bool:
	return t == FERTILE or t == PASTURE


static func can_build(t: int) -> bool:
	return INFO[t]["build"]


static func can_road(t: int) -> bool:
	return INFO[t]["road"]


static func color(t: int) -> Color:
	return INFO[t]["color"]


static func name_key(t: int) -> String:
	return INFO[t]["key"]
