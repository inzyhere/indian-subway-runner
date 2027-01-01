extends SceneTree
## Captures the real game scene and actual UI callbacks, with a deterministic
## in-memory QA wallet. No user progress or real payment is touched.
var game:Node
var screenshots:=""

func _initialize()->void:
	call_deferred("_run")

func frames(count:int)->void:
	for i in range(count):
		await process_frame

func wait_story_elapsed(seconds:float)->void:
	for i in range(900):
		if game._opening_elapsed>=seconds and game._opening_active:return
		assert(game._opening_active,"Opening ended before planned story witness")
		await process_frame
	assert(false,"Story witness timed out")

func wait_running()->void:
	for i in range(1200):
		if game._running and not game._opening_active:return
		await process_frame
	assert(false,"Gameplay handoff timed out")

func press_button(parent:Node,label:String)->void:
	var button:=parent.find_child(label,true,false) as Button
	assert(is_instance_valid(button) and button.is_visible_in_tree() and not button.disabled,"Missing or disabled real button "+label)
	button.pressed.emit()

func find_text_button(parent:Node,prefix:String)->Button:
	if parent is Button and (parent as Button).text.begins_with(prefix) and (parent as Button).is_visible_in_tree() and not (parent as Button).disabled:
		return parent as Button
	for child in parent.get_children():
		var b:=find_text_button(child,prefix)
		if b!=null:
			return b
	return null

func back_from_page()->void:
	game._arcade_menu.close_requested.emit()
	await frames(10)
	assert(game._ui_flow.shell.current_screen()=="home")

func witness(name:String)->void:
	print("JOURNEY ",name)
	if DisplayServer.get_name()!="headless" and not screenshots.is_empty():
		await RenderingServer.frame_post_draw
		var img:=root.get_texture().get_image()
		assert(img!=null and not img.is_empty())
		assert(img.save_png(screenshots.path_join("journey_"+name+".png"))==OK)

