extends SceneTree
var failures := 0
func _initialize() -> void:
	call_deferred("_run")
func require(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", message)
func _run() -> void:
	var game: Node = (load("res://main.tscn") as PackedScene).instantiate()
	game.presentation_audio_enabled = false
	game.progress_persistence_enabled = false
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	game._begin_chase()
	# A lateral command changes the target, not physical position.
	game._spawn_obstacle(1, "low", -0.2)
	game._motor.move(1)
	require(game._motor.x == 0 and game._motor.lane == 2, "test reproduces lane mismatch")
	game._tick_displacement = 0.5
	game._previous_feet = Vector3.ZERO
	game._check_collisions()
	require(game._caught_active and not game._running, "actual position collides even though target lane is different")
	game._reset_run(true)
	game._spawn_obstacle(1,"low",0)
	game._spawn_coin(1,0)
	game._gap = 3.0
	game._tick_displacement = 0.5
	game._previous_feet = Vector3.ZERO
	game._check_collisions()
	require(not game._running and game._coin_count == 0,"terminal solid takes priority over simultaneous coin")
	game._reset_run(true)
	game._motor.y = 1.3
	game._previous_feet = Vector3(0,1.3,0)
	game._tick_displacement = 0.6
	game._spawn_obstacle(1, "low", 0)
	game._check_collisions()
	require(game._running and not game._caught_active,"actual lifted feet clear low barrier")
	game._reset_run(true)
	game._motor.slide_ticks = 30
	game._previous_slide_ticks = 31
	game._previous_feet = Vector3.ZERO
	game._tick_displacement = 0.5
	game._spawn_obstacle(1,"high", 0)
	game._check_collisions()
	require(game._running and not game._caught_active,"ground slide clears overhead volume")
	game._reset_run(true)
	game._motor.slide_ticks = 37
	game._previous_slide_ticks = 0
	game._previous_feet = Vector3.ZERO
	game._tick_displacement = 0.5
	game._spawn_obstacle(1,"high",0)
	game._check_collisions()
	require(game._caught_active and not game._running,"entering slide is not prematurely treated as low")
	game._reset_run(true, 42)
	game._spawn_obstacle(1, "train", -7.7)
	game._tick_displacement = 0.5
	game._previous_feet = Vector3.ZERO
	game._check_collisions()
	require(game._caught_active and not game._running, "full measured car front collision, not old half-length")
	game._reset_run(true, 42)
	game._spawn_obstacle(1, "metro", -7.25)
	game._tick_displacement = 0.5
	game._previous_feet = Vector3.ZERO
	game._check_collisions()
	require(game._caught_active and not game._running, "measured Metro front collision")
	game._reset_run(true, 42)
	game._motor.x = 2.6
	game._previous_feet = Vector3(2.6,0,0)
	game._spawn_obstacle(1,"train",0)
	game._tick_displacement = 0.0
	game._check_collisions()
	require(game._running and not game._caught_active, "adjacent lane clears train envelope")
	game._reset_run(true,42)
	game._motor.x = 0.94
	game._motor.slide_ticks = 30
	game._previous_slide_ticks = 31
	game._previous_feet = Vector3(0.94,0,0)
	game._tick_displacement = 0.5
	game._spawn_obstacle(1,"high",0)
	game._check_collisions()
	require(game._caught_active and not game._running, "sliding through luggage side post is a hit")
	game._reset_run(true,42)
	game._distance = 18.0
	var wave := {"center":100.0,"blocked_lane":2,"safe_lane":1,"kind":"train","reward":"","approach_ratio":1.25}
	game._spawn_wave(wave)
	var moving: Dictionary = game._obstacles[-1]
	var moving_node := moving["node"] as Node3D
	var old_z := moving_node.position.z
	var track_z: float = game._track_segments[2].position.z
	require(is_equal_approx(old_z,-82.0*1.25),"moving train is spawned in its distance-relative coordinate")
	game._speed = 24.0
	game._tick_displacement = 24.0/60.0
	game._update_world(1.0/60.0)
	require(absf((moving_node.position.z-old_z)-0.5)<0.0001,"actual train travels faster than rail scroll")
	require(absf((game._track_segments[2].position.z-track_z)-0.4)<0.0001,"actual track scroll unchanged")
	var previous_relative: Vector3 = game._relative_feet(moving_node,true,1.25)
	require(absf(previous_relative.z + old_z)<0.0001,"sweep uses actual previous train position")
	game.queue_free()
	await process_frame
	print("runtime_contact_test failures=",failures)
	quit(0 if failures == 0 else 1)
