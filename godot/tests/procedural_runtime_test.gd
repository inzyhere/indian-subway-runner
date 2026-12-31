extends SceneTree
## Real normal seeds, actual avatar physics and pooled scene. The capture
## controls are enabled only after reset, so the normal shuffled route is
## tested rather than the dedicated deterministic development showcase.
const STEP:=1.0/60.0
func _initialize()->void:
	call_deferred("_run")
func _run()->void:
	var game:Node=(load("res://main.tscn") as PackedScene).instantiate()
	game.presentation_audio_enabled=false
	game.progress_persistence_enabled=false
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	await process_frame
	var failures:=0
	var ticks:=0
	var peak:=0
	for seed_value in [11,103,919,5121,33617,773421,1000001,7654321]:
		game._capture_witness_enabled=false
		game._begin_chase(seed_value)
		game._capture_witness_enabled=true
		var completed:=0
		for tick in range(1800):
			game._physics_process(STEP)
			if not game._running or game._caught_active or game._paused:
				printerr("FAIL: actual certified route stopped seed=",seed_value," tick=",tick," distance=",game._distance," lane=",game._motor.lane)
				for item in game._obstacles:
					if item["hit"]:
						printerr("  collision ",item["kind"]," lane=",item["lane"])
				failures+=1
				break
			completed+=1
			peak=maxi(peak,int(game._gameplay_pool.active_count))
			if tick%600==0: await process_frame
		ticks+=completed
		if game._route.connector_count!=0 or game._gameplay_pool.exhausted!=0 or game._gameplay_pool.rejected_waves!=0:
			failures+=1
			printerr("FAIL: unexpected pool fallback, seed=",seed_value)
		print("PROCEDURAL_RUNTIME seed=",seed_value," ticks=",completed," distance=",game._distance," generation=",game._generation)
	print("PROCEDURAL_RUNTIME_RESULT ticks=",ticks," peak=",peak," capacity=",game._gameplay_pool.capacity()," failures=",failures)
	game.queue_free()
	await process_frame
	quit(0 if failures==0 else 1)
