extends RefCounted
## Запись и чтение мира в файл JSON.

const World = preload("res://sim/world.gd")


static func save(world: RefCounted, path: String) -> bool:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(world.to_dict()))
	file.close()
	return true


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
