extends RefCounted
## Работа с фотографиями гор (ERETZ Mountain Engine): опись снимков и превращение куска
## снимка в материал. Оригиналы только читаются. Всё здесь — расчёт без экрана, его
## вызывают tools/prepare_mountains.gd и проверки.
##
## Что из чего получается:
##  - цвет камня — сам кусок снимка, с которого снята неравномерность освещения
##    (плавная, крупная: границы пород и слоёв она не трогает) и сшиты края;
##  - высота мелкого рельефа — оценка по яркости (тёмные трещины — ниже), наклон —
##    по высоте, шероховатость, затенение впадин, пыль, влага, трещины — тоже оценки.
## По одной фотографии настоящий рельеф не измерить: всё, кроме цвета, помечается
## estimated.


# --- Опись ---

## Сведения о файле JPEG: есть ли EXIF и как повёрнут кадр (1 — как есть).
static func jpeg_info(path: String) -> Dictionary:
	var out := {"exif": false, "orientation": 1}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return out
	var data := file.get_buffer(mini(file.get_length(), 262144))
	file.close()
	if data.size() < 4 or data[0] != 0xFF or data[1] != 0xD8:
		return out
	var at := 2
	while at + 4 <= data.size() and data[at] == 0xFF:
		var marker := data[at + 1]
		var size := data[at + 2] << 8 | data[at + 3]
		if marker == 0xDA:
			break
		if marker == 0xE1 and at + 10 <= data.size() and data.slice(at + 4, at + 8).get_string_from_ascii() == "Exif":
			out["exif"] = true
			var tiff := at + 10
			if tiff + 8 <= data.size():
				var little := data[tiff] == 0x49
				var ifd := tiff + _u32(data, tiff + 4, little)
				if ifd + 2 <= data.size():
					for i in _u16(data, ifd, little):
						var entry := ifd + 2 + i * 12
						if entry + 12 > data.size():
							break
						if _u16(data, entry, little) == 0x0112:
							out["orientation"] = _u16(data, entry + 8, little)
		at += 2 + size
	return out


static func _u16(d: PackedByteArray, at: int, little: bool) -> int:
	return d[at] | d[at + 1] << 8 if little else d[at] << 8 | d[at + 1]


static func _u32(d: PackedByteArray, at: int, little: bool) -> int:
	return d[at] | d[at + 1] << 8 | d[at + 2] << 16 | d[at + 3] << 24 if little else d[at] << 24 | d[at + 1] << 16 | d[at + 2] << 8 | d[at + 3]


## Отпечаток вида снимка: 64 разряда — где яркость растёт слева направо на сетке 9×8.
## Похожие снимки дают близкие отпечатки (мало различающихся разрядов).
static func look_hash(img: Image) -> int:
	var small := img.duplicate()
	small.convert(Image.FORMAT_L8)
	small.resize(9, 8, Image.INTERPOLATE_LANCZOS)
	var bits := 0
	for y in 8:
		for x in 8:
			if small.get_pixel(x, y).r < small.get_pixel(x + 1, y).r:
				bits |= 1 << (y * 8 + x)
	return bits


## Сколько разрядов различается у двух отпечатков.
static func hash_distance(a: int, b: int) -> int:
	var x := a ^ b
	var n := 0
	for i in 64:
		n += (x >> i) & 1
	return n


# --- Выбор образца ---

## Что на точке снимка не годится в материал: небо, зелень, глубокая тень.
static func unfit(c: Color, shade_below: float) -> bool:
	if c.b > c.r + 0.04 and c.b > 0.35:
		return true
	if c.g > c.r * 0.95 and c.b < c.g * 0.80:
		return true
	return c.get_luminance() < shade_below


