extends SceneTree
var game
var failures=0
func _init():
	call_deferred("test")
func expect(value, label):
	print("CHECK ",label, " ", value)
	if not value: failures+=1
func press(code):
	var e=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	root.push_input(e,true)
	await process_frame
	await process_frame
func test():
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 6: await process_frame
	var land=game.world3d
	var before=JSON.stringify(game.world.to_dict())
	expect(land.quarter and land.visitors.size()==10 and not land._works.visible,"start")
	await press(KEY_G)
	expect(land._works.visible,"channels")
	await press(KEY_SPACE)
	var t=land.walk_seconds
	await process_frame
	expect(t==land.walk_seconds and land.paused_street,"pause")
	await press(KEY_TAB)
	expect(not land.quarter and land.visitors.is_empty(),"original")
	await press(KEY_TAB)
	expect(land.quarter and land.visitors.size()==10,"back")
	await press(KEY_F10)
	expect(not land.orbit.is_classic(),"perspective")
	await press(KEY_M)
	expect(land.seen_cell()==Vector2i(48,50),"center")
	expect(before==JSON.stringify(game.world.to_dict()),"world unchanged")
	print("FAILURES ",failures)
	quit(failures)
