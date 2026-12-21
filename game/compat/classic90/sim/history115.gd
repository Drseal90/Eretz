extends RefCounted
## Номер схемы меняется только с явной миграцией. Выпуски используют общую папку.
const SCHEMA=1
const LIMIT=67108864
const ROOT="user://history/v1/"
const MAGIC="ERETZ"
static func digest(raw:PackedByteArray)->String:
	var ctx=HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(raw)
	return ctx.finish().hex_encode()

static func names(kind:String)->PackedStringArray:
	var dir=DirAccess.open(ROOT+kind)
	var result=PackedStringArray()
	if dir:
		for n in dir.get_files():
			if n.ends_with(".save"): result.append(n)
	result.sort()
	result.reverse()
	return result

static func read_entry(kind:String,n:String):
	var path=ROOT+kind+"/"+n
	if n.get_file()!=n or not FileAccess.file_exists(path): return null
	var f=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()<16 or f.get_length()>LIMIT: return null
	var raw=f.get_buffer(f.get_length())
	f.close()
	if not n.ends_with("-"+digest(raw)+".save"): return null
	var record=bytes_to_var(raw)
	if not record is Dictionary or record.get("magic")!=MAGIC or record.get("schema")!=SCHEMA or record.get("kind")!=kind: return null
	return record.get("payload")

static func put(kind:String,payload,validate:Callable)->bool:
	if not validate.call(payload): return false
	var folder=ROOT+kind+"/"
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))!=OK: return false
	var raw=var_to_bytes({"magic":MAGIC,"schema":SCHEMA,"build":115,"kind":kind,"payload":payload})
	if raw.size()>LIMIT or raw.size()<16: return false
	var seq=int(Time.get_unix_time_from_system()*1000000)
	var old=names(kind)
	if not old.is_empty(): seq=maxi(seq,int(old[0].get_slice("-",0))+1)
	var token=Crypto.new().generate_random_bytes(12).hex_encode()
	var stem=folder+"%020d-"%seq+token
	var pending=stem+".part"
	var target=stem+"-"+digest(raw)+".save"
	if FileAccess.file_exists(target) or FileAccess.file_exists(pending): return false
	var f=FileAccess.open(pending,FileAccess.WRITE)
	if not f: return false
	f.store_buffer(raw)
	f.flush()
	var ok=f.get_error()==OK and f.get_position()==raw.size()
	f.close()
	if not ok: return false
	var check=FileAccess.get_file_as_bytes(pending)
	if check!=raw: return false
	var decoded=bytes_to_var(check)
	if not decoded is Dictionary or not validate.call(decoded.get("payload")): return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(pending),ProjectSettings.globalize_path(target))==OK

static func legacy(profile:String,file:String)->String:
	return OS.get_environment("APPDATA").path_join("Godot/app_userdata").path_join(profile).path_join(file)
