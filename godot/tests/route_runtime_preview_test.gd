extends SceneTree
var failures := 0
func _initialize() -> void:
	call_deferred("_run")
func require(ok:bool,message:String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",message)
func _run()->void:
	var game:Node=(load("res://main.tscn") as PackedScene).instantiate()
	game.presentation_audio_enabled=false
	game.progress_persistence_enabled = false
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	game._capture_witness_enabled=true
	game._begin_chase(421337)
	require(absf(game._camera_base.y-4.8)<0.01 and absf(game._camera_base.z-6.8)<0.01, "new closer chase camera")
	require(game._camera.near >= 0.25, "near clip avoids tiny wire/fixture intersections")
	# Maximum-speed obstacle remains inside actual camera frustum 1.5 seconds ahead.
	require(game._camera.is_position_in_frustum(Vector3(0,1.0,-54.0)), "maximum-speed obstacle preview remains in camera frustum")
	var trains_seen := 0
	var max_train_id := -1
	var metro_seen := false
	var express_seen := false
	var engine_seen := false
	var consist_seen := false
	for tick in range(1800):
		game._physics_process(1.0/60.0)
		for entry in game._obstacles:
			var id := int(entry["id"])
			var kind := String(entry["kind"])
			engine_seen = engine_seen or kind=="engine"
			consist_seen = consist_seen or kind=="consist"
			if kind in ["train", "metro"] and id > max_train_id:
				trains_seen += 1
				max_train_id=id
				metro_seen = metro_seen or kind == "metro"
				express_seen = express_seen or kind == "train"
		if tick%60==0:
			await process_frame
	require(game._running,"witness keeps real main-scene run active")
	require(game.score_speed_target(0.0)<game.score_speed_target(1200.0) and game.score_speed_target(1200.0)<game.score_speed_target(8000.0), "score increases speed target until bounded cap")
	require(game._capture_demo_jump and game._capture_demo_slide,"witness exercises both original action poses")
	require(game._capture_low_cleared and game._capture_high_cleared and game._capture_pursuer_action and game._capture_roll_seen,"actual hurdle passes, original roll and delayed pursuit action")
	require(game._distance>=500.0,"30 simulated seconds covered actual route")
	require(game._gap>=8.0,"capture did not lose chase gap")
	require(trains_seen>=2 and metro_seen and express_seen,"both measured real rail cars generated in game")
	require(game._capture_roof_transfer,"actual adjacent coach roof landing")
	require(game._capture_seen_roof and game._capture_roof_ticks > 25,"real runner spends time on actual train roof")
	require(game._coin_count>0,"witness collects safe trail")
	require(engine_seen and consist_seen,"both new rolling stock classes")
	require(game._bridge_phase==4 and game._bridge_ticks>5,"actual bridge ascent and return to roof")
	require(game._bridge_coins>0 and game._roof_coins>0,"actual bridge and train roof currency collected")
	print("TRAVERSAL_TEST phase=",game._bridge_phase," ticks=",game._bridge_ticks," coins=",game._bridge_coins," roof=",game._roof_coins)
	game._motor.x = 2.6
	game._motor.lane = 2
	for tick in range(20):
		game._update_player(1.0/60.0)
	require(game._camera.position.x > 1.0, "camera tracks outer lane")
	print("route_runtime_preview_test failures=",failures," distance=",game._distance," gap=",game._gap," trains=",trains_seen," coins=",game._coin_count)
	game.queue_free()
	await process_frame
	quit(0 if failures==0 else 1)
