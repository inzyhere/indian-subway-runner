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
	require(game._gap == 5.0, "actual position collides even though target lane is different")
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
	require(game._gap == 8.0,"actual lifted feet clear low barrier")
	game._reset_run(true)
	game._motor.slide_ticks = 30
	game._previous_slide_ticks = 31
	game._previous_feet = Vector3.ZERO
	game._tick_displacement = 0.5
	game._spawn_obstacle(1,"high", 0)
	game._check_collisions()
	require(game._gap == 8.0,"ground slide clears overhead volume")
	game._reset_run(true)
	game._motor.slide_ticks = 37
	game._previous_slide_ticks = 38
	game._previous_feet = Vector3.ZERO
	game._tick_displacement = 0.5
	game._spawn_obstacle(1,"high",0)
	game._check_collisions()
	require(game._gap == 5.0,"entering slide is not prematurely treated as low")
	game._reset_run(true, 42)
	game._spawn_obstacle(1, "train", -7.7)
	game._tick_displacement = 0.5
	game._previous_feet = Vector3.ZERO
	game._check_collisions()
	require(game._gap == 5.0, "full measured car front collision, not old half-length")
	game._reset_run(true, 42)
	game._spawn_obstacle(1, "metro", -7.25)
	game._tick_displacement = 0.5
	game._previous_feet = Vector3.ZERO
	game._check_collisions()
	require(game._gap == 5.0, "measured Metro front collision")
	game._reset_run(true, 42)
	game._motor.x = 2.5
	game._previous_feet = Vector3(2.5,0,0)
	game._spawn_obstacle(1,"train",0)
	game._tick_displacement = 0.0
	game._check_collisions()
	require(game._gap == 8.0, "adjacent lane clears train envelope")
	game._reset_run(true,42)
	game._motor.x = 0.94
	game._motor.slide_ticks = 30
	game._previous_slide_ticks = 31
	game._previous_feet = Vector3(0.94,0,0)
	game._tick_displacement = 0.5
	game._spawn_obstacle(1,"high",0)
	game._check_collisions()
	require(game._gap == 5.0, "sliding through luggage side post is a hit")
	game.queue_free()
	await process_frame
	print("runtime_contact_test failures=",failures)
	quit(0 if failures == 0 else 1)
