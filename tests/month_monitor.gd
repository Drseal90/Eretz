extends Node
func _ready():
	if DisplayServer.get_name()=="headless": return
	process_mode=Node.PROCESS_MODE_ALWAYS
	call_deferred("run")
func run():
	var root=get_tree().root
	print("CAP ",Engine.max_fps)
	print("BENCHMARK ",OS.is_debug_build())
	for i in 150: await get_tree().process_frame
	var h=get_tree().current_scene.road_lab
	var f=h.rain89.net.food
	print("GPU ",RenderingServer.get_video_adapter_name()," MSAA ",root.msaa_3d," scale ",root.scaling_3d_scale," shadows ",h.land._sun.shadow_enabled)
	for size in [Vector2i(2560,1440),Vector2i(1920,1080)]:
		if size==DisplayServer.screen_get_size(): root.mode=Window.MODE_FULLSCREEN
		else:
			root.mode=Window.MODE_WINDOWED
			root.size=size
			root.move_to_center()
		for i in 50: await get_tree().process_frame
		print("SIZE ",root.size," render ",root.get_texture().get_size()," elapsed ",h.elapsed)
		var times=[]
		var month=f.state.month
		var tail=-1
		var last=Time.get_ticks_usec()
		var start=last
		var peak=0.
		var rollover=0.
		var window_start=-1
		while tail!=0 and times.size()<3000:
			await get_tree().process_frame
			var now=Time.get_ticks_usec()
			var ms=(now-last)*.001
			last=now
			times.append(ms)
			if ms>40.: print("LONG ",ms," time ",h.elapsed," ",h.homes.life.stage88)
			if h.elapsed>=14.5 and window_start<0: window_start=times.size()-1
			if tail>0: tail-=1
			if month!=f.state.month:
				month=f.state.month
				tail=100
				rollover=ms
			if tail>=0: peak=maxf(peak,ms)
		if window_start<0:
			get_tree().quit(2)
			return
		var around=times.slice(window_start)
		around.sort()
		print("WINDOW ",around.size()," p95 ",around[around.size()*95/100]," max ",around.back()," carry ",h.carry109)
		times.sort()
		var n=times.size()
		print("MONTH FPS ",n*1000000./(last-start)," samples ",n," p50/95/99/max ",times[n/2]," ",times[n*95/100]," ",times[n*99/100]," ",times.back()," turn ",rollover," following peak ",peak)
		if tail!=0:
			get_tree().quit(1)
			return
	print("MONTH TEST OK")
	get_tree().quit()
