extends SceneTree
const S=preload("res://sim/save_game.gd")
const M=preload("res://sim/month.gd")
const W=preload("res://sim/water.gd")
func _init(): call_deferred("run")
func run():
	var base=OS.get_environment("ERETZ_TEST_ROOT").replace("\\","/")
	if base.is_empty() or not OS.get_user_data_dir().replace("\\","/").begins_with(base+"/"):
		quit(2)
		return
	change_scene_to_file("res://giva8/main.tscn")
	for i in 10: await process_frame
	var app=current_scene
	app.clock.set_speed(0)
	var w=app.world
	assert(w.map_name=="giva_relief" and w.houses.size()>0)
	assert(TranslationServer.translate("TOOL_CHANNEL")=="Желоб")
	var cis=0
	for id in w.buildings:
		if w.buildings[id].type=="cistern": cis=id
	assert(cis>0)
	var net=W.networks(w)[cis]
	assert(net.settled and net.gain==40 and net.down.size()>0)
	var c=w.cell_of(w.houses.keys()[0])
	app._open_house(c)
	await process_frame
	var panel=app.house_panel
	assert(panel.is_open() and panel._model!=null)
	panel._show_view(true)
	panel._set_open(true,true)
	assert(panel.is_house_open())
	panel._set_open(false,true)
	assert(not panel.is_house_open())
	app._close_house()
	assert(not panel.is_open())
	print("PASS house, 3D model, roof, localization, channels ",net.down.size())
	var before=w.to_dict()
	app._on_action("save")
	var rep=M.advance(w)
	print("Rain ",rep.rain_caught," stock ",w.buildings[cis].stock)
	app._on_action("load")
	assert(app.world.to_dict()==before)
	assert(W.networks(app.world)[cis].down==net.down)
	print("PASS Giva v8 reloaded, gain=",net.gain," settled=",net.settled)
	quit()
