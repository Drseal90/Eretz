extends SceneTree
## Готовит ресурсы гор (ERETZ Mountain Engine) из фотографий руководителя.
## Запуск:
##   Godot_Console.exe --headless --path . --script res://tools/prepare_mountains.gd
## Ключи после «--»: --only=<catalog|materials>, --material=<имя> (один материал).
##
## Оригиналы в assets/mountains/ только читаются. Всё созданное кладётся в
## assets/generated/mountain/:
##   catalog.json            опись снимков: хеш, размеры, EXIF, дубликаты, классификация;
##   previews/               уменьшенные копии снимков;
##   <материал>_<карта>.png  цвет, наклон, шероховатость, затенение, высота, пыль, влага,
##                           трещины и три упакованных картинки для шейдера;
##   <материал>_3x3.jpg      материал плиткой 3×3 при ровном свете — видно, нет ли шва;
##   materials.json          паспорт библиотеки: откуда взят материал и что с ним делали.
## Импорт движка этим папкам не нужен (в них лежит .gdignore): картинки читаются прямо.

const Photo = preload("res://tools/mountain_photo.gd")
const Assets = preload("res://view/mountain_assets.gd")

const MANIFEST := "res://ERETZ Mountain Engine v1.0/ERETZ_Mountain_Reference_Manifest.json"
const PREVIEW := 320
## Отпечатки вида различаются не больше чем на столько разрядов — возможный повтор.
const LOOK_NEAR := 6

## Чего нет в каталоге ChatGPT (он видел 20 снимков, в папке их больше): описание по
## просмотру. Ключ — хвост имени файла после «photo_2026-12-12_11-48-».
const EXTRA := {
	"50 (5)": {"role": "overhang_valley", "ru": "Красный скальный навес над долиной, ниши и карнизы; деревянные перила и настил — исключить", "modern": true},
	"50 (6)": {"role": "coast_bay", "ru": "Берег залива: бирюзовое мелководье, галечный пляж, горы над берегом; современная застройка и посадки — исключить", "modern": true},
	"50 (7)": {"role": "gravel_shore", "ru": "Галечная коса у воды, дальний хребет в низком свете; постройки на горизонте — исключить", "modern": true},
	"50 (8)": {"role": "pale_mesa", "ru": "Светлая слоистая столовая гора над равниной с кустами; снято на ходу, кадр смазан", "modern": false},
	"50 (9)": {"role": "pale_hills", "ru": "Пологие светлые холмы; снято через стекло — блики, на вершине мачта, по склону дорога — исключить", "modern": true},
	"50": {"role": "colored_sandstone", "ru": "Разноцветный песчаник вблизи: светлые, розовые и лиловые слои, ниши; половина кадра в тени", "modern": false},
	"51 (2)": {"role": "sandstone_surface", "ru": "Поверхность песчаника вблизи, тёмные вкрапления; в кадре обувь — исключить", "modern": true},
	"51 (3)": {"role": "sandstone_surface", "ru": "Та же поверхность, другой кадр; в кадре обувь — исключить", "modern": true},
	"51": {"role": "pale_slope_outcrops", "ru": "Светлый склон с выходами скал и редкой травой; снято на ходу", "modern": false},
}
## Современные вещи на снимках каталога (из его же описаний) и дорога на REF-06.
const MODERN := {"REF-06": "асфальт на переднем плане", "REF-13": "поручень", "REF-14": "лестница", "REF-18": "металлические конструкции"}
## Семейства форм (F01–F07) — какие снимки к каким относятся.
const FAMILIES := {
	"F01": ["REF-03", "REF-04"], "F02": ["REF-07", "REF-08"], "F03": ["REF-06", "REF-10", "REF-15"],
	"F04": ["REF-11", "REF-19"], "F05": ["REF-09", "REF-12", "REF-13", "REF-17", "REF-18"],
	"F06": ["REF-01", "REF-02", "REF-04", "REF-08", "REF-14", "REF-15"], "F07": ["REF-05", "REF-06", "REF-14", "REF-19"],
}


