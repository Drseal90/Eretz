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
		out.append([Engine.get_process_frames(),now-begin,before-begin,after-before,now-after,h.elapsed,h.month_job!=null,h.fleet.hydro.ocean.elapsed,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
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
	var calls=out.map(func(a):return a[8])
	calls.sort()
	var times=out.map(func(a):return a[1])
	# Frame intervals and sustained throughput answer different questions.
	var window_usec=0
	var slowest_100=0
	for i in times.size():
		window_usec+=times[i]
		if i>=100: window_usec-=times[i-100]
		if i>=99: slowest_100=maxi(slowest_100,window_usec)
	if slowest_100>0: print("SLOWEST 100 frames ",slowest_100," us, FPS ",1e8/slowest_100)
	times.sort()
	var n=times.size()
	print("DRAW CALLS median/p95/peak ",calls[n/2]," ",calls[n*95/100]," ",calls.back())
	print("FINAL ",n," ",n*1e6/(begin-start)," ",times[n/2]," ",times[n*95/100]," ",times[n*99/100]," ",times.back()," over ",times.filter(func(t):return t>10000).size())
	out.sort_custom(func(a,b):return a[1]>b[1])
	for i in 12: print("PEAK ",out[i])
	get_tree().quit()
