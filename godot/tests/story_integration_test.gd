extends SceneTree
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func require(ok: bool, explanation: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", explanation)

func _run() -> void:
	var game: Node = (load("res://main.tscn") as PackedScene).instantiate()
	game.presentation_audio_enabled = false
	game.progress_persistence_enabled = false
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.set_physics_process(false)
	require(game._ui_flow.shell.current_screen()=="home" and game._ui_flow.shell.is_visible_in_tree() and not game._story_panel.is_visible_in_tree(), "home shows live story world with floating modern title")
	require(game._skin_manager.actor(game._progress.selected_runner())==game._player_body, "actual prewarmed selected model")
	require(game._owner_manager.actor(game._selected_owner)==game._pursuer and game._selected_owner!="classic", "owner actor chases from behind")
	# Capture CLI is initialized after the authored home course. Verify the
	# witness detects the real visible Metro without respawning the course.
	require(not game._capture_seen_metro, "capture witness initially inactive")
	var opening_stock_count: int = game._obstacles.size()
	game._capture_witness_enabled = true
	game._observe_capture_opening_stock()
	require(game._capture_seen_metro and game._capture_seen_moving_train, "capture observes actual prewarmed Metro and approaching stock")
	require(game._obstacles.size() == opening_stock_count, "capture observation never respawns stock")
	game._capture_witness_enabled = false
	# This regression covers the existing returning-player short story.
	var returning:Dictionary=game._progress_data.duplicate(true)
	returning["story_seen"]=true
	require(game._progress.commit(returning),"returning-player preference fixture")
	game._progress_data=game._progress.data
	var before_camera: Vector3 = game._camera.position
	var before_runner: Vector3 = game._player.position
	var before_pursuer: Vector3 = game._pursuer.position
	var parked: Node3D = game._obstacles[0]["node"]
	var parked_start: Vector3 = parked.position
	var original_id := parked.get_instance_id()
	game._on_start_pressed()
	require(game._camera.position.is_equal_approx(before_camera) and game._player.position.is_equal_approx(before_runner) and game._pursuer.position.is_equal_approx(before_pursuer),"play keeps the exact home scene without a teleport")
	require(game._opening_active and not game._running and not game._story_panel.visible, "home starts animated opening once")
	require(game._voice_caption.text.begins_with("फोन का मालिक"), "intro routed internally")
	require(not game._voice_caption.visible and not game._status_label.visible,"no subtitle or instruction strip over intro")
	require(is_instance_valid(game._inzy_expression), "Inzy expression modifier attached to original rig")
	var start_segment: Vector3 = game._track_segments[0].position
	for tick in range(143):
		game._physics_process(1.0/60.0)
		if tick == 83:
			require(game._inzy_expression.head_yaw > 0.2, "defiant glance occurs during launch")
	require(game._opening_active and game._player.position.z < -2.0,"runner travels through a stationary world before gameplay")
	require(game._track_segments[0].position.is_equal_approx(start_segment),"opening scenery does not move under stationary feet")
	require(parked.position.is_equal_approx(parked_start),"parked car remains present and stationary during launch")
	var previous_car_relative: Vector3 = parked.position-game._camera.position
	var previous_relative: Vector3 = game._track_segments[0].position-game._camera.position
	var previous_chase: Vector3 = game._pursuer.position-game._player.position
	var before_speed: float = game._speed
	game._physics_process(1.0/60.0)
	require(game._running and not game._opening_active, "opening transitions into chase")
	require(absf(game._inzy_expression.head_yaw) < 0.001,"expression blends back to neutral before gameplay")
	require(not game._voice_caption.visible and not game._status_label.visible,"no running subtitles or status text")
	require(absf(game._player.position.z)<0.001,"floating origin rebased onto the player")
	require((game._track_segments[0].position-game._camera.position).distance_to(previous_relative)<0.12,"camera/scenery relation continuous across handoff")
	require((game._pursuer.position-game._player.position).distance_to(previous_chase)<0.12,"actor separation continuous across handoff")
	require(parked.get_instance_id()==original_id and (parked.position-game._camera.position).distance_to(previous_car_relative)<0.12,"existing car remains continuous across origin handoff")
	require(absf(game._speed-before_speed)<0.1 and game._speed<game.START_SPEED,"handoff preserves measured velocity, not full-speed teleport")
	game._physics_process(1.0/60.0)
	require(game._speed>before_speed and game._speed-before_speed<0.2,"first interactive frame accelerates continuously")
	game._distance = 59.0
	game._story_voice.advance(10.0)
	require(game._story_voice.play_event("incoming_train"),"urgent warning before PA")
	for i in range(30):
		game._physics_process(1.0/60.0)
	require(game._pa_pending and game._story_voice.active_id=="incoming_train","higher-priority warning defers PA instead of dropping it")
	game._story_voice.advance(10.0)
	game._physics_process(1.0/60.0)
	require(not game._pa_pending and game._story_voice.active_id=="platform_seven" and not game._voice_caption.text.is_empty(), "deferred genuine PA triggers after warning")
	var frozen:float=game._distance
	var score:float=game._score
	var runs:int=game._progress_data["runs"]
	game._hit_obstacle()
	require(game._caught_active and not game._running and game.run_phase()==game.RunPhase.CAUGHT_ANIMATION,"first genuine impact latches caught immediately")
	require(game._progress_data["runs"]==runs+1,"receipt persisted once at first impact")
	game._hit_obstacle()
	game._set_paused(true)
	game._physics_process(1.0/60.0)
	require(game._caught_elapsed==0.0 and game._distance==frozen,"paused caught state freezes animation and world")
	game._set_paused(false)
	for tick in range(54): game._physics_process(1.0/60.0)
	require(game._phone_recovered and game._phone.holder==game._phone.Holder.OWNER,"phone recovered by owner after caught presentation")
	require(game._distance==frozen and game._score==score and game._progress_data["runs"]==runs+1,"catch presentation does not add movement, score or a second receipt")
	require(not game._running and game._ui_flow.shell.current_screen()=="results" and game._ui_flow.shell.is_visible_in_tree(), "caught state exposes retry")
	require(game._story_voice.active_id=="caught" and not game._voice_caption.text.is_empty(), "catch preempts platform speech")
	game._chapter = 5
	var original_runner:int=game._player.get_instance_id()
	var next_run:int=game._progress_data["next_run_id"]
	var replay_start:=Time.get_ticks_msec()
	game._ui_flow.shell.play_again_requested.emit()
	var replay_ms:=Time.get_ticks_msec()-replay_start
	require(not game._opening_active and game._running and game._chapter == 1 and game._distance == 0.0 and replay_ms<2000, "Play Again immediately enters responsive chase, host ms="+str(replay_ms))
	var replay_id:int=game._progress_run_id
	game._ui_flow.shell.play_again_requested.emit()
	require(game._progress_run_id==replay_id and game._progress_data["next_run_id"]==next_run+1 and game._player.get_instance_id()==original_runner,"duplicate result signal cannot allocate another run or player")
	require(game._running and game._phone.holder==game._phone.Holder.RUNNER,"same-world replay transfers narrative phone")
	require(game._gap == 8.0 and not game._phone_recovered, "retry restores presentation-only chase distance and narrative state")
	game._story_voice.reset()
	game._music.stop()
	game._sfx.stop()
	game._music.stream = null
	game._sfx.stream = null
	await create_timer(0.15).timeout
	game.queue_free()
	await process_frame
	print("story_integration_test failures=", failures)
	quit(0 if failures == 0 else 1)