func _init() -> void:
	var only := ""
	var one := ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.trim_prefix("--only=")
		elif arg.begins_with("--material="):
			one = arg.trim_prefix("--material=")
	var out := ProjectSettings.globalize_path(Assets.DIR)
	DirAccess.make_dir_recursive_absolute(out.path_join("previews"))
	for dir: String in [out, ProjectSettings.globalize_path(Assets.PHOTOS)]:
		if DirAccess.dir_exists_absolute(dir) and not FileAccess.file_exists(dir.path_join(".gdignore")):
			FileAccess.open(dir.path_join(".gdignore"), FileAccess.WRITE).close()
	var ok := true
	if only == "" or only == "catalog":
		ok = _catalog(out) and ok
	if only == "" or only == "materials":
		ok = _materials(out, one) and ok
	quit(0 if ok else 1)


func _photos() -> PackedStringArray:
	var names := PackedStringArray()
	for name: String in DirAccess.get_files_at(ProjectSettings.globalize_path(Assets.PHOTOS)):
		if name.get_extension().to_lower() in ["jpg", "jpeg", "png", "webp"]:
			names.append(name)
	names.sort()
	return names


func _catalog(out: String) -> bool:
	var manifest := {}
	var json := JSON.new()
	if FileAccess.file_exists(MANIFEST) and json.parse(FileAccess.get_file_as_string(MANIFEST)) == OK:
		for rec: Dictionary in json.data.get("records", []):
			manifest[rec["filename"].get_basename()] = rec
	var names := _photos()
	if names.is_empty():
		print("ГОРЫ: в %s нет фотографий" % Assets.PHOTOS)
		return false
	var records := []
	var by_hash := {}
	var looks := []
	var next_id := manifest.size() + 1
	for name in names:
		var path := ProjectSettings.globalize_path(Assets.PHOTOS.path_join(name))
		var img := Image.load_from_file(path)
		if img == null:
			print("  %s: не читается" % name)
			continue
		var sha := FileAccess.get_sha256(path)
		var meta := Photo.jpeg_info(path)
		var stem := name.get_basename()
		var known: Dictionary = manifest.get(stem, {})
		var rec := {
			"file": name, "sha256": sha, "bytes": FileAccess.get_file_as_bytes(path).size(),
			"width_px": img.get_width(), "height_px": img.get_height(),
			"exif_present": meta["exif"], "orientation": meta["orientation"],
			"source": "user_supplied_photo", "license": "снимки руководителя проекта; для ERETZ",
			"location": "Эйлат и Негев — со слов руководителя; точное место кадра не установлено",
			"location_verified": false, "geology_verified": false, "confidence": "low",
			"transform_history": ["оригинал не менялся"], "duplicate_of": null, "look_alike": [],
		}
		if not known.is_empty():
			rec["id"] = known["id"]
			rec["role"] = known["role"]
			rec["observations_ru"] = known["observations_ru"]
			rec["described_by"] = "каталог ChatGPT (ERETZ_Mountain_Reference_Manifest.json)"
			# В каталоге хеши файлов WebP, здесь лежат JPEG: байты другие, сопоставлено по имени.
			rec["manifest_sha256_match"] = known["sha256"] == sha
			rec["matched_by"] = "sha256" if known["sha256"] == sha else "имя файла"
		else:
			var extra: Dictionary = EXTRA.get(stem.trim_prefix("photo_2026-12-12_11-48-"), {})
			rec["id"] = "REF-%02d" % next_id
			next_id += 1
			rec["role"] = extra.get("role", "unclassified")
			rec["observations_ru"] = extra.get("ru", "не описан")
			rec["described_by"] = "Claude по просмотру снимка; в каталоге ChatGPT его нет"
			rec["matched_by"] = "нет в каталоге"
			if extra.get("modern", false):
				rec["modern_infrastructure"] = "есть — см. описание"
		if MODERN.has(rec["id"]):
			rec["modern_infrastructure"] = MODERN[rec["id"]]
		rec["exclude_from_historical"] = rec.has("modern_infrastructure")
		var families := []
		for family: String in FAMILIES:
			if rec["id"] in FAMILIES[family]:
				families.append(family)
		rec["families"] = families
		# Точные дубликаты — по хешу; возможные повторы — по отпечатку вида.
		if by_hash.has(sha):
			rec["duplicate_of"] = by_hash[sha]
		else:
			by_hash[sha] = rec["id"]
		var look := Photo.look_hash(img)
		for other: Array in looks:
			if rec["duplicate_of"] == null and Photo.hash_distance(look, other[1]) <= LOOK_NEAR:
				rec["look_alike"].append(other[0])
		if rec["duplicate_of"] == null:
			looks.append([rec["id"], look])
		var small := img.duplicate()
		small.convert(Image.FORMAT_RGB8)
		var k := float(PREVIEW) / maxi(img.get_width(), img.get_height())
		small.resize(maxi(int(img.get_width() * k), 1), maxi(int(img.get_height() * k), 1), Image.INTERPOLATE_LANCZOS)
		rec["preview"] = "previews/%s.jpg" % rec["id"]
		small.save_jpg(out.path_join(rec["preview"]), 0.85)
		records.append(rec)
	var uses := {}
	for m: Dictionary in Assets.MATERIALS:
		if not uses.has(m["photo"]):
			uses[m["photo"]] = []
		uses[m["photo"]].append({"material": m["name"], "search_rect": m["rect"], "crop_px": m["crop"]})
	var unique := 0
	var dupes := 0
	for rec: Dictionary in records:
		rec["material_regions"] = uses.get(rec["file"].get_basename(), [])
		unique += 1 if rec["duplicate_of"] == null else 0
		dupes += 0 if rec["duplicate_of"] == null else 1
	var catalog := {
		"schema_version": 1, "dataset": "ERETZ Mountain Reference Pack A — опись на месте",
		"photos_dir": Assets.PHOTOS, "file_count": records.size(), "unique_sha256_count": unique,
		"manifest_records": manifest.size(),
		"note": "Опись фактических файлов. Места съёмки и состав пород не установлены; снимки — образцы видимых форм и цвета, а не измерения рельефа.",
		"records": records,
	}
	var file := FileAccess.open(out.path_join(Assets.CATALOG), FileAccess.WRITE)
	file.store_string(JSON.stringify(catalog, "  ", false))
	file.close()
	print("ГОРЫ: опись — снимков %d, разных %d, точных дубликатов %d, в каталоге ChatGPT было %d" % [records.size(), unique, dupes, manifest.size()])
	for rec: Dictionary in records:
		var notes := []
		if rec["duplicate_of"] != null:
			notes.append("дубликат %s" % rec["duplicate_of"])
		if not rec["look_alike"].is_empty():
			notes.append("похож на %s" % ", ".join(rec["look_alike"]))
		if rec["exclude_from_historical"]:
			notes.append("есть современное")
		print("  %s  %s  %d×%d  %s%s" % [rec["id"], rec["file"], rec["width_px"], rec["height_px"], rec["role"], ("  [" + "; ".join(notes) + "]") if not notes.is_empty() else ""])
	return true


