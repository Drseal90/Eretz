extends RefCounted
## Запись и чтение мира в файл JSON.

const World = preload("res://sim/world.gd")


## extra — то, что не относится к правилам, но должно пережить сохранение (время моря):
## пишется рядом с миром под своим ключом, мир при чтении его не замечает.
static func save(world: RefCounted, path: String, extra := {}) -> bool:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	var data: Dictionary = world.to_dict()
	for key: String in extra:
		if not data.has(key):
			data[key] = extra[key]
	file.store_string(JSON.stringify(data))
	file.close()
	return true


## Добавка к сохранению под ключом key (см. save); null — её нет или файл испорчен.
static func load_extra(path: String, key: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return null
	return json.data.get(key)


## Возвращает мир или null, если файла нет или он испорчен.
static func load_world(path: String) -> RefCounted:
	if not FileAccess.file_exists(path):
		return null
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		return null
	if typeof(json.data) != TYPE_DICTIONARY:
		return null
	return World.from_dict(json.data)
