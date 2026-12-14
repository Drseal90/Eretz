extends RefCounted
## Settings shared by visual engines. Gameplay and world files stay independent.
const QUALITIES=["low","medium","high"]
var profiles:Dictionary
var preset:String
var quality:=2
var debug:=false
var enabled:=true
var seed_value:=1227
var time:=0.0
var revision:=0

func _init(options:Dictionary):
	profiles=options
	preset=profiles.keys()[0]

func set_preset(id:String)->bool:
	if not profiles.has(id): return false
	if id!=preset:
		preset=id
		revision+=1
	return true

func set_quality(id:String)->bool:
	if id not in QUALITIES: return false
	if QUALITIES[quality]!=id:
		quality=QUALITIES.find(id)
		revision+=1
	return true

func cycle(action:String):
	match action:
		"preset": set_preset(profiles.keys()[(profiles.keys().find(preset)+1)%profiles.size()])
		"quality": set_quality(QUALITIES[(quality+1)%3])
		"debug": debug=not debug
		"off": enabled=not enabled

func snapshot()->Dictionary:
	var state=to_dict()
	state["time"]=time
	state["revision"]=revision
	return state

func to_dict()->Dictionary:
	return {"preset":preset,"quality":QUALITIES[quality],"debug":debug,"enabled":enabled,"seed":seed_value}

func valid(d:Variant)->bool:
	if not d is Dictionary: return false
	var value=d.get("seed")
	return profiles.has(d.get("preset")) and QUALITIES.has(d.get("quality")) and d.get("debug") is bool and d.get("enabled") is bool and (value is int or value is float) and value>=0 and value<=2147483647 and int(value)==value

func from_dict(d:Variant)->bool:
	if not valid(d): return false
	set_preset(d.preset)
	set_quality(d.quality)
	enabled=d.enabled
	debug=d.debug
	seed_value=int(d.seed)
	revision+=1
	return true
