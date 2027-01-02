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
	# Seven seconds without another collision rearms a first-stumble, rather
	# than secretly giving the player one lifetime strike for the entire run.
	prepare(game)
	game._spawn_obstacle(2,"train",0.0)
	game._move_lane(1)
	for i in range(14):
		if game._running: game._physics_process(STEP)
	require(game._running and game._stumble_recovery>0.0,"recovery test starts after first side scrape")
	for i in range(440): game._physics_process(STEP)
	require(game._running and game._stumble_recovery<=0.0,"seven-second recovery expires while running")
	game._spawn_obstacle(2,"train",0.0)
	game._move_lane(1)
	for i in range(14):
		if game._running: game._physics_process(STEP)
	require(game._running and game._stumble_recovery>0.0,"next side scrape after recovery is a fresh first stumble")
	# All scripted train bodies, including a bridge/course consist, should
	# permit precisely one clean side scrape, not suppress bridge collisions.
	for kind:String in ["train","metro","engine","coach","ramp_coach","moving_coach","consist"]:
		prepare(game)
		game._spawn_obstacle(2,kind,-3.0)
		game._move_lane(1)
		for i in range(14):
			if game._running: game._physics_process(STEP)
		require(game._running and game._stumble_recovery>6.0,"side zone remains recoverable: "+kind)
	prepare(game)
	game._spawn_obstacle(2,"consist",-12.0,1.0,true)
	game._move_lane(1)
	for i in range(14):
		if game._running: game._physics_process(STEP)
	require(game._running and game._stumble_recovery>6.0,"climbable consist body side receives stumble")
	# The old run-time allocation produced a visible first-use hitch.
	var initial_vignette:ColorRect=game._stumble_vignette
	require(is_instance_valid(initial_vignette) and initial_vignette.modulate.a>=0.0,"vignette already allocated")
	prepare(game)
	require(game._stumble_vignette==initial_vignette and is_zero_approx(initial_vignette.modulate.a),"vignette reset without allocation")
	# Hold score constant/high and validate the actual intro launch branch.
	game._speed=game.OpeningMotion.ENTRY_SPEED
	game._score=8000.0
	for i in range(600): game._physics_process(STEP)
	require(game._running and game._speed>9.44 and game._speed<9.52,"ten seconds into genuine launch is still onboarding")
	for i in range(900): game._physics_process(STEP)
	require(game._running and game._speed>=17.98 and game._speed<=18.01,"entry reaches cruise at 25 seconds total")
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
	# Natural warmup can no longer be certified solely with an empty route:
	# exercise the real short story handoff, first jump/roll, coach-chain
	# roof transfer and bridge wave under the slower speed curve.
	game._go_home()
	game._capture_witness_enabled=true
	game._reset_run(false,421337)
	game._show_story(1)
	game._start_story_intro(421337,"short")
	game._skip_story_intro()
	for i in range(2100):
		if not game._running: break
		game._physics_process(STEP)
	require(game._running and game._capture_low_cleared and game._capture_high_cleared and game._capture_roof_transfer and game._distance>450.0,"authentic 35s warmup route retains safe jump, roll and roof transfer")
	game._prepare_capture_shutdown()
	game.queue_free()
	await process_frame
	print("V8_PHYSICS_CONTRACT checks=",checks," failures=",failures," restart_ms=",reset_ms)
	quit(0 if failures==0 else 1)
