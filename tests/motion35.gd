extends SceneTree
var folder
var game
var land
var live
var errors=0
func _init(): call_deferred("run")
func save(name):
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	if img.save_png(folder.path_join(name+".png"))!=OK: errors+=1
	return img
func wait_live(number):
	var goal=live.frames+number
	for i in 1600:
		if live.frames>=goal: return
		if live.failed: break
		await process_frame
	errors+=1
func pair(cam,name):
	game._nature_camera(cam)
	await wait_live(12)
	game.pause_nature()
	await wait_live(17)
	var photo=await save(name)
	var direct=live.display.texture.get_image()
	if direct.get_width()!=1920 or direct.get_height()!=1080 or live.display.material!=null or land.camera.cull_mask!=0: errors+=1
	if photo.get_data()!=direct.get_data():
		print("Output mismatch ",name)
		errors+=1
	direct.save_png(folder.path_join(name+"_direct.png"))
	game.pause_nature()
	print("Frame ",name," ",live.label()," ",live.frames)
func run():
	folder=OS.get_cmdline_user_args()[-1].trim_prefix("--output=")
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 14: await process_frame
	game._view_hint.visible=false
	land=game.world3d
	live=land.live
	live.requested_mode=3
	await wait_live(7)
	if live.failed or live.output_mode!=3: quit(2);return
	var label="old" if "--baseline" in OS.get_cmdline_user_args() else "new"
	game._nature_camera(22)
	await wait_live(10)
	game.pause_nature()
	land.orbit.iso=true
	await wait_live(20)
	var stride=land.camera.global_basis.x*land.camera.size/1080.*4.
	var start=land.orbit.target
	var prev=PackedByteArray()
	var sum=0.
	var samples=0
	var large=0
	for i in 56:
		land.orbit.target=start+stride*i
		land.orbit.goal_target=land.orbit.target
		await wait_live(1)
		var img=live.display.texture.get_image()
		var data=img.get_data()
		if i>=8:
			for y in range(90,990,9):
				for x in range(120,1800,9):
					var k=(y*1920+x)*4+1
					var diff=absi(data[k]-prev[k+16])
					sum+=diff
					if diff>20: large+=1
					samples+=1
		prev=data
		if i==29: img.save_png(folder.path_join(label+"_motion.png"))
	print("Pan ",label," MAE ",sum/samples," >20 % ",100.*large/samples," stride ",stride," iso ",land.orbit.iso)
	game.pause_nature()
	game._nature_camera(24)
	await wait_live(18)
	var center=land.orbit.target
	var lateral=land.camera.global_basis.x
	for i in 96:
		land.orbit.target=center+lateral*(.91*sin(TAU*i/96.))
		land.orbit.goal_target=land.orbit.target
		await wait_live(1)
		var img=live.display.texture.get_image()
		img.resize(960,540,Image.INTERPOLATE_LANCZOS)
		if img.save_jpg(folder.path_join(label+"%03d.jpg"%i),.94)!=OK: errors+=1
	print("FAILURES ",errors)
	quit(errors)