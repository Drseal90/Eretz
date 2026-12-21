extends SceneTree
var game
var folder
var failures:=0
func _init(): call_deferred("start")
func key(code):
	var ev=InputEventKey.new()
	ev.pressed=true
	ev.keycode=code
	root.push_input(ev,true)
	for i in 4: await process_frame
func snap(id:String):
	for i in 6: await process_frame
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(folder.path_join(id+".png"))!=OK: failures+=1
	print("SAVE ",id)
func start():
	folder=OS.get_cmdline_user_args()[-1].trim_prefix("--output=")
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 12: await process_frame
	game._view_hint.visible=false
	var land=game.world3d
	var before=JSON.stringify(game.world.to_dict())
	if game.world.width!=76 or not land.nature_mode: failures+=1
	var river=preload("res://view/east_river.gd")
	var sea=preload("res://view/sea.gd")
	if land.preview_mist or land.solar.running: failures+=1
	for j in range(55,310):
		var p=Vector2(river.axis(j*.1),j*.1)
		var fld=sea.at(land._sea_field,p)
		if fld[0]<=0. or fld[1]<=0.: failures+=1
	for id in ["river","mouth","lake","bend","bar","cut","heron","pool"]:
		await key(KEY_F9)
		await snap(id)
	await key(KEY_2)
	await snap("pond")
	await key(KEY_3)
	await snap("ridge")
	await key(KEY_F9)
	var wx=game.weather
	var original=wx.force
	await key(KEY_G)
	if not wx.storm.manual: failures+=1
	var frozen=false
	for at in [5.,8.,11.,14.,18.,24.,31.,37.]:
		while wx.storm.manual and wx.storm.age<at: await process_frame
		if at==37.:
			for j in 30: await process_frame
		print(at," dust ",wx.dust()," front ",wx.storm.front)
		await snap("storm"+str(int(at)))
		if at==14.:
			await key(KEY_SPACE)
			var state=[wx.storm.age,wx.storm.travel,land.sea.time]
			for k in 7: await process_frame
			frozen=state==[wx.storm.age,wx.storm.travel,land.sea.time]
			await key(KEY_SPACE)
			if not frozen or wx.dust()<.5 or land.flock.visible: failures+=1
	if wx.storm.manual or wx.force!=original or wx.dust()>.04: failures+=1
	await key(KEY_G)
	await key(KEY_G)
	if wx.storm.manual or wx.force!=original: failures+=1
	if before!=JSON.stringify(game.world.to_dict()): failures+=1
	print("FAILURES ",failures)
	quit(failures)
