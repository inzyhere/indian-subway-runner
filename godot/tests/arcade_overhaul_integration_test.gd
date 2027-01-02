extends SceneTree
const Store=preload("res://scripts/save/progress_store.gd")
var failures:=0
var checks:=0
func _initialize()->void:
	# V22Legacy exercises the former catalog on the supported migration path.
	# The V19 and map integration suites load the shipped manifest separately.
	var legacy_roster=preload("res://scripts/world/character_roster_v19.gd")
	legacy_roster._ready_checked=true
	legacy_roster._ready=false
	var legacy_map=preload("res://scripts/world/rail_chapter_catalog.gd")
	legacy_map._checked=true
	legacy_map._enabled=false
	call_deferred("_run")
func require(ok:bool,message:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",message)
func _run()->void:
	var game:Node=(load("res://main.tscn") as PackedScene).instantiate()
	game.presentation_audio_enabled=false
	game.progress_persistence_enabled=false
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	await process_frame
	var player_id:int=game._player.get_instance_id()
	var ui_id:int=game._ui_flow.shell.get_instance_id()
	var model_count:int=game._skin_bindings.size()
	require(model_count==9 and game._player_body==game._skin_manager.actor("classic"),"actual nine cached real runner GLB actors")
	require(game._ui_flow.shell.current_screen()=="home" and game._ui_flow.shell.is_visible_in_tree() and not game._story_panel.is_visible_in_tree(),"live title visible, old dark box gone")
	var starter:Dictionary=game._progress_data.duplicate(true)
	starter["coins_total"]=1200
	starter["coins_wallet"]=1200
	starter["skin_tokens"]=1
	starter["headstarts"]=1
	starter["story_seen"]=true # existing returning-player earned headstart flow
	require(game._progress.commit(starter),"test-only earned wallet fixture")
	game._progress_data=game._progress.data
	game._open_arcade("store")
	require(game._arcade_menu.current=="store" and not game._ui_flow.shell.is_visible_in_tree(),"actual shop page")
	game._upgrade_magnet_from_store()
	require(game._progress_data["magnet_level"]==1 and game._progress_data["coins_wallet"]==950,"trusted catalogue upgrade")
	game._redeem_skin_from_store("monsoon")
	require(game._progress_data["skin_tokens"]==0 and game._progress_data["selected_outfit"]=="monsoon","one token transaction")
	require(game._player_body==game._skin_manager.actor("monsoon"),"actual new garment activated")
	game._go_home()
	game._start_headstart()
	require(game._opening_active and game._progress_data["active_headstart"] and game._progress_data["headstarts"]==0,"earned headstart consumed")
	for i in range(144): game._physics_process(1.0/60.0)
	require(game._running and game._tutorial_spawned and game._score_multiplier()==2,"headstart intro and certified corridor")
	for i in range(120):
		game._physics_process(1.0/60.0)
	require(game._distance>5.0 and game._speed>18.0 and game._running,"headstart accelerates on real track")
	var lane:int=game._motor.lane
	game._spawn_powerup(lane,0.0,"magnet",game._roof_floor)
	game._check_collisions()
	game._update_hud()
	require(game._magnet_timer>11.0 and game._magnet_visual.visible,"real pickup activates upgraded magnet")
	require(game._ui_flow.hud.is_visible_in_tree() and game._ui_flow.hud._magnet_panel.visible,"live magnet timer visible")
	game._spawn_coin(0,-7.0,3.2,"roof")
	var before:int=game._coin_count
	for i in range(100):
		game._physics_process(1.0/60.0)
	require(game._coin_count>before,"magnet attracts actual roof coin from another lane")
	game._spawn_powerup(game._motor.lane,0.0,"gift",game._roof_floor)
	game._check_collisions()
	require(game._gift_count==1,"real gift collected once")
	game._end_run()
	require(not game._running and game._ui_flow.shell.current_screen()=="results" and game._progress_data["pending_boxes"].size()==1,"atomic finish presents saved gift")
	game._ui_flow._open_reward()
	var reveal:Dictionary=game._progress_data["last_reveal"].duplicate(true)
	require(not reveal.is_empty() and not game._ui_flow.can_leave(),"committed reveal blocks navigation")
	var bank:int=game._progress_data["coins_wallet"]
	game._go_home()
	require(game._ui_flow.shell.current_screen()=="results","cannot leave claimed reward before acknowledgement")
	require(game._open_mystery_box()==reveal and game._progress_data["coins_wallet"]==bank,"duplicate open cannot debit or credit twice")
	game._ui_flow._ack_reward()
	require(game._progress_data["last_reveal"].is_empty() and game._ui_flow.can_leave(),"durable acknowledgement")
	game._begin_chase(42)
	require(game._running and game._player.get_instance_id()==player_id and game._ui_flow.shell.get_instance_id()==ui_id and game._skin_bindings.size()==model_count,"in-place replay reuses world, actor cache and UI")
	require(game._coin_count==0 and game._gift_count==0 and game._magnet_timer==0.0,"run-local state reset")
	game._set_paused(true)
	require(game._ui_flow.shell.current_screen()=="pause" and not game._ui_flow.hud.is_visible_in_tree(),"modern pause overlay")
	game._set_paused(false)
	require(game._ui_flow.hud.is_visible_in_tree() and not game._ui_flow.shell.is_visible_in_tree(),"resume returns to HUD only")
	game._prepare_capture_shutdown()
	game.queue_free()
	await process_frame
	print("ACTUAL_ARCADE_OVERHAUL checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)
