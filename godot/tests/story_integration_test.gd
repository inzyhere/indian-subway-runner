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
	require(game._story_panel.visible, "home shows story")
	require(game.MODEL_PLAYER.resource_path.ends_with("/quaternius/runner.glb"), "runner is the fleeing youth")
	require(game.MODEL_PURSUER.resource_path.ends_with("/quaternius/detective.glb"), "detective chases from behind")
	game._on_start_pressed()
	require(game._opening_active and not game._running and not game._story_panel.visible, "home starts animated opening once")
	require(game._voice_caption.text.begins_with("जासूस:"), "intro routed through voice captions")
	game._update_opening(game.OPENING_SECONDS)
	require(game._running and not game._opening_active, "opening transitions into chase")
	game._distance = 59.0
	game._story_voice.advance(10.0)
	for i in range(6):
		game._physics_process(1.0/60.0)
	require(game._voice_caption.text.begins_with("घोषणा:"), "platform PA triggered on route")
	game._gap = 0.0
	game._end_run()
	require(not game._running and game._start_button.visible, "caught state exposes retry")
	require(game._voice_caption.text.begins_with("जासूस:"), "catch preempts platform speech")
	game._chapter = 5
	game._on_start_pressed()
	require(game._opening_active and game._chapter == 1 and game._distance == 0.0, "retry resets run and chapter")
	require(game._gap == 8.0, "retry restores starting gap")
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