func _materials(out: String, one: String) -> bool:
	var passport: Dictionary = Assets.library()
	var list: Dictionary = passport.get("materials", {})
	var ok := true
	var started := Time.get_ticks_msec()
	for m: Dictionary in Assets.MATERIALS:
		if one != "" and m["name"] != one:
			continue
		var src := ""
		for ext: String in ["jpg", "jpeg", "png", "webp"]:
			var path := ProjectSettings.globalize_path(Assets.PHOTOS.path_join(m["photo"] + "." + ext))
			if FileAccess.file_exists(path):
				src = path
		var photo: Image = Image.load_from_file(src) if src != "" else null
		if photo == null:
			print("  %s: нет снимка %s" % [m["name"], m["photo"]])
			ok = false
			continue
		photo.convert(Image.FORMAT_RGB8)
		var r: Array = m["rect"]
		var picked: Dictionary = Photo.pick_window(photo, Rect2i(r[0], r[1], r[2], r[3]), m["crop"])
		var window: Rect2i = picked["rect"]
		var made: Dictionary = Photo.make_material(photo, window, Assets.SIZE, Assets.MASK_SIZE, m["rough"], m["layered"])
		var base := out.path_join(m["name"])
		made["albedo"].save_png(base + "_albedo.png")
		for key: String in made["maps"]:
			made["maps"][key].save_png("%s_%s.png" % [base, key])
		made["packs"]["a"].save_png(base + "_pack_a.png")
		made["packs"]["b"].save_png(base + "_pack_b.png")
		made["packs"]["c"].save_png(base + "_pack_c.png")
		# Плиткой 3×3 при ровном свете — видно, нет ли шва и повторов.
		var tile: Image = made["albedo"].duplicate()
		tile.resize(256, 256, Image.INTERPOLATE_LANCZOS)
		var sheet := Image.create(768, 768, false, Image.FORMAT_RGB8)
		for j in 3:
			for i in 3:
				sheet.blit_rect(tile, Rect2i(0, 0, 256, 256), Vector2i(i * 256, j * 256))
		sheet.save_jpg(base + "_3x3.jpg", 0.9)
		var info: Dictionary = made["info"]
		list[m["name"]] = {
			"visual_class_only": true, "source_ref": m["ref"], "source_file": src.get_file(),
			"source_sha256": FileAccess.get_sha256(src),
			"search_rect_px": r, "window_px": [window.position.x, window.position.y, window.size.x, window.size.y],
			"unfit_share_in_window": snappedf(picked["unfit"], 0.001),
			"native_px": window.size.x, "exported_px": Assets.SIZE,
			"upsampled": window.size.x < Assets.SIZE,
			"transform_history": [
				"вырезано окно %d×%d из снимка" % [window.size.x, window.size.y],
				"растянуто до %d×%d (подробностей от этого не прибавилось)" % [Assets.SIZE, Assets.SIZE],
				"снята плавная неравномерность освещения (усиление %.2f…%.2f)" % [info["gain_min"], info["gain_max"]],
				"края сшиты смешением со сдвинутой копией, без поворотов",
			],
			"shade_share": snappedf(info["shade_share"], 0.001), "seam_error": snappedf(info["seam_error"], 0.01),
			"mean_color_srgb": "#" + info["mean_color"],
			"maps": {"albedo": "sRGB, из снимка", "normal": "linear, estimated", "roughness": "linear, estimated", "ao": "linear, estimated",
				"height": "linear, 8 разрядов, estimated", "dust": "linear, estimated", "wetness": "linear, estimated", "fracture": "linear, estimated"},
			"metallic": 0, "tile_cells": m["tile"], "layered": m["layered"],
		}
		print("  %s: %s окно %s, негодных точек %.1f%%, тени %.1f%%, шов %.2f, цвет #%s" % [m["name"], m["ref"], window, picked["unfit"] * 100.0, info["shade_share"] * 100.0, info["seam_error"], info["mean_color"]])
	passport = {"schema_version": 1, "size_px": Assets.SIZE, "mask_size_px": Assets.MASK_SIZE,
		"note": "Материалы — классы вида, а не определение породы. Всё, кроме цвета, выведено из одного снимка расчётом (estimated).",
		"normal_convention": "красный — вправо, зелёный — вверх по картинке (как в Godot), синий — от поверхности",
		"materials": list}
	var file := FileAccess.open(out.path_join(Assets.LIBRARY), FileAccess.WRITE)
	file.store_string(JSON.stringify(passport, "  ", false))
	file.close()
	Assets.forget()
	var checked: Dictionary = Assets.check()
	print("ГОРЫ: материалы — готово %d из %d за %.0f с%s" % [checked["materials"], Assets.MATERIALS.size(), (Time.get_ticks_msec() - started) / 1000.0,
		"" if checked["ok"] else "; замечания: " + "; ".join(checked["problems"])])
	return ok and (checked["ok"] or one != "")
