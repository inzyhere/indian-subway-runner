extends SceneTree
# All 32 genuine assets must be imported before this test. No persistent
# user data is touched. The optional manifest test is verified separately.
const Roster=preload("res://scripts/world/character_roster_v19.gd")
const Catalog=preload("res://scripts/world/skin_catalog.gd")
var checks:=0
func check(ok:bool,why:String)->void:
	checks+=1
	if not ok:
		push_error(why)
		quit(1)
		assert(ok,why)
func _initialize()->void:call_deferred("_run")
func _run()->void:
	for id in Roster.IDS:
		check(ResourceLoader.exists(Roster.scene_path(id)) and ResourceLoader.exists(Roster.scene_path(id,true)),id+" both actual LODs imported")
	Roster._ready_checked=true
	Roster._ready=true
	Catalog.clear_cache()
	var game:Node=load("res://main.tscn").instantiate()
	game.presentation_audio_enabled=false
	game.progress_persistence_enabled=false
	root.add_child(game)
	current_scene=game
	var until:=Time.get_ticks_msec()+45000
	while not game._startup_ready and Time.get_ticks_msec()<until:await process_frame
	check(game._startup_ready,"actual game launches")
	game.set_process(false)
	game.set_physics_process(false)
	check(game._progress.selected_runner()=="r01","free default R01")
	var funded:Dictionary=game._progress_data.duplicate(true)
	funded.coins_total=60000000
	funded.coins_wallet=60000000
	funded.skin_tokens=2
	funded.story_seen=true
	check(game._progress.commit(funded),"memory-only earned wallet")
	game._progress_data=game._progress.data
	game._open_arcade("characters")
	var available:=60000000
	for id in Roster.IDS:
		game._arcade_menu._browse_to(id)
		check(game._arcade_menu._preview_id==id and game._arcade_menu._preview_actors.size()==1,id+" real bounded turntable")
		if not Roster.FREE.has(id):
			game._select_outfit(id)
			check(game._progress.selected_runner()!=id,id+" cannot equip locked")
			game._redeem_skin_from_store(id)
			check(not game._progress_data.owned_outfits.has(id) and game._progress_data.skin_tokens==2,id+" no skin token unlock")
			game._buy_outfit(id)
			available-=Roster.price(id)
		else:
			game._select_outfit(id)
		check(game._progress_data.coins_wallet==available and game._progress_data.owned_outfits.has(id),id+" exact earned coin transaction")
		check(game._progress.selected_runner()==id and game._player_body==game._skin_manager.actor(id),id+" actual player identity")
		check(game._selected_owner!=id and game._selected_owner==Roster.owner_for(id),id+" actual non-self chaser")
		check(game._skin_bindings.size()==1 and game._owner_manager._actors.size()==1,id+" memory bound")
		check(is_instance_valid(game._phone._visual),id+" story prop retained")
	check(available==7500000,"all thirty paid prices sum 52.5 million")
	game._select_outfit("r02")
	check(game._progress.selected_runner()=="r02","re-equip owned free player")
	game._go_home()
	game._begin_chase(42)
	check(game._running,"real game starts before advancing time")
	# A deterministic short safe warm-up, not an unsteered 2.4s run that can
	# legitimately hit a generated obstacle. Separate gameplay suites cover hazards.
	for tick in range(15):game._physics_process(1.0/60.0)
	check(game._running and game._distance>0.0,"real run advances")
	game._select_outfit("r01")
	check(game._progress.selected_runner()=="r02","no mid-run character swap")
	game._set_paused(true)
	check(game._paused,"real pause")
	game._set_paused(false)
	check(not game._paused,"real resume")
	game._score=321
	game._coin_count=12
	game._distance=30
	game._end_run()
	check(game._progress_data.coins_wallet==available+12,"actual run coins saved")
	check(game._ui_flow.shell.current_screen()=="results","results shown")
	game._go_home()
	check(game._progress.selected_runner()=="r02","selection persists restart")
	game._prepare_capture_shutdown()
	await create_timer(.2).timeout
	game.queue_free()
	await process_frame
	print("V19_FULL_ROSTER_JOURNEY_OK checks=",checks)
	quit(0)
