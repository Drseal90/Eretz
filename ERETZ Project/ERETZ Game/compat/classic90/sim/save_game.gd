extends RefCounted
const World=preload("res://sim/world.gd")
const History=preload("res://sim/history115.gd")
const SLOT="user://saves/slot1.json"
const KIND="world-7"
static var notice=""
static var chosen={}
static var cursor=-1

static func decode(data):
	if not data is Dictionary: return null
	return World.from_dict(data)

static func valid(data)->bool:
	return decode(data)!=null

static func read_json(path:String):
	if not FileAccess.file_exists(path): return null
	var f=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()>History.LIMIT: return null
	var j=JSON.new()
	if j.parse(f.get_as_text())!=OK or not j.data is Dictionary: return null
	return j.data

static func save(world:RefCounted,path:String,extra:={}) -> bool:
	var data:Dictionary=world.to_dict()
	for k in extra:
		if not data.has(k): data[k]=extra[k]
	var json=JSON.stringify(data,"",true,true)
	var parsed=JSON.parse_string(json)
	var test=decode(parsed)
	if test==null or test.ground!=world.ground or test.levels!=world.levels or test.terrain!=world.terrain or test.climate!=world.climate or test.cell_size!=world.cell_size: return false
	if path==SLOT:
		if History.names(KIND).is_empty():
			for src in sources():
				if not FileAccess.file_exists(src): continue
				var prior=read_json(src)
				if valid(prior) and not History.put(KIND,prior,valid): return false
				break
		if not History.put(KIND,parsed,valid): return false
		cursor=-1
		return true
	# Отдельный экспорт. Существующий файл сохраняется до замены.
	var absolute=ProjectSettings.globalize_path(path)
	if DirAccess.make_dir_recursive_absolute(absolute.get_base_dir())!=OK: return false
	var prefix=absolute+"."+Crypto.new().generate_random_bytes(12).hex_encode()
	var tmp=prefix+".part"
	var f=FileAccess.open(tmp,FileAccess.WRITE)
	if not f: return false
	f.store_string(json)
	f.flush()
	var ok=f.get_error()==OK
	f.close()
	if not ok or FileAccess.get_file_as_string(tmp)!=json or not valid(read_json(tmp)): return false
	if FileAccess.file_exists(absolute):
		var old=read_json(absolute)
		if not valid(old) or old.version!=data.version: return false
		if DirAccess.copy_absolute(absolute,prefix+".bak")!=OK or FileAccess.get_sha256(absolute)!=FileAccess.get_sha256(prefix+".bak"): return false
	return DirAccess.rename_absolute(tmp,absolute)==OK

static func load_extra(path:String,key:String)->Variant:
	var d=chosen if path==SLOT else read_json(path)
	return d.get(key) if d is Dictionary else null

static func load_world(path:String,previous:=false)->RefCounted:
	if path!=SLOT: return decode(read_json(path))
	notice="Нет совместимого сохранения. Исходные файлы сохранены."
	var files=History.names(KIND)
	var start=maxi(1,cursor+1) if previous else 0
	for i in range(start,files.size()):
		var d=History.read_entry(KIND,files[i])
		var loaded=decode(d)
		if loaded!=null:
			chosen=d
			cursor=i
			notice="Мир загружен" if i==0 else "Восстановлена предыдущая запись № %d"%(i+1)
			return loaded
	if previous or not files.is_empty(): return null
	for src in sources():
		if not FileAccess.file_exists(src): continue
		var d=read_json(src)
		var loaded=decode(d)
		if loaded==null or not History.put(KIND,d,valid): return null
		chosen=d
		cursor=0
		notice="Импортирована копия мира. Оригинал сохранён"
		return loaded
	return null

static func sources():
	return [SLOT,History.legacy("ERETZ_Z101_TOWN","saves/slot1.json"),History.legacy("ERETZ","saves/slot1.json")]