## Лучшее окно со стороной crop внутри области rect: без неба, зелени и теней, с ровным
## освещением. Возвращает {"rect": Rect2i, "unfit": доля негодных точек}.
static func pick_window(img: Image, rect: Rect2i, crop: int) -> Dictionary:
	rect = rect.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	crop = mini(crop, mini(rect.size.x, rect.size.y))
	var k := 8
	var small := img.get_region(rect)
	small.convert(Image.FORMAT_RGB8)
	var sw := maxi(rect.size.x / k, 1)
	var sh := maxi(rect.size.y / k, 1)
	small.resize(sw, sh, Image.INTERPOLATE_BILINEAR)
	var lum := PackedFloat32Array()
	lum.resize(sw * sh)
	var sorted := []
	for y in sh:
		for x in sw:
			lum[y * sw + x] = small.get_pixel(x, y).get_luminance()
			sorted.append(lum[y * sw + x])
	sorted.sort()
	var shade: float = sorted[sorted.size() / 2] * 0.5
	# Суммы по прямоугольникам: негодные точки и яркость.
	var bad := PackedFloat32Array()
	var sum := PackedFloat32Array()
	bad.resize((sw + 1) * (sh + 1))
	sum.resize((sw + 1) * (sh + 1))
	for y in sh:
		for x in sw:
			var i := (y + 1) * (sw + 1) + x + 1
			var is_bad := 1.0 if unfit(small.get_pixel(x, y), shade) else 0.0
			bad[i] = is_bad + bad[i - 1] + bad[i - sw - 1] - bad[i - sw - 2]
			sum[i] = lum[y * sw + x] + sum[i - 1] + sum[i - sw - 1] - sum[i - sw - 2]
	var c := maxi(crop / k, 1)
	var best := Vector2i.ZERO
	var best_score := INF
	var best_bad := 1.0
	for y in range(0, sh - c + 1):
		for x in range(0, sw - c + 1):
			var area := float(c * c)
			var share := _box(bad, sw, x, y, c, c) / area
			var half := c / 2
			var left := _box(sum, sw, x, y, half, c)
			var right := _box(sum, sw, x + half, y, half, c)
			var top := _box(sum, sw, x, y, c, half)
			var bottom := _box(sum, sw, x, y + half, c, half)
			var tilt := (absf(left - right) + absf(top - bottom)) / (area * 0.5)
			var score := share * 10.0 + tilt
			if score < best_score:
				best_score = score
				best = Vector2i(x, y)
				best_bad = share
	var at := rect.position + best * k
	at.x = mini(at.x, rect.end.x - crop)
	at.y = mini(at.y, rect.end.y - crop)
	return {"rect": Rect2i(at, Vector2i(crop, crop)), "unfit": best_bad}


static func _box(s: PackedFloat32Array, sw: int, x: int, y: int, w: int, h: int) -> float:
	var row := sw + 1
	return s[(y + h) * row + x + w] - s[y * row + x + w] - s[(y + h) * row + x] + s[y * row + x]


# --- Поля чисел ---

## Яркость картинки числами 0…1.
static func luminance(img: Image) -> PackedFloat32Array:
	var src := img.duplicate()
	src.convert(Image.FORMAT_RGB8)
	var data: PackedByteArray = src.get_data()
	var n: int = src.get_width() * src.get_height()
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		out[i] = (data[i * 3] * 0.2126 + data[i * 3 + 1] * 0.7152 + data[i * 3 + 2] * 0.0722) / 255.0
	return out


## Размытие поля n×n: halvings раз уменьшить вдвое и растянуть обратно. wrap — поле
## повторяется плиткой (края сходятся).
static func blur(field: PackedFloat32Array, n: int, halvings: int, wrap: bool) -> PackedFloat32Array:
	var img := Image.create_from_data(n, n, false, Image.FORMAT_RF, field.to_byte_array())
	var work := img
	var side := n
	if wrap:
		# Плитка 2×2 со сдвигом на полплитки: середина окружена своими же краями.
		side = n * 2
		work = Image.create(side, side, false, Image.FORMAT_RF)
		for j in 2:
			for i in 2:
				work.blit_rect(img, Rect2i(0, 0, n, n), Vector2i(i * n, j * n))
	for i in halvings:
		work.shrink_x2()
	work.resize(side, side, Image.INTERPOLATE_CUBIC)
	if wrap:
		# Берём середину плитки 2×2 и сдвигаем обратно на полплитки.
		var mid := work.get_region(Rect2i(n / 2, n / 2, n, n))
		work = Image.create(n, n, false, Image.FORMAT_RF)
		var h := n / 2
		work.blit_rect(mid, Rect2i(h, h, h, h), Vector2i(0, 0))
		work.blit_rect(mid, Rect2i(0, h, h, h), Vector2i(h, 0))
		work.blit_rect(mid, Rect2i(h, 0, h, h), Vector2i(0, h))
		work.blit_rect(mid, Rect2i(0, 0, h, h), Vector2i(h, h))
	return work.get_data().to_float32_array()


