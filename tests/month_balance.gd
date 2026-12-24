extends SceneTree

func _init(): call_deferred("run")

func run():
	change_scene_to_file("res://main.tscn")
	for frame in 48:
		await process_frame
		if current_scene and current_scene.road_lab: current_scene.road_lab.rate=0
	var h=current_scene.road_lab
	h.set_process(false)
	h.rate=1
	var f=h.rain89.net.food
	f.trade.refresh(h)
	var with_input="--input" in OS.get_cmdline_user_args()
	var sliced=with_input or "--sliced" in OS.get_cmdline_user_args()
	for m in 2:
		for i in 120:
			if sliced:
				h.advance_sim109(.125,true)
				if not with_input and m==1 and i==119: h.finish_month_job()
				if with_input and i==119:
					assert(h.month_job!=null)
					var key=InputEventKey.new()
					key.keycode=KEY_SHIFT
					key.pressed=true
					var stamp=Time.get_ticks_usec()
					root.push_input(key,true)
					print("INPUT usec ",Time.get_ticks_usec()-stamp," still sliced ",h.month_job!=null)
					var up=key.duplicate()
					up.pressed=false
					root.push_input(up,true)
					assert(h.month_job!=null and current_scene.pending_commands.size()==2)
				while h.month_job: h.month_job.pump()
				current_scene.replay_commands()
				assert(current_scene.pending_commands.is_empty())
				assert(f.routing_depth==0)
			else:
				h.advance_sim109(.125)
			if f.trade.pending: f.trade.refresh(h)
			if f.street.dirty: f.street.refresh(h,f)
		var ledger=f.market.ledger.d.months.back()
		assert(ledger.discrepancy==0)
		print("BALANCE ",m," ",hash([ledger,f.houses.values().map(func(p):return [p.bread,p.goods,p.cash]),f.buildings.values().map(func(b):return [b.team,b.stock,b.cash,b.made])])," ",ledger.treasury," ",h.m.day," ",f.state.month)
	print("BALANCE OK")
	quit()
