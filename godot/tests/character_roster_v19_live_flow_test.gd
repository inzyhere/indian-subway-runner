extends SceneTree
# Test actual gameplay and store with real staged R01/R02/C01/C02/C03 GLBs.
# In-memory readiness override for testing only; no manifest or persistent save.
const Roster=preload("res://scripts/world/character_roster_v19.gd")
const Catalog=preload("res://scripts/world/skin_catalog.gd")
var checks:=0
func check(ok:bool,why:String)->void:
	checks+=1
	if not ok:
		push_error(why)
		quit(1)
		assert(ok,why)
func _initialize()->void:
	call_deferred("_run")
func _run()->void:
	for id in ["r01","r02","c01","c02","c03"]:
		check(ResourceLoader.exists(Roster.scene_path(id)),id+" real model exists")
	Roster._ready_checked=true
	Roster._ready=true
	Catalog.clear_cache()
	var game:Node=load("res://main.tscn").instantiate()
	game.progress_persistence_enabled=false
	root.add_child(game)
	current_scene=game
	var until:=Time.get_ticks_msec()+45000
	while not game._startup_ready and Time.get_ticks_msec()<until:await process_frame
	check(game._startup_ready,"real game boots")
	check(game._progress.selected_runner()=="r01","first unlocked default")
	check(game._skin_bindings.size()==1 and game._owner_manager._actors.size()==1,"only selected and current pursuer preloaded")
	check(game._selected_owner=="c01","dedicated distinct chaser")
	game._arcade_menu.show_screen("characters",game._progress_data)
	game._arcade_menu._browse_to("r02")
	check(game._arcade_menu._preview_actors.size()==1,"one real near preview")
	game._select_outfit("r02")
	check(game._progress.selected_runner()=="r02" and game._selected_owner=="c02","selected player and proper chaser")
	check(game._skin_bindings.size()==1 and game._owner_manager._actors.size()==1,"prior runners evicted")
	check(is_instance_valid(game._phone._visual),"story phone survives eviction")
	game._buy_outfit("c01")
	check(not game._progress_data.owned_outfits.has("c01"),"insufficient balance cannot buy")
	var funded:Dictionary=game._progress_data.duplicate(true)
	funded.coins_total=3000000
	funded.coins_wallet=3000000
	check(game._progress.commit(funded),"memory-only funded test wallet")
	game._progress_data=game._progress.data
	game._buy_outfit("c01")
	check(game._progress.selected_runner()=="c01" and game._progress_data.coins_wallet==500000,"exact paid entitlement and debit")
	check(game._selected_owner!="c01" and game._owner_manager._actors.size()==1 and game._skin_bindings.size()==1,"no self chase, bounded actors")
	game._buy_outfit("c01")
	check(game._progress_data.coins_wallet==500000,"repeat purchase no second debit")
	check(is_instance_valid(game._phone._visual),"phone survives second actual purchase")
	game._prepare_capture_shutdown()
	await create_timer(.2).timeout
	game.queue_free()
	await process_frame
	print("V19_LIVE_FLOW_OK checks=",checks)
	quit(0)
