extends SceneTree
## Рисует текстуру каменной кладки для подпорных стен террас:
##   Godot_Console.exe --headless --path . --script res://tools/make_wall.gd
## Светлые тёсаные блоки известняка рядами, со швами; картинка повторяется без шва
## по обеим осям. Пишет assets/terrain/wall.png (после — выполнить --import).

const W := 192
const H := 64
const COURSE := 8
const STONE := Color(0.95, 0.90, 0.78)
const SEAM := Color(0.56, 0.49, 0.38)


func _init() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2883
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	for row in H / COURSE:
		# Ширины блоков ряда в сумме дают ширину картинки; ряды сдвинуты вразбежку.
		var x := 0
		var shift := rng.randi_range(0, 9)
		while x < W:
			var width := mini(rng.randi_range(11, 22), W - x)
			if W - x - width < 8:
				width = W - x
			var tone := rng.randf_range(-0.07, 0.05)
			var warm := rng.randf_range(-0.02, 0.03)
			for px in width:
				for py in COURSE:
					var color := Color(STONE.r + tone + warm, STONE.g + tone, STONE.b + tone - warm)
					# Верх блока светлее, низ темнее — блок выглядит выпуклым.
					color = color.lightened(0.06) if py == 0 else color
					color = color.darkened(0.07) if py == COURSE - 2 else color
					var grain := rng.randf_range(-0.025, 0.025)
					color = Color(color.r + grain, color.g + grain, color.b + grain)
					if py == COURSE - 1 or px == 0:
						color = SEAM.lerp(color, 0.25)
					img.set_pixel((x + px + shift) % W, row * COURSE + py, color)
			x += width
	var err := img.save_png("res://assets/terrain/wall.png")
	print("wall.png: ", "записан" if err == OK else "ОШИБКА %d" % err)
	quit(0 if err == OK else 1)
