extends SceneTree
var game
var errors:=0
var center:=Vector2(800,450)
func _init(): call_deferred("run")
func check(ok:bool,label:String):
	if not ok:
		errors+=1
		print("FAILED ",label)
func wheel(button,at):
	for state in [true,false]:
		var event:=InputEventMouseButton.new()
		event.position=at
		event.button_index=button
		event.pressed=state
		root.push_input(event,true)
func move_mouse(direction:Vector2):
	var event:=InputEventMouseMotion.new()
	event.relative=direction
	event.position=center+direction
	root.push_input(event,true)
func key(code):
	var event:=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	root.push_input(event,true)
func run():
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 15: await process_frame
	var o=game.world3d.orbit
	for classic in [false,true]:
		game._nature_camera(1)
		o.classic(classic)
		o.snap()
		var at:=center+Vector2(127,65)
		var p=game.world3d.ground_under(at)
		var dist=o.goal_dist
		wheel(MOUSE_BUTTON_WHEEL_UP,at)
		check(is_equal_approx(o.goal_dist,dist/1.15),"one wheel step")
		o.snap()
		check(o.screen_of(p,center*2).distance_to(at)<1.,"cursor anchor")
		wheel(MOUSE_BUTTON_WHEEL_DOWN,at)
		o.snap()
		check(is_equal_approx(o.dist,dist),"zoom out")
		check(o.screen_of(p,center*2).distance_to(at)<1.,"reverse anchor")
		for dir in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
			var old=o.goal_target
			move_mouse(dir*50.)
			var change=o.goal_target-old
			var screen=Vector2(change.dot(o.basis().x),-change.dot(o.basis().y))
			check(screen.is_zero_approx(),"free cursor "+str(dir))
			move_mouse(dir*(center-Vector2.ONE))
			check(game._edge_armed,"edge input "+str(dir))
			game._scroll_edge(1./60.)
			change=o.goal_target-old
			screen=Vector2(change.dot(o.basis().x),-change.dot(o.basis().y))
			check(screen.dot(dir)>.02,"pan "+str(dir))
			move_mouse(Vector2.ONE)
			var stopped=o.goal_target
			game._scroll_edge(1./60.)
			check(o.goal_target==stopped,"stop "+str(dir))
			check(game._edge_motion(center+dir*(center-Vector2.ONE),center*2).dot(dir)>.96,"edge")
	game._nature_camera(13)
	wheel(MOUSE_BUTTON_WHEEL_UP,center)
	check(o.goal_dist<6.,"leaf zoom")
	for i in 25: wheel(MOUSE_BUTTON_WHEEL_UP,center)
	check(o.goal_dist==4.5,"near limit")
	for i in 45: wheel(MOUSE_BUTTON_WHEEL_DOWN,center)
	check(o.goal_dist==260.,"far limit")
	game._nature_camera(1)
	check(game._edge_motion(Vector2.ONE,center*2).is_equal_approx(Vector2(-1,-1).normalized()),"corner")
	var target=o.goal_target
	move_mouse(Vector2(80,0))
	check(o.goal_target==target and game.mouse_mode_index==1,"edge only")
	key(KEY_C)
	move_mouse(Vector2(0,80))
	check(o.goal_target==target and not game._edge_armed,"manual")
	key(KEY_C)
	key(KEY_F1)
	move_mouse(Vector2(60,0))
	wheel(MOUSE_BUTTON_WHEEL_UP,center)
	check(o.goal_target==target and o.goal_dist==19.,"panel")
	key(KEY_F1)
	for power in [0.,.36,.82]:
		key(KEY_T)
		check(is_equal_approx(game.wind.fixed_power,power),"wind strength")
	key(KEY_T)
	check(is_nan(game.wind.fixed_power),"automatic wind")
	print("CAMERA ERRORS ",errors)
	quit(1 if errors else 0)

