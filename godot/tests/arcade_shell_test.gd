extends SceneTree

const HUD = preload("res://scenes/ui/arcade_hud.tscn")
const MENU = preload("res://scenes/ui/arcade_shell.tscn")
var failures := 0
var audio_events: Array[Dictionary] = []
var preferences:Dictionary={}
var calls := {"pause":0, "start":0, "characters":0, "shop":0, "missions":0, "open":0, "ack":0, "play_again":0, "resume":0, "headstart":0, "settings":0, "records":0, "gifts":0, "home":0, "retry_save":0, "audio":0}

func _initialize() -> void:
	call_deferred("_run_test")

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func count(id: String) -> void:
	calls[id] = int(calls[id]) + 1

func _run_test() -> void:
	root.size = Vector2i(720,1280)
	var hud: Control = HUD.instantiate()
	var menu: Control = MENU.instantiate()
	root.add_child(hud)
	root.add_child(menu)
	hud.pause_requested.connect(func(): count("pause"))
	menu.start_requested.connect(func(): count("start"))
	menu.characters_requested.connect(func(): count("characters"))
	menu.shop_requested.connect(func(): count("shop"))
	menu.missions_requested.connect(func(): count("missions"))
	menu.open_box_requested.connect(func(): count("open"))
	menu.reward_acknowledged.connect(func(): count("ack"))
	menu.play_again_requested.connect(func(): count("play_again"))
	menu.resume_requested.connect(func(): count("resume"))
	menu.headstart_requested.connect(func(): count("headstart"))
	menu.gifts_requested.connect(func(): count("gifts"))
	menu.settings_requested.connect(func(): count("settings"))
	menu.records_requested.connect(func(): count("records"))
	menu.home_requested.connect(func(): count("home"))
	menu.retry_save_requested.connect(func(): count("retry_save"))
	menu.audio_setting_changed.connect(func(key,enabled):
		audio_events.append({"key":key,"enabled":enabled})
		count("audio"))
	menu.preference_changed.connect(func(key,value): preferences[key]=value)
	await process_frame
	await process_frame
	var top: HBoxContainer = hud.get_node("SafeArea/TopRow")
	var left: VBoxContainer = top.get_node("LeftStack")
	var right: VBoxContainer = top.get_node("RightStack")
	var coin: Label = right.get_node("CoinPill/CoinValue")
	var magnet: PanelContainer = left.get_node("MagnetChip")
	var timer: ProgressBar = magnet.get_node("MagnetStack/Timer")
	hud.update_run(999999999, 2, 99999999)
	hud.update_magnet(6.25,10.0)
	await process_frame
	check(coin.text=="₹ 99999999", "Coin total projected")
	check(magnet.visible and is_equal_approx(timer.value,6.25), "Active timer reflects precise remaining")
	hud.update_context(44.5,0.25,2,4.0)
	check(hud.find_child("CompactTC",true,false)==null and hud._bonus_label.text=="BOOST 4s","Legacy pursuit and shield projections removed")
	check(left.get_node("Pause").focus_mode==Control.FOCUS_NONE,"Pause does not steal gameplay keyboard controls")
	check(left.get_global_rect().end.x <= right.get_global_rect().position.x, "HUD columns never overlap")
	check(right.get_global_rect().end.x <= hud.get_global_rect().end.x, "HUD stays within safe screen")
	hud.pulse_coins()
	await create_timer(0.24,true).timeout
	check(coin.scale.is_equal_approx(Vector2.ONE), "Coin tween returns to resting scale")
	var journal := {"best_distance_m":831,"best_score":3900,"coins_total":925,"runs":4}
	hud.set_mission(journal)
	hud.update_context(908.5,0.0)
	check(hud._goal_bar.value==908 and hud._goal_bar.max_value==1000, "distance uses current run, never adds old personal best")
	hud.update_context(1001.0,0.0)
	check(hud._goal_text.text=="GOAL REACHED" and journal.best_distance_m==831,"a preview of a goal never commits progress")
	journal.best_distance_m=1200
	hud.set_mission(journal)
	hud.update_run(4170,1,10)
	hud.update_context(10,0)
	check(hud._goal_bar.value==4170 and hud._goal_bar.max_value==5000,"score goal follows current score")
	journal.best_score=5000
	hud.set_mission(journal)
	hud.update_context(10,0)
	check(hud._goal_bar.value==935 and journal.coins_total==925,"lifetime coins add this run only once")
	journal.coins_total=1000
	hud.set_mission(journal)
	check(not hud._goal_panel.visible,"no in-run goal for an uncommitted finish")
	hud.update_magnet(0.0,10.0)
	check(not magnet.visible,"Expired magnet hidden")
	left.get_node("Pause").pressed.emit()
	check(calls.pause==1,"Pause signal")
	menu.show_home(345,1234)
	var home: VBoxContainer = menu.get_node("SafeArea/Home")
	var bottom: GridContainer = home.get_node("BottomNavigation")
	await process_frame
	check(home.visible and not menu.get_node("ModalScrim").visible,"Title keeps live view readable")
	check(bottom.get_global_rect().end.y <= menu.get_global_rect().end.y,"Bottom nav within viewport")
	for id in ["missions","characters","shop"]:
		bottom.get_node(id.capitalize()).pressed.emit()
		check(calls[id]==1,"Navigation route: "+id)
	var run: Button=home.get_node("TapToRun")
	check(run.text=="TAP TO RUN" and root.gui_get_focus_owner()==run,"TAP TO RUN CTA receives safe initial keyboard focus")
	run.pressed.emit()
	check(calls.start==1,"Start signal")
	var headstart: Button = home.get_node("InventoryActions/Headstart")
	var gifts: Button = home.get_node("InventoryActions/Gifts")
	menu.set_pending_gifts(3)
	check(gifts.visible and gifts.text.contains("3"),"Gift inventory projected")
	gifts.pressed.emit()
	check(calls.gifts==1,"Gift inventory route")
	menu.set_pending_gifts(0)
	home.get_node("TopMetrics/BestRecords").pressed.emit()
	home.get_node("TopMetrics/Settings").pressed.emit()
	check(calls.records==1 and calls.settings==1,"Records and settings stay reachable")
	check(not headstart.visible, "Headstart hidden until available")
	menu.set_headstarts(2)
	check(headstart.visible and headstart.text.contains("2"), "Headstart inventory projected")
	headstart.pressed.emit()
	check(calls.headstart==1, "Headstart emits request only")
	menu.set_headstarts(0)
	menu.show_settings(true,false)
	var modal: Control = menu.get_node("SafeArea/Modal")
	var body: VBoxContainer = modal.get_node("SummaryCard/CardBody")
	var action: Button = body.get_node("PrimaryAction")
	var open: Button = body.get_node("OpenBox")
	var ack: Button = body.get_node("AcknowledgeReward")
	var go_home: Button = body.get_node("ReturnHome")
	var music: CheckButton = body.get_node("SettingsScroll/AudioSettings/Music")
	check(music.button_pressed and not go_home.visible,"Home settings controls")
	var sfx: CheckButton=body.get_node("SettingsScroll/AudioSettings/Effects")
	music.button_pressed = false
	check(calls.audio==1 and not sfx.button_pressed and audio_events.back()=={"key":"music","enabled":false},"Independent BGM preference")
	sfx.button_pressed = true
	check(calls.audio==2 and not music.button_pressed and audio_events.back()=={"key":"effects","enabled":true},"Independent SFX preference")
	var controls:Dictionary=menu._preference_controls
	for key:String in ["music_volume","effects_volume","voice_volume"]:
		var slider:=controls[key] as HSlider
		check(slider.get_theme_stylebox("slider").get_minimum_size().y>=16.0,"Visible volume track: "+key)
		check(slider.get_theme_stylebox("grabber_area").get_minimum_size().y>=12.0,"Visible volume fill: "+key)
	menu.refresh_preferences({"voices":true,"music_volume":40,"graphics_quality":"low","subtitles":"off","haptics":true})
	check(controls["music_volume"].value==40 and controls["graphics_quality"].selected==0,"new settings reflect saved preferences")
	controls["voices"].button_pressed=false
	controls["music_volume"].value=60
	controls["music_volume"].drag_ended.emit(true)
	controls["graphics_quality"].item_selected.emit(2)
	controls["subtitles"].item_selected.emit(1)
	controls["haptics"].button_pressed=false
	check(preferences=={"voices":false,"music_volume":60,"graphics_quality":"high","subtitles":"english","haptics":false},"new settings emit validated typed requests")
	check(body.get_node("SettingsScroll") is ScrollContainer,"settings scroll rather than overflowing")
	action.pressed.emit()
	check(calls.resume==1,"Settings Back signal")
	menu.show_pause(true,true)
	menu.set_pause_stats(4321,502.3,45,false)
	check(menu._score.text.contains("4321") and menu._summary.text.contains("502 m"), "pause shows actual run totals")
	check(go_home.visible and body.get_node("PauseSettings").visible,"Pause End Run & Home and Settings reachable")
	body.get_node("PauseSettings").pressed.emit()
	check(calls.settings==2,"Pause Settings uses authoritative navigation")
	menu.show_settings(false,true,"",true)
	check(action.text=="BACK TO PAUSE","Settings explicit paused return choice")
	body.get_node("SettingsScroll/AudioSettings/Credits").pressed.emit()
	check(menu.current_screen()=="credits" and body.get_node("CreditsBody").visible and not body.get_node("SettingsScroll/AudioSettings").visible,"Credits is its own screen")
	check(menu.handle_back() and menu.current_screen()=="settings" and calls.resume==1,"Credits Back returns to Settings without resume")
	check(not music.button_pressed and sfx.button_pressed,"Credits preserves toggle state")
	check(menu.handle_back() and calls.resume==2,"Settings Back requests authoritative paused return")
	menu.show_pause(false,true)
	check(menu.handle_back() and calls.resume==3,"Pause Back requests resume")
	menu.show_results(273.9, 19, true, 2)
	await process_frame
	check(not home.visible and modal.visible,"Result card replaces menu")
	check(body.get_node("Title").text=="PHONE RECOVERED" and body.get_node("NewBest").visible and open.visible,"Recovered phone summary + pending boxes")
	check(body.get_node("Summary").text.contains("274 m"),"Rounded distance")
	menu.set_save_failed(true)
	check(not menu.can_leave() and go_home.disabled and open.disabled,"Failed finish locks leave and gift")
	check(menu.handle_back() and calls.home==0,"Back cannot abandon failed receipt")
	open.pressed.emit()
	go_home.pressed.emit()
	action.pressed.emit()
	check(calls.open==0 and calls.home==0 and calls.retry_save==1 and calls.play_again==0,"Failed finish only permits retry")
	menu.set_save_failed(false)
	check(menu.can_leave() and not open.disabled,"Saved retry unlocks flow")
	open.pressed.emit()
	open.pressed.emit()
	action.pressed.emit()
	check(calls.play_again==0,"Run retry blocked during open transaction")
	await create_timer(0.45,true).timeout
	check(calls.open==1,"One open request despite double tap")
	menu.show_reward({"id":1,"kind":"coins","amount":1500},1)
	check(ack.visible and action.disabled and not open.visible and go_home.disabled and not menu.can_leave(),"Claimed reveal locks other actions")
	check(menu.handle_back() and calls.home==0,"Back cannot discard claimed reward")
	check(body.get_node("Reward").text=="₹ 1500 COINS!","Actual wallet reward projected")
	ack.pressed.emit()
	check(calls.ack==1,"Acknowledgement requested")
	menu.acknowledge_reward(false)
	check(not ack.disabled and action.disabled,"Failed acknowledge stays locked")
	ack.pressed.emit()
	menu.acknowledge_reward(true)
	check(calls.ack==2 and open.visible and not action.disabled,"Successful durable acknowledgement unlocks actions")
	# App-start recovery with an already claimed and unacknowledged box.
	menu.show_results(12.0,1,false,0)
	menu.show_reward({"id":2,"kind":"skin_tokens","amount":1},0)
	check(action.disabled and ack.visible,"Restored claim requires acknowledgement")
	menu.acknowledge_reward(true)
	check(not action.disabled and not open.visible,"No more gifts after acknowledgement")
	action.pressed.emit()
	check(calls.play_again==1,"Retry signal emitted without scene reload")
	menu.show_results(12,1,false,1)
	open.pressed.emit()
	await create_timer(0.45,true).timeout
	menu.show_reward({},1)
	check(open.visible and not open.disabled and not action.disabled,"Failed commit stays retryable")
	menu.show_gifts(2)
	check(body.get_node("Title").text=="MYSTERY BOXES" and not go_home.visible,"Inventory view has no fake result")
	action.pressed.emit()
	check(calls.home==1 and calls.play_again==1,"Gift view returns home rather than starts run")
	menu.hide()
	hud.show()
	await process_frame
	root.size = Vector2i(540,1200)
	hud.update_magnet(5.0,10.0)
	await process_frame
	await process_frame
	check(left.get_global_rect().end.x <= right.get_global_rect().position.x, "HUD separated at 540 logical width")
	hud.queue_free()
	menu.queue_free()
	await process_frame
	if failures==0:
		print("ARCADE_STORY_UI_PASS safe HUD, no pursuit meter, RUN, phone recovered, independent audio, nested credits/back, durable reward/retry")
	quit(0 if failures==0 else 1)
