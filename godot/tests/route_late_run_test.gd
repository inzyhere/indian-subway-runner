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
	var found:Dictionary={}
	var steps:=0
	var fails:=0
	for speed:float in [18.0,36.0]:
		game._capture_witness_enabled=false
		game._begin_chase(17007 if speed==18 else 1)
		game._capture_witness_enabled=true
		game._gear.manual=true
		while game._running and game._distance<2800.0 and steps<17000:
			game._speed=speed
			game._boost_timer=0
			game._physics_process(1.0/60.0)
			if steps%15==0: found[game._route.peek().pattern_id]=true
			if steps%500==0: await process_frame
			steps+=1
		if not game._running or game._distance<2800.0 or game._route.connector_count or game._gameplay_pool.rejected_waves or game._gear.mode!=0:
			printerr("FAIL: late route ",speed," at ",game._distance," contact ",game._last_contact)
			fails+=1
		game._go_home()
	for i in range(9,15):
		if not found.has(i):
			printerr("FAIL: missing route variant ",i)
			fails+=1
	game._prepare_capture_shutdown()
	game.queue_free()
	await process_frame
	print("LATE_ROUTE steps=",steps," patterns=",found.keys()," failures=",fails)
	quit(int(fails>0))
