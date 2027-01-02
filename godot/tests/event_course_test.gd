extends SceneTree
## Drive the regular shuffled route beyond the opening set at both speed
## bounds. Hold gear in reserve so it cannot hide a bad mandatory contact.
func _initialize()->void:
	call_deferred("_run")
func _run()->void:
	var game:Node=load("res://main.tscn").instantiate()
	game.presentation_audio_enabled=false
	game.progress_persistence_enabled=false
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	var steps:=0
	var fails:=0
	for mode in ["monsoon","gantry"]:
		for lane in range(3):
			for i in range(18,37):
				var pattern:=preload("res://scripts/world/route_planner.gd").event_pattern(mode,1,100.0,i,lane)
				assert(preload("res://scripts/world/route_planner.gd").certify(pattern))
		for speed:float in [18.0,36.0]:
			game._capture_witness_enabled=false
			game._rules.mode=mode
			game._begin_chase(3347)
			game._capture_witness_enabled=true
			game._gear.manual=true
			var seen:=false
			while game._running and steps<22000:
				game._speed=speed
				game._boost_timer=0
				game._physics_process(1.0/60.0)
				if steps%20==0:
					for h in game._obstacles:
						if h.kind in ["low","high"] and h.node.get_node("SeasonObstacle").visible:seen=true
				if steps%500==0:await process_frame
				steps+=1
			print(mode," ",speed," ",game._distance," ",seen)
			if game._rules.result!="complete" or not seen or game._route.connector_count or game._gameplay_pool.rejected_waves or game._gear.mode!=0:
				printerr("FAIL: ",mode," ",speed," at ",game._distance," ",game._last_contact)
				fails+=1
			game._go_home()
	game._prepare_capture_shutdown()
	game.queue_free()
	await process_frame
	print("EVENTS steps=",steps," failures=",fails)
	quit(int(fails>0))
