extends SceneTree
const Store = preload("res://scripts/save/progress_store.gd")
var failures := 0
func _initialize() -> void:
	call_deferred("_run")
func require(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", message)
func _run() -> void:
	var base := "user://pause_test_%d" % Time.get_ticks_usec()
	var game: Node = (load("res://main.tscn") as PackedScene).instantiate()
	game.presentation_audio_enabled = false
	game._progress = Store.new(base)
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game._begin_chase(42)
	game._physics_process(1.0/60.0)
	var distance: float = game._distance
	game._gesture.enqueue("right")
	game._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	require(game._paused and game._ui_flow.shell.current_screen()=="pause" and game._ui_flow.shell.is_visible_in_tree() and not game._pause_panel.is_visible_in_tree() and not game._ui_flow.hud.is_visible_in_tree(), "Android pause presents explicit resume")
	for tick in range(120):
		game._physics_process(1.0/60.0)
	require(game._distance == distance and game._motor.lane == 1, "paused world and queued gesture canceled")
	game._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	require(game._paused, "app foreground does not implicitly resume the chase")
	game._set_audio_setting("music", false)
	require(not game._progress_data["music"], "music setting applied")
	game._set_paused(false)
	game._physics_process(1.0/60.0)
	require(not game._paused and game._distance > distance and game._motor.lane == 1, "explicit resume advances from frozen state")
	game._score = 99
	game._distance = 80
	game._coin_count = 4
	game._end_run()
	game._end_run()
	var actual: Dictionary = Store.new(base).load_progress()
	require(actual["runs"] == 1 and actual["best_score"] == 99 and actual["coins_total"] == 4 and not actual["music"], "run completed only once and setting retained")
	game._begin_chase(42)
	require(game._running and game._distance == 0.0 and game._progress_data["best_score"] == 99, "retry retains completed progress")
	if DisplayServer.get_name() != "headless":
		for frame in range(3):
			await RenderingServer.frame_post_draw
	game.queue_free()
	await process_frame
	if DisplayServer.get_name() != "headless":
		for frame in range(3):
			await RenderingServer.frame_post_draw
	for name in ["runner_progress_0.json","runner_progress_1.json","runner_progress_0.json.tmp","runner_progress_1.json.tmp"]:
		var path: String = base.path_join(name)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(base))
	print("pause_progress_integration_test failures=", failures)
	quit(0 if failures == 0 else 1)
