extends SceneTree
const S=preload("res://sim/save_game.gd")
const H=preload("res://sim/history115.gd")
const Month=preload("res://sim/month.gd")
const Water=preload("res://sim/water.gd")
const V7=preload("res://sim/world.gd")
const V8=preload("res://giva8/sim/world.gd")
var count=0
var failures=0

func check(ok:bool,label:String):
	count+=1
	print("PASS " if ok else "FAIL ",label)
	if not ok: failures+=1

func _init():
	var root=OS.get_environment("ERETZ_TEST_ROOT").replace("\\","/")
	if root.is_empty() or not OS.get_user_data_dir().replace("\\","/").begins_with(root+"/") or not H.names(S.KIND).is_empty() or not H.names(S.KIND8).is_empty():
		printerr("Requires an isolated empty ERETZ_TEST_ROOT / APPDATA.")
		quit(2)
		return
	var a=V7.new()
	a.setup(20,20)
	a.place_building("cistern",Vector2i(5,5))
	a.buildings[1].plaster=true
	a.buildings[1].silt=7
	a.map_name="etzion_gever"
	a.climate="aravah"
	a.cell_size=57.799
	a.ground.resize(400)
	a.ground.fill(2.25)
	check(a.building_cells(1).size()==1 and Water.capacity(a,1)==113,"v7 cistern 120 minus 7")
	var b=V8.new()
	b.setup(20,20)
	b.map_name="giva_relief"
	for x in 20: b.place_road(Vector2i(x,4))
	b.place_building("cistern",Vector2i(5,5))
	for x in [7,8,9]: b.place_building("channel",Vector2i(x,5))
	b.place_building("catchment",Vector2i(8,6))
	b.place_building("catchment",Vector2i(10,5))
	b.month=8
	var report=Month.advance(b)
	check(b.building_cells(1).size()==4 and report.rain_caught==22 and Water.capacity(b,1)==270,"v8 cistern 300 minus 30 and 22 jugs")
	check(Water.networks(b)[1].down[Vector2i(9,5)]==Vector2i(8,5),"direction of flow")
	var path=H.legacy("ERETZ","saves/slot1.json")
	if not FileAccess.file_exists(path):
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		var file=FileAccess.open(path,FileAccess.WRITE)
		file.store_string(JSON.stringify(b.to_dict()))
		file.close()
	var before=FileAccess.get_sha256(path)
	var native=S.load_world(S.SLOT8)
	check(native!=null and native.to_dict()==b.to_dict(),"original v8 import")
	if native==null:
		quit(1)
		return
	var old7=H.legacy("ERETZ_Z101_TOWN","saves/slot1.json")
	if FileAccess.file_exists(old7):
		var real=S.load_world(S.SLOT)
		check(real!=null and real.ground.size()==78400 and real.climate=="aravah","real 280x280 v7 preserved")
		if real==null:
			quit(1)
			return
		check(S.save(real,S.SLOT) and S.load_world(S.SLOT).ground==real.ground,"all original heights after resave")
	check(S.save(a,S.SLOT,{"sea":{"time":27},"custom":{"id":10}}),"save v7")
	check(not S.save(a,S.SLOT8) and not S.save(b,S.SLOT),"cross-slot writes blocked")
	var next=S.load_world(S.SLOT)
	if next==null:
		quit(1)
		return
	check(next.ground==a.ground and next.cell_size==a.cell_size and next.climate==a.climate and next.buildings[1].plaster and next.buildings[1].silt==7,"v7 terrain and buildings")
	check(S.save(next,S.SLOT) and S.load_world(S.SLOT)!=null and S.load_extra(S.SLOT,"custom").id==10 and S.load_extra(S.SLOT,"sea").time==27,"extensions retained")
	var bad=a.to_dict()
	bad.version=8
	check(not S.valid(bad),"relabeled v7 refused")
	bad=b.to_dict()
	bad.version=7
	check(not S.valid(bad),"relabeled v8 refused")
	bad=b.to_dict()
	bad.version=9
	check(not S.valid(bad),"future version refused")
	bad=b.to_dict()
	bad.buildings[0].silt=301
	check(not S.valid(bad),"invalid silt refused")
	bad=a.to_dict()
	bad.ground=""
	check(not S.valid(bad),"missing elevation refused")
	for i in 12: Month.advance(native)
	var baseline=path.get_base_dir().path_join("after12.json")
	if FileAccess.file_exists(baseline):
		var original=S.load_world(baseline)
		check(original!=null and original.to_dict()==native.to_dict(),"12 months match the original main engine")
	check(S.save(native,S.SLOT8) and S.load_world(S.SLOT8).to_dict()==native.to_dict(),"v8 full snapshot")
	check(S.load_world(S.SLOT8,true).to_dict()==b.to_dict(),"rollback v8")
	check(not S.save(a,path) and FileAccess.get_sha256(path)==before,"source protected")
	var entries=H.names(S.KIND8)
	var f=FileAccess.open(H.ROOT+S.KIND8+"/"+entries[0],FileAccess.WRITE)
	f.store_string("broken")
	f.close()
	check(S.load_world(S.SLOT8).to_dict()==b.to_dict() and S.load_world(S.SLOT).ground==a.ground,"damaged newest skipped independently")
	print("BRIDGE checks=",count," failures=",failures)
	quit(failures)