# --- Материал ---

## Снять неравномерность освещения: яркость делится на свою же очень размытую копию.
## Цветовой тон и мелкие границы остаются. strength — насколько (0…1). Возвращает
## {"image", "gain_min", "gain_max", "shade": доля точек в глубокой тени}.
static func delight(img: Image, strength: float) -> Dictionary:
	var src := img.duplicate()
	src.convert(Image.FORMAT_RGB8)
	var n: int = src.get_width()
	var lum := luminance(src)
	var soft := blur(lum, n, 7, false)
	var mean := 0.0
	var sorted := Array(lum)
	for v: float in lum:
		mean += v
	mean /= lum.size()
	sorted.sort()
	var dark: float = sorted[sorted.size() / 2] * 0.45
	var data: PackedByteArray = src.get_data()
	var lo := 10.0
	var hi := 0.0
	var shade := 0
	for i in n * n:
		var gain := clampf(lerpf(1.0, mean / maxf(soft[i], 0.02), strength), 0.70, 1.45)
		lo = minf(lo, gain)
		hi = maxf(hi, gain)
		shade += 1 if lum[i] < dark else 0
		data[i * 3] = mini(int(data[i * 3] * gain), 255)
		data[i * 3 + 1] = mini(int(data[i * 3 + 1] * gain), 255)
		data[i * 3 + 2] = mini(int(data[i * 3 + 2] * gain), 255)
	return {"image": Image.create_from_data(n, n, false, Image.FORMAT_RGB8, data), "gain_min": lo, "gain_max": hi, "shade": float(shade) / (n * n)}


## Сшить края: сначала по горизонтали, потом по вертикали. Картинка смешивается со
## своей копией, сдвинутой на полплитки: у копии шов посередине, там берётся оригинал,
## а у краёв — копия, которая через край непрерывна. Поворотов нет — слои породы
## остаются слоями. Граница смешения рваная, размах рисунка сохраняется.
static func seamless(img: Image) -> Image:
	var out := img.duplicate()
	out.convert(Image.FORMAT_RGB8)
	var n: int = out.get_width()
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.seed = 311
	noise.frequency = 6.0 / n
	var wob: PackedByteArray = noise.get_image(n, n).get_data()
	for pass_i in 2:
		var along_x := pass_i == 0
		var shifted := Image.create(n, n, false, Image.FORMAT_RGB8)
		var h := n / 2
		if along_x:
			shifted.blit_rect(out, Rect2i(h, 0, h, n), Vector2i(0, 0))
			shifted.blit_rect(out, Rect2i(0, 0, h, n), Vector2i(h, 0))
		else:
			shifted.blit_rect(out, Rect2i(0, h, n, h), Vector2i(0, 0))
			shifted.blit_rect(out, Rect2i(0, 0, n, h), Vector2i(0, h))
		var a: PackedByteArray = out.get_data()
		var b: PackedByteArray = shifted.get_data()
		var mean := [0.0, 0.0, 0.0]
		for i in range(0, n * n, 7):
			for ch in 3:
				mean[ch] += a[i * 3 + ch]
		for ch in 3:
			mean[ch] /= ceilf(n * n / 7.0)
		for y in n:
			for x in n:
				var i := y * n + x
				var d := float(mini(x, n - 1 - x) if along_x else mini(y, n - 1 - y)) / h
				var w := 1.0 - smoothstep(0.10, 0.44, d + (wob[i] / 255.0 - 0.5) * 0.16)
				if w <= 0.0:
					continue
				var keep := 1.0 / sqrt((1.0 - w) * (1.0 - w) + w * w)
				for ch in 3:
					var m: float = mean[ch]
					a[i * 3 + ch] = clampi(int(m + ((a[i * 3 + ch] - m) * (1.0 - w) + (b[i * 3 + ch] - m) * w) * keep), 0, 255)
		out = Image.create_from_data(n, n, false, Image.FORMAT_RGB8, a)
	return out


