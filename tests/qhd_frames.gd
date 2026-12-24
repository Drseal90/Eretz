extends Node
var begin=0
var before=0
var after=0
func _ready():
	if DisplayServer.get_name()=="headless": return
	RenderingServer.frame_pre_draw.connect(func(): before=Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func(): after=Time.get_ticks_usec())
	call_deferred("run")
func run():
	get_tree().root.mode=Window.MODE_FULLSCREEN
	for i in 200: await get_tree().process_frame
	var h=get_tree().current_scene.road_lab
	var root=get_tree().root
	print("CONFIG ",root.get_texture().get_size()," ",root.msaa_3d," ",root.scaling_3d_scale," ",h.land._sun.shadow_enabled," ",Engine.max_fps)
	var out=[]
	begin=Time.get_ticks_usec()
	var start=begin
	var turns=0
	var month=h.rain89.net.food.state.month
	var sent=-1
	var tail=100
	while out.size()<5900:
		await get_tree().process_frame
		var now=Time.get_ticks_usec()
		out.append([Engine.get_process_frames(),now-begin,before-begin,after-before,now-after,h.elapsed,h.month_job!=null,h.fleet.hydro.ocean.elapsed])
		begin=now
		if h.month_job and h.elapsed==0. and sent!=month:
			sent=month
			for pressed in [true,false]:
				var key=InputEventKey.new()
				key.keycode=KEY_SHIFT
				key.pressed=pressed
				root.push_input(key,true)
		if month!=h.rain89.net.food.state.month:
			turns+=1
			month=h.rain89.net.food.state.month
			print("TURN ",out.back()," fps ",out.size()*1e6/(now-start))
		if turns>=2:
			tail-=1
			if tail==0: break
	if turns<2:
		get_tree().quit(2)
		return
	var times=out.map(func(a):return a[1])
	times.sort()
	var n=times.size()
	print("FINAL ",n," ",n*1e6/(begin-start)," ",times[n/2]," ",times[n*95/100]," ",times[n*99/100]," ",times.back()," over ",times.filter(func(t):return t>10000).size())
	out.sort_custom(func(a,b):return a[1]>b[1])
	for i in 12: print("PEAK ",out[i])
	get_tree().quit()
