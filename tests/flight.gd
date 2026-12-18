extends SceneTree
var failed=0
func _init(): call_deferred("run")
func key(code):
	var ev=InputEventKey.new()
	ev.pressed=true
	ev.keycode=code
	ev.shift_pressed=true
	root.push_input(ev,true)
	for i in 5: await process_frame
func run():
	var folder=OS.get_cmdline_user_args()[-1].trim_prefix("--output=")
	var game=load("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 14: await process_frame
	game._view_hint.visible=false
	var land=game.world3d
	var life=land.riparian.life
	for j in 3:
		await key(KEY_F9)
		var mirror=land.water_reflection
		if game.reflection_view!=(j+1)%3 or absf(mirror.eye.global_position.y+land.camera.global_position.y-2.*life.water)>.002: failed+=1
	for j in 3:
		await key(KEY_Y)
		if not land.follow_bird or land.sky_focus!=-1-j: failed+=1
	var h=preload("res://view/hunting.gd").new()
	h.setup(life,2807)
	life.habitat=h
	await key(KEY_Y)
	var clip="--clip" in OS.get_cmdline_user_args()
	var paused=false
	var state=""
	var events=[]
	var seen={}
	var was_hit=false
	var was_meal=false
	for n in 480:
		await RenderingServer.frame_post_draw
		var b=h.birds[0]
		var event=""
		if state!=b.state:
			state=b.state
			print("Frame ",n," ",state," ",b.p)
			if state=="fly": event="takeoff"
			elif state=="walk": event="walking"
		if b.hit and not was_hit: event="caught" if b.meal>0. else "escape"
		if b.state=="fly" and absf((b.age-.52)/b.travel-.5)<.009: event="cross"
		if b.meal>.63 and b.meal<.84 and not was_meal:
			event="meal"
			was_meal=true
		was_hit=b.hit
		if event!="" and not seen.has(event):
			seen[event]=n
			events.append([n,event])
		if not clip and n in [17,74,148,301,397]:
			root.get_texture().get_image().save_png(folder.path_join("shot%d.png"%n))
		if clip:
			var img=root.get_texture().get_image()
			if img.save_jpg(folder.path_join("hunt%03d.jpg"%n),.91)!=OK: failed+=1
		if not clip and b.state=="fly" and b.age>1. and not paused:
			paused=true
			land.nature_paused=true
			var old=life.birds[0][0].transform
			var fish=life.fish[0][0].transform
			for k in 6: await process_frame
			if old!=life.birds[0][0].transform or fish!=life.fish[0][0].transform: failed+=1
			land.nature_paused=false
	if h.flights==0 or h.escapes==0 or h.strikes==0 or (not clip and not paused): failed+=1
	print("Events ",events)
	print("FAILURES ",failed)
	quit(failed)