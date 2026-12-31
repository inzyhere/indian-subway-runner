extends SceneTree
const Roof=preload("res://scripts/world/roof_course.gd")
func _initialize()->void:
	call_deferred("_run")
func _run()->void:
	var game:Node=(load("res://main.tscn") as PackedScene).instantiate()
	game.presentation_audio_enabled=false
	game.progress_persistence_enabled=false
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	var capacity:int=game._gameplay_pool.capacity()
	var count:int=game._dynamic.get_child_count()
	assert(capacity==count and capacity>90)
	for seed_value in [421337,32,42]:
		game._capture_witness_enabled=true
		game._begin_chase(seed_value)
		for tick in range(1800):
			game._physics_process(1.0/60.0)
			assert(game._dynamic.get_child_count()==count)
			assert(game._gameplay_pool.exhausted==0)
			assert(game._gameplay_pool.active_count==game._obstacles.size()+game._coins.size()+game._powerups.size())
			if tick%60==0:
				await process_frame
		assert(game._bridge_phase==4 and game._bridge_ticks>0 and game._bridge_coins>0)
		assert(game._running)
	game._reset_run(false,42)
	assert(game._gameplay_pool.active_count==0)
	var roof_center:=100.0
	game._distance=roof_center-20.0
	game._spawn_wave({"center":roof_center,"safe_lane":0,"blocked_lane":1,"kind":"low","reward":"","roof":true})
	var obstacle:Dictionary=game._obstacles.back()
	var node:Node3D=obstacle["node"]
	var bridge:=node.get_node("ArcadeBridge/CrossTrackConcreteDeck") as MeshInstance3D
	assert(bridge!=null and bridge.get_aabb().size.x>bridge.get_aabb().size.z)
	assert(bridge.get_parent().position.x==2.5 and Roof.BRIDGE_HALF<10.0)
	print("gameplay_pool_bridge_test failures=0 capacity=",capacity," peak=",game._gameplay_pool.peak_active)
	game.queue_free()
	await process_frame
	quit()
