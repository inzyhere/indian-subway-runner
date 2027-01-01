extends SceneTree
var failures := 0
var output_dir := ""
func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-ui-dir="):
			output_dir=arg.trim_prefix("--capture-ui-dir=")
	call_deferred("_run")
func require(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",detail)
func frame(name: String) -> void:
	await create_timer(0.30).timeout
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		if not output_dir.is_empty():
			DirAccess.make_dir_recursive_absolute(output_dir)
			var image := root.get_texture().get_image()
			if image != null:
				image.save_png(output_dir.path_join("ui_"+name+".png"))
func _run() -> void:
	var game: Node = (load("res://main.tscn") as PackedScene).instantiate()
	game.progress_persistence_enabled=false
	root.add_child(game)
	game.set_physics_process(false)
	require(game._ui_flow.shell.is_visible_in_tree() and game._ui_flow.shell.current_screen()=="home" and not game._story_panel.is_visible_in_tree() and game._music.playing and game._music.stream is AudioStreamOggVorbis,"home has genuine repeating background music")
	require(game._music.stream.loop and game._field_audio._station.playing,"music and field ambience loop in home")
	game._progress_data["coins_total"]=400
	game._progress_data["coins_wallet"]=400
	game._refresh_progress_status()
	await frame("home")
	var shell:Control = game._ui_flow.shell
	var origin: Dictionary = game.StationVariants.ROWS[game._generation.station]
	require(shell._station.text == origin.name and shell._station_local.text == origin.hindi,"bilingual sign uses active station")
	shell._runner_shortcut.pressed.emit()
	require(game._arcade_menu.current=="characters" and game._arcade_menu.is_visible_in_tree() and not game._ui_flow.shell.is_visible_in_tree() and game._music.playing,"characters overlay preserves music")
	await frame("characters")
	var enter := InputEventKey.new()
	enter.keycode=KEY_ENTER
	enter.pressed=true
	game._unhandled_input(enter)
	require(not game._running,"menu cannot start a run implicitly")
	game._open_arcade("store")
	await frame("store")
	game._arcade_menu.purchase_requested.emit("metro")
	require(game._progress_data["coins_wallet"]==300 and game._progress_data["selected_outfit"]=="metro","real outfit purchase uses earned wallet")
	game._arcade_menu.purchase_requested.emit("metro")
	require(game._progress_data["coins_wallet"]==300,"duplicate tap cannot double-debit")
	game._open_arcade("characters")
	await frame("characters_metro")
	game._open_arcade("records")
	await frame("records")
	game._go_home()
	await frame("home_return")
	require(game._ui_flow.shell.current_screen()=="home" and game._ui_flow.shell.is_visible_in_tree() and not game._arcade_menu.visible and game._music.playing,"smooth return home preserves loop")
	game._open_home_settings()
	require(game._ui_flow.shell.current_screen()=="settings" and game._ui_flow.shell.is_visible_in_tree() and not game._pause_panel.is_visible_in_tree() and not game._pause_home_button.visible,"home settings no in-run quit action")
	await frame("settings")
	game._set_audio_setting("music",false)
	require(not game._music.playing,"music setting respects user's mute")
	game._set_audio_setting("music",true)
	require(game._music.playing,"enable resumes real track")
	game._close_menu()
	game._begin_chase(42)
	require(game._music.playing,"run uses the same musical layer")
	var captions:Label = game._ui_flow.captions
	game._progress_data["subtitles"]="english"
	game._ui_flow.set_caption("Run!")
	require(captions.visible and captions.get_theme_font("font")==shell.Style.BODY_FONT,"use a Latin font for English")
	game._progress_data["subtitles"]="hindi"
	game._ui_flow.set_caption("रुको!")
	require(captions.visible and captions.get_theme_font("font")==shell.Style.HINDI_FONT,"switch to the Devanagari font for Hindi")
	game._progress_data["subtitles"]="off"
	game._ui_flow.set_caption("")
	game._set_paused(true)
	require(game._music.playing and not game._music.stream_paused,"in-game pause leaves music while freezing world")
	await frame("pause")
	game._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	require(game._music.stream_paused,"Android background pauses music")
	game._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	require(game._paused and not game._music.stream_paused,"foreground never resumes gameplay automatically")
	game._set_paused(false)
	game._score=321
	game._distance=197
	game._coin_count=12
	game._end_run()
	require(game._ui_flow.shell.current_screen()=="results" and game._ui_flow.shell.is_visible_in_tree() and not game._arcade_menu.visible and game._music.playing,"results show real game completion and continuous music")
	await frame("results")
	game._go_home()
	await frame("end_home")
	game._open_home_settings()
	require(shell._settings_replay.visible and game._home_settings,"Replay Story accessible in actual home settings")
	shell._settings_replay.pressed.emit()
	require(not game._home_settings and game._opening_active,"Settings Replay closes settings and starts real full story")
	# Replay just started the real opening audio. Freeze updates first so
	# _process cannot re-admit an ambience stream after shutdown. Drain
	# all pooled audio, including the AudioManager and train sources, while
	# the asynchronous mixer and the scene tree are still alive.
	game.set_process(false)
	game.set_physics_process(false)
	game._prepare_capture_shutdown()
	await create_timer(0.30).timeout
	game.queue_free()
	await process_frame
	await create_timer(0.10).timeout
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
	print("arcade_flow_integration_test failures=",failures)
	quit(0 if failures==0 else 1)
