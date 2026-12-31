extends SceneTree
const Motor=preload("res://scripts/player/runner_motor.gd")
const Support=preload("res://scripts/player/support_solver.gd")
const STEP:=1.0/60.0
var checks:=0
var failures:=0
func _initialize()->void:
	call_deferred("_run")
func require(ok:bool,message:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",message)
func prepare(game:Node)->void:
	game._reset_run(true,421337)
	game._tutorial_spawned=true
	game._route.reset(421337,10000.0)
	game._pa_pending=false
func _run()->void:
	# Isolated roof-edge support: coyote use is a one-shot jump, not support.
	var floor=[{"id":0,"h0":0.0,"h1":0.0,"enter":0.0,"exit":1.0}]
	var support:=Support.new()
	support.reset(3.2,12)
	for i in range(7): support.step(STEP,floor)
	require(not support.grounded and support.can_jump(),"real roof edge permits brief coyote")
	var y:=support.y
	support.step(STEP,floor,true)
	require(support.y>y and support.vy>0.0 and not support.can_jump(),"coyote jump once, no fictitious support")
	support.reset(3.2,12)
	for i in range(11): support.step(STEP,floor)
	require(not support.can_jump(),"coyote expires after 0.15s")
	var game:Node=(load("res://main.tscn") as PackedScene).instantiate()
	game.progress_persistence_enabled=false
	game.presentation_audio_enabled=false
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	for direction:int in [-1,1]:
		prepare(game)
		game._spawn_obstacle(1+direction,"consist",-8.0)
		var train:Node3D=game._obstacles.back()["node"]
		game._move_lane(direction)
		for i in range(12): game._physics_process(STEP)
		require(game._running and game._stumble_recovery>6.0,"first side scrape remains live direction="+str(direction))
		require(game._motor.lane==1 and absf(game._motor.x-train.position.x)>1.38,"bounce to previous lane and no overlap")
		require(game._gap<2.0 and game._camera_shake>0.0,"pursuer surges, visible impact")
		for i in range(18): game._physics_process(STEP)
		game._move_lane(direction)
		for i in range(12):
			if game._running: game._physics_process(STEP)
		require(game._caught_active and not game._running,"second side scrape terminal, same train")
		require(game._last_contact_metal,"second scrape records metal")
	prepare(game)
	game._speed=18.0
	game._score=1200.0
	for i in range(30): game._physics_process(STEP)
	require(absf(game._speed-18.0)<0.001,"warm-up holds pace despite high score")
	game._run_elapsed=25.0
	for i in range(60): game._physics_process(STEP)
	require(game._speed>18.015 and game._speed<18.025,"post-warmup acceleration capped to .02 units/s")
	require(game.score_speed_target(1100.0)==19.0 and game.score_speed_target(1e6)==36.0,"linear score target and hard cap")
	require(game._juice.target_fov(18.0)==60.0 and game._juice.target_fov(36.0)==86.0,"speed-scaled FOV")
	var original_node:Node=game._player
	var before:=Time.get_ticks_msec()
	prepare(game)
	var reset_ms:=Time.get_ticks_msec()-before
	require(game._player==original_node and reset_ms<2000,"in-place warm restart; actual host ms="+str(reset_ms))
	game._prepare_capture_shutdown()
	game.queue_free()
	await process_frame
	print("V8_PHYSICS_CONTRACT checks=",checks," failures=",failures," restart_ms=",reset_ms)
	quit(0 if failures==0 else 1)