## Насколько виден шов: скачок между последним и первым столбцом (и строкой) против
## обычного скачка между соседними. Около 1 — шва нет.
static func seam_error(img: Image) -> float:
	var lum := luminance(img)
	var n: int = img.get_width()
	var edge := 0.0
	var inner := 0.0
	for i in n:
		edge += absf(lum[i * n] - lum[i * n + n - 1]) + absf(lum[i] - lum[(n - 1) * n + i])
		inner += absf(lum[i * n + n / 3] - lum[i * n + n / 3 + 1]) + absf(lum[(n / 3) * n + i] - lum[(n / 3 + 1) * n + i])
	return edge / maxf(inner, 0.0001)


## Карты мелкого рельефа по цвету (оценка): {"height", "normal", "roughness", "ao",
## "dust", "wetness", "fracture"} — картинки n×n. rough — шероховатость материала.
static func surface_maps(albedo: Image, rough: float) -> Dictionary:
	var n: int = albedo.get_width()
	var lum := luminance(albedo)
	var wide := blur(lum, n, 6, true)
	var deviation := 0.0
	for i in range(0, n * n, 5):
		deviation += (lum[i] - wide[i]) * (lum[i] - wide[i])
	deviation = maxf(sqrt(deviation / ceilf(n * n / 5.0)), 0.004)
	var height := PackedFloat32Array()
	height.resize(n * n)
	for i in n * n:
		height[i] = clampf(0.5 + (lum[i] - wide[i]) / (deviation * 5.0), 0.0, 1.0)
	var near := blur(height, n, 3, true)
	var around := blur(height, n, 5, true)
	var h8 := PackedByteArray()
	var nrm := PackedByteArray()
	var r8 := PackedByteArray()
	var ao8 := PackedByteArray()
	var dust8 := PackedByteArray()
	var wet8 := PackedByteArray()
	var crack8 := PackedByteArray()
	for buf: PackedByteArray in [h8, r8, ao8, dust8, wet8, crack8]:
		buf.resize(n * n)
	nrm.resize(n * n * 3)
	# Высота рельефа — около 1,2 % стороны плитки.
	var depth := 0.012 * n
	for y in n:
		var up := ((y + n - 1) % n) * n
		var down := ((y + 1) % n) * n
		for x in n:
			var i := y * n + x
			var left := (x + n - 1) % n
			var right := (x + 1) % n
			var su := (height[y * n + right] - height[y * n + left]) * 0.5 * depth
			var sv := (height[down + x] - height[up + x]) * 0.5 * depth
			var len := sqrt(su * su + sv * sv + 1.0)
			# Наклон записан как принято в движке: красный — вправо, зелёный — вверх
			# по картинке, синий — от поверхности.
			nrm[i * 3] = clampi(int((-su / len * 0.5 + 0.5) * 255.0), 0, 255)
			nrm[i * 3 + 1] = clampi(int((sv / len * 0.5 + 0.5) * 255.0), 0, 255)
			nrm[i * 3 + 2] = clampi(int((1.0 / len * 0.5 + 0.5) * 255.0), 0, 255)
			var pit := around[i] - height[i]
			h8[i] = int(height[i] * 255.0)
			r8[i] = int(clampf(rough + 0.10 * (0.5 - height[i]), 0.0, 1.0) * 255.0)
			ao8[i] = int(clampf(1.0 - 2.4 * maxf(pit, 0.0), 0.35, 1.0) * 255.0)
			dust8[i] = int(smoothstep(0.0, 0.14, pit) * 255.0)
			wet8[i] = int(clampf(0.55 + 2.0 * pit, 0.0, 1.0) * 255.0)
			crack8[i] = int(smoothstep(0.05, 0.16, near[i] - height[i]) * 255.0)
	return {
		"height": Image.create_from_data(n, n, false, Image.FORMAT_L8, h8),
		"normal": Image.create_from_data(n, n, false, Image.FORMAT_RGB8, nrm),
		"roughness": Image.create_from_data(n, n, false, Image.FORMAT_L8, r8),
		"ao": Image.create_from_data(n, n, false, Image.FORMAT_L8, ao8),
		"dust": Image.create_from_data(n, n, false, Image.FORMAT_L8, dust8),
		"wetness": Image.create_from_data(n, n, false, Image.FORMAT_L8, wet8),
		"fracture": Image.create_from_data(n, n, false, Image.FORMAT_L8, crack8),
	}


