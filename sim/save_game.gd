extends RefCounted

const World = preload("res://sim/world.gd")
const Giva = preload("res://giva8/sim/world.gd")
const History = preload("res://sim/history115.gd")
const SLOT = "user://saves/slot1.json"
const SLOT8 = "user://saves/cisterns8.json"
const KIND = "world-7"
const KIND8 = "world-8"
static var notice := ""
static var chosen := {}
static var cursors := {}

static func family(data) -> String:
	if not data is Dictionary: return ""
	var v = data.get("version")
	if not (v is int or v is float) or not is_finite(v) or v != floor(v): return ""
	if v == 8: return KIND8
	if v >= 1 and v <= 7: return KIND
	return ""

# Никогда не передаём данные одного формата конструктору другого.
static func preserved(input, output) -> bool:
	if input is Dictionary:
		if not output is Dictionary: return false
		for key in input:
			if not output.has(key) or not preserved(input[key],output[key]): return false
		return true
	if input is Array:
		if not output is Array or input.size()!=output.size(): return false
		for i in input.size():
			if not preserved(input[i],output[i]): return false
		return true
	if (input is float or input is int) and (output is float or output is int):
		return input==output
	return typeof(input)==typeof(output) and input==output

static func decode(data, expected := "") -> RefCounted:
	var kind := family(data)
	if kind == "" or (expected != "" and expected != kind): return null
	var w: RefCounted
	if kind == KIND8:
		if data.get("map") == "etzion_gever": return null
		for k in ["ground","cell_size","climate","harvested"]:
			if data.has(k): return null
		w = Giva.from_dict(data)
	else:
		w = World.from_dict(data)
	if w == null: return null
	var canonical: Dictionary = w.to_dict()
	# В текущих схемах отказываемся от чтения при потере полей объектов.
	if data.version >= 7:
		for key in data:
			if canonical.has(key) and not preserved(data[key], canonical[key]): return null
	var extra := {}
	for key in data:
		if not canonical.has(key): extra[key] = data[key]
	w.set_meta("eretz_extra",extra)
	return w

static func valid(data, expected := "") -> bool:
	return decode(data,expected) != null

static func read_json(path:String):
	if not FileAccess.file_exists(path): return null
	var f=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()>History.LIMIT: return null
	var j=JSON.new()
	if j.parse(f.get_as_text())!=OK or not j.data is Dictionary: return null
	return j.data

static func sources():
	return [SLOT, SLOT8, History.legacy("ERETZ_Z101_TOWN","saves/slot1.json"), History.legacy("ERETZ","saves/slot1.json")]

static func kind_for(path:String) -> String:
	if path == SLOT: return KIND
	if path == SLOT8: return KIND8
	return ""

static func preserve_source(kind:String) -> bool:
	if not History.names(kind).is_empty(): return true
	for source in sources():
		var prior = read_json(source)
		if family(prior) != kind or not valid(prior,kind): continue
		return History.put(kind,prior,valid.bind(kind))
	return true

static func save(world:RefCounted,path:String,extra:={}) -> bool:
	var data:Dictionary=world.to_dict()
	var kind := family(data)
	var slot := kind_for(path)
	if kind == "" or (slot != "" and kind != slot): return false
	var fields:Dictionary=world.get_meta("eretz_extra",{}).duplicate(true)
	fields.merge(extra,true)
	data.merge(fields,false)
	var json=JSON.stringify(data,"",true,true)
	var parsed=JSON.parse_string(json)
	var test=decode(parsed,kind)
	if test==null or test.levels!=world.levels or test.terrain!=world.terrain: return false
	if kind==KIND and (test.ground!=world.ground or test.climate!=world.climate or test.cell_size!=world.cell_size): return false
	if JSON.stringify(test.to_dict(),"",true,true)!=JSON.stringify(world.to_dict(),"",true,true): return false
	if slot!="":
		if not preserve_source(kind) or not History.put(kind,parsed,valid.bind(kind)): return false
		cursors[kind]=-1
		return true
	# Явный экспорт JSON допускает замену только той же версии и после копирования.
	var absolute=ProjectSettings.globalize_path(path)
	if DirAccess.make_dir_recursive_absolute(absolute.get_base_dir())!=OK: return false
	var prefix=absolute+"."+Crypto.new().generate_random_bytes(12).hex_encode()
	if FileAccess.file_exists(absolute):
		var old=read_json(absolute)
		if not valid(old,kind) or old.version!=data.version: return false
		if DirAccess.copy_absolute(absolute,prefix+".bak")!=OK or FileAccess.get_sha256(absolute)!=FileAccess.get_sha256(prefix+".bak"): return false
	var tmp=prefix+".part"
	var f=FileAccess.open(tmp,FileAccess.WRITE)
	if not f: return false
	f.store_string(json)
	f.flush()
	var ok=f.get_error()==OK
	f.close()
	if not ok or FileAccess.get_file_as_string(tmp)!=json or not valid(read_json(tmp),kind): return false
	return DirAccess.rename_absolute(tmp,absolute)==OK

static func load_extra(path:String,key:String)->Variant:
	var kind=kind_for(path)
	var d=chosen.get(kind) if kind!="" else read_json(path)
	return d.get(key) if d is Dictionary else null

static func load_world(path:String,previous:=false)->RefCounted:
	var kind=kind_for(path)
	if kind=="": return decode(read_json(path))
	notice="Нет совместимой записи. Исходные файлы не изменены."
	var importing=History.names(kind).is_empty()
	if importing and (previous or not preserve_source(kind)): return null
	var files=History.names(kind)
	var start=maxi(1,cursors.get(kind,-1)+1) if previous else 0
	for i in range(start,files.size()):
		var d=History.read_entry(kind,files[i])
		var loaded=decode(d,kind)
		if loaded!=null:
			chosen[kind]=d
			cursors[kind]=i
			notice="Мир загружен" if i==0 else "Восстановлена предыдущая запись № %d"%(i+1)
			if importing: notice="Импортирована копия мира. Оригинал сохранён"
			return loaded
	return null