func _run()->void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--journey-dir="):
			screenshots=arg.trim_prefix("--journey-dir=")
	if not screenshots.is_empty():
		DirAccess.make_dir_recursive_absolute(screenshots)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.progress_persistence_enabled=false
	root.add_child(game)
	await frames(8)
	var shell:Control=game._ui_flow.shell
	var menu:Control=game._arcade_menu
	var hud:Control=game._ui_flow.hud
	var uid:int=shell.get_instance_id()
	var player_id:int=game._player.get_instance_id()
	# Deliberate QA-only earned inventory to exercise real transactions.
	var data:Dictionary=game._progress_data.duplicate(true)
	data["coins_total"]=1250
	data["coins_wallet"]=1250
	data["skin_tokens"]=1
	data["headstarts"]=1
	assert(game._progress.commit(data))
	game._progress_data=game._progress.data
	game._refresh_progress_status()
	await frames(30)
	assert(shell.current_screen()=="home" and shell.is_visible_in_tree())
	await witness("01_home")
	press_button(shell,"Missions")
	await frames(44)
	assert(menu.current=="missions" and menu.is_visible_in_tree())
	await witness("02_missions")
	await back_from_page()
	press_button(shell,"BestRecords")
	await frames(44)
	assert(menu.current=="records" and menu.is_visible_in_tree())
	await witness("03_records")
	await back_from_page()
	press_button(shell,"Characters")
	await frames(45)
	assert(menu.current=="characters" and menu._preview_actor!=null)
	await witness("04_characters_classic")
	press_button(menu,"NextRunner")
	await frames(30)
	assert(menu._preview_id!="classic")
	await witness("04a_character_carousel")
	press_button(menu,"PreviousRunner")
	await frames(20)
	assert(menu._preview_id=="classic")
	# Real swipe/navigation of all added unique playable identities. Existing
	# Inzy outfits are still accessible; six base identities have witnesses.
	var identity_witnesses:=0
	for i in range(8):
		press_button(menu,"NextRunner")
		await frames(18)
		var id:String=menu._preview_id
		if id in ["aarav","meera","anaya","kabir","kavya"]:
			await witness("04b_"+id)
			identity_witnesses+=1
	assert(identity_witnesses==5)
	press_button(menu,"NextRunner")
	await frames(20)
	assert(menu._preview_id=="classic")
	var preview:=find_text_button(menu,"PREVIEW")
	assert(preview!=null)
	preview.pressed.emit()
	for i in range(25):
		var event:=InputEventMouseMotion.new()
		event.relative=Vector2(4.5,0)
		event.button_mask=MOUSE_BUTTON_MASK_LEFT
		menu._on_preview_input(event)
		await frames(1)
	await witness("05_character_turntable")
	# Real catalogue action (not a direct save mutation). Scroll to the row
	# before the press; the preview and game use the actual female model.
	var meera:=menu.find_child("SelectSkin_meera",true,false) as Button
	assert(is_instance_valid(meera) and not meera.disabled)
	for ancestor in menu.find_children("*","ScrollContainer",true,false):
		(ancestor as ScrollContainer).ensure_control_visible(meera)
	await frames(25)
	press_button(menu,"SelectSkin_meera")
	await frames(45)
	assert(game._progress_data["selected_outfit"]=="meera")
	await witness("06_female_character")
	await back_from_page()
	press_button(shell,"Shop")
	await frames(35)
	assert(menu.current=="store" and menu.is_visible_in_tree())
	await witness("07_shop")
	var locked_skin:=menu.find_child("SelectSkin_metro",true,false) as Button
	assert(is_instance_valid(locked_skin) and not locked_skin.disabled)
	locked_skin.pressed.emit()
	await frames(12)
	assert(menu._confirm_overlay.visible)
	await witness("07a_unlock_confirmation")
	press_button(menu,"CancelPurchase")
	await frames(8)
	assert(not menu._confirm_overlay.visible)
	var upgrade:=find_text_button(menu,"UPGRADE")
	assert(upgrade!=null)
	upgrade.pressed.emit()
	await frames(6)
	assert(menu._confirm_overlay.visible and int(game._progress_data["magnet_level"])==0)
	press_button(menu,"AcceptPurchase")
	await frames(34)
	assert(int(game._progress_data["magnet_level"])==1)
	await witness("08_upgrade")
	var token:=find_text_button(menu,"1 TOKEN")
	assert(token!=null)
	token.pressed.emit()
	await frames(6)
	assert(menu._confirm_overlay.visible and int(game._progress_data["skin_tokens"])==1)
	press_button(menu,"AcceptPurchase")
	await frames(24)
	assert(int(game._progress_data["skin_tokens"])==0 and game._progress_data["selected_outfit"]!="classic")
	await back_from_page()
	press_button(shell,"Settings")
	await frames(45)
	assert(shell.current_screen()=="settings" and shell.is_visible_in_tree())
	await witness("09_settings")
	var bgm:=shell.find_child("Music",true,false) as CheckButton
	var effects:=shell.find_child("Effects",true,false) as CheckButton
	bgm.button_pressed=false
	effects.button_pressed=true
	await frames(24)
	assert(not game._progress_data["music"] and game._progress_data["effects"])
	await witness("10_bgm_off")
	bgm.button_pressed=true
	effects.button_pressed=false
	await frames(24)
	assert(game._progress_data["music"] and not game._progress_data["effects"])
	await witness("11_sfx_off")
	effects.button_pressed=true
	var voice:CheckButton=shell._preference_controls["voices"]
	voice.button_pressed=false
	await frames(12)
	assert(not game._progress_data["voices"] and game._progress_data["effects"])
	var music_slider:HSlider=shell._preference_controls["music_volume"]
	music_slider.value=60
	music_slider.drag_ended.emit(true)
	var quality:OptionButton=shell._preference_controls["graphics_quality"]
	quality.select(0)
	quality.item_selected.emit(0)
	var language:OptionButton=shell._preference_controls["subtitles"]
	language.select(1)
	language.item_selected.emit(1)
	await frames(12)
	assert(game._progress_data["music_volume"]==60 and game._progress_data["graphics_quality"]=="low" and game._progress_data["subtitles"]=="english")
	await witness("11a_preferences")
	voice.button_pressed=true
	quality.select(1)
	quality.item_selected.emit(1)
	var scroll:=shell.find_child("SettingsScroll",true,false) as ScrollContainer
	scroll.ensure_control_visible(shell.find_child("Credits",true,false))
	await frames(4)
	press_button(shell,"Credits")
	await frames(42)
	assert(shell.current_screen()=="credits")
	await witness("12_credits")
	assert(shell.handle_back())
	await frames(5)
	press_button(shell,"PrimaryAction")
	await frames(15)
	assert(shell.current_screen()=="home")
	press_button(shell,"Characters")
	await frames(20)
	press_button(menu,"SelectSkin_meera")
	await frames(12)
	assert(game._progress_data["selected_outfit"]=="meera")
	await back_from_page()
	# Reproducible real route and ordinary first-time story sequence.
	game._run_seed=421337
	game._route.reset(421337)
	game._territory.reseed(421337)
	game._capture_witness_enabled=true
	press_button(shell,"TapToRun")
	await wait_story_elapsed(1.0)
	assert(game._opening_active and game._opening_full and not game._running)
	await witness("13_story_start")
	await wait_story_elapsed(2.9)
	assert(game._opening_active)
	await witness("13a_full_cinematic_characters")
	await wait_story_elapsed(4.98)
	assert(game._phone.holder==game._phone.Holder.RUNNER)
	await witness("14_owner_reaction")
	await wait_running()
	await frames(12)
	assert(game._running and hud.is_visible_in_tree())
	await witness("15_play")
	press_button(hud,"Pause")
	await frames(10)
	var frozen:float=game._distance
	await frames(42)
	assert(game._paused and is_equal_approx(game._distance,frozen))
	assert(shell.current_screen()=="pause")
	await witness("16_pause")
	press_button(shell,"PauseSettings")
	await frames(35)
	assert(game._paused and shell.current_screen()=="settings")
	await witness("17_pause_settings")
	scroll.ensure_control_visible(shell.find_child("Credits",true,false))
	await frames(4)
	press_button(shell,"Credits")
	await frames(32)
	assert(shell.current_screen()=="credits")
	await witness("18_pause_credits")
	assert(shell.handle_back())
	press_button(shell,"PrimaryAction")
	await frames(12)
	assert(game._paused and shell.current_screen()=="pause")
	press_button(shell,"PrimaryAction")
	await frames(65)
	assert(not game._paused and game._running and game._distance>frozen)
	await witness("19_resume")
	# Actual scripted pickup events for UI demonstration, not simulated lucky
	# natural route results. Collision pickup itself has separate actual tests.
	game._apply_powerup("magnet")
	await frames(56)
	assert(hud._magnet_panel.is_visible_in_tree())
	await witness("20_magnet")
	game._apply_powerup("gift")
	# Deliberate actual swept low-barrier contact, rather than direct finish.
	var prior_distance:float=game._distance
	game._spawn_obstacle(game._motor.lane,"low",0.0)
	game._previous_feet=Vector3(game._motor.x,game._motor.y+game._roof_floor,0)
	game._tick_displacement=0.0
	game._check_collisions()
	assert(game._caught_active and not game._running)
	await frames(13)
	await witness("21_caught_animation")
	await frames(45)
	assert(game._phone_recovered and game._distance==prior_distance)
	assert(not game._running and shell.current_screen()=="results" and game._progress_data["pending_boxes"].size()>0)
	await witness("22_game_over")
	press_button(shell,"OpenBox")
	await frames(55)
	assert(not game._progress_data["last_reveal"].is_empty() and not shell.can_leave())
	await witness("23_gift_reveal")
	press_button(shell,"AcknowledgeReward")
	await frames(20)
	assert(game._progress_data["last_reveal"].is_empty() and shell.can_leave())
	press_button(shell,"PrimaryAction")
	await frames(34)
	assert(game._opening_active and not game._opening_full and game._progress_data["story_seen"])
	await witness("24_replay_intro")
	await wait_running()
	assert(game._running and game._player.get_instance_id()==player_id and shell.get_instance_id()==uid)
	await witness("25_play_again")
	press_button(hud,"Pause")
	await frames(10)
	var before_restart_id:int=game._progress_run_id
	press_button(shell,"PauseRestart")
	await frames(15)
	assert(game._opening_active and game._progress_run_id>before_restart_id and not game._opening_full)
	await witness("26_pause_restart")
	await wait_running()
	assert(game._running and game._progress_run_id == before_restart_id + 1)
	press_button(hud,"Pause")
	await frames(8)
	press_button(shell,"ReturnHome")
	await frames(18)
	assert(shell.current_screen()=="home" and not game._running)
	press_button(shell,"ReplayStory")
	await frames(45)
	assert(game._opening_full and game._opening_active)
	await witness("27_replay_full")
	var replay_id:int=game._progress_run_id
	press_button(game._cinema_overlay,"SkipStory")
	await frames(15)
	assert(game._running and not game._opening_active and game._progress_run_id==replay_id)
	await witness("28_skip_to_run")
	game._prepare_capture_shutdown()
	game.set_process(false)
	game.set_physics_process(false)
	game._juice.reset()
	await frames(12)
	# Fixed-FPS capture can outrun the asynchronous audio mixer. Drain real wall-time.
	OS.delay_msec(250)
	game.hide()
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
	game.queue_free()
	await frames(5)
	OS.delay_msec(200)
	game=null
	print("ARCADE_FULL_JOURNEY_PASS 37 stages real game and UI")
	call_deferred("quit")