## Упаковать карты для шейдера: a — цвет и высота, b — наклон, шероховатость и
## затенение, c — пыль, влага, трещины (сторона mask_size).
static func packs(albedo: Image, maps: Dictionary, mask_size: int) -> Dictionary:
	var n: int = albedo.get_width()
	var col: PackedByteArray = albedo.get_data()
	var h: PackedByteArray = maps["height"].get_data()
	var nr: PackedByteArray = maps["normal"].get_data()
	var r: PackedByteArray = maps["roughness"].get_data()
	var ao: PackedByteArray = maps["ao"].get_data()
	var a := PackedByteArray()
	var b := PackedByteArray()
	a.resize(n * n * 4)
	b.resize(n * n * 4)
	for i in n * n:
		a[i * 4] = col[i * 3]
		a[i * 4 + 1] = col[i * 3 + 1]
		a[i * 4 + 2] = col[i * 3 + 2]
		a[i * 4 + 3] = h[i]
		b[i * 4] = nr[i * 3]
		b[i * 4 + 1] = nr[i * 3 + 1]
		b[i * 4 + 2] = r[i]
		b[i * 4 + 3] = ao[i]
	var small := []
	for key: String in ["dust", "wetness", "fracture"]:
		var m: Image = maps[key].duplicate()
		m.resize(mask_size, mask_size, Image.INTERPOLATE_BILINEAR)
		small.append(m.get_data())
	var c := PackedByteArray()
	c.resize(mask_size * mask_size * 3)
	for i in mask_size * mask_size:
		c[i * 3] = small[0][i]
		c[i * 3 + 1] = small[1][i]
		c[i * 3 + 2] = small[2][i]
	return {"a": Image.create_from_data(n, n, false, Image.FORMAT_RGBA8, a), "b": Image.create_from_data(n, n, false, Image.FORMAT_RGBA8, b),
		"c": Image.create_from_data(mask_size, mask_size, false, Image.FORMAT_RGB8, c)}


## Средний цвет картинки.
static func mean_color(img: Image) -> Color:
	var one := img.duplicate()
	one.convert(Image.FORMAT_RGB8)
	while one.get_width() > 1:
		one.shrink_x2()
	return one.get_pixel(0, 0)


## Целый материал из снимка: вырезать окно, растянуть до size, выровнять свет, сшить
## края, вывести карты. Возвращает {"albedo", "maps", "packs", "info"}.
static func make_material(photo: Image, window: Rect2i, size: int, mask_size: int, rough: float, layered: bool) -> Dictionary:
	var piece := photo.get_region(window)
	piece.convert(Image.FORMAT_RGB8)
	piece.resize(size, size, Image.INTERPOLATE_LANCZOS)
	var lit := delight(piece, 0.6 if layered else 0.85)
	var albedo := seamless(lit["image"])
	var maps := surface_maps(albedo, rough)
	var info := {"gain_min": lit["gain_min"], "gain_max": lit["gain_max"], "shade_share": lit["shade"],
		"seam_error": seam_error(albedo), "mean_color": mean_color(albedo).to_html(false)}
	return {"albedo": albedo, "maps": maps, "packs": packs(albedo, maps, mask_size), "info": info}
