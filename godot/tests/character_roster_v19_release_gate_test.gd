extends SceneTree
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
	# No static override: verify the true private release manifest.
	check(Roster.verified_ready(),"real verified manifest enabled")
	check(Catalog.ids().size()==32 and Catalog.ids("owner").size()==6,"real activated roster")
	var game:Node=load("res://main.tscn").instantiate()
	game.presentation_audio_enabled=false
	game.progress_persistence_enabled=false
	root.add_child(game)
	current_scene=game
	var until:=Time.get_ticks_msec()+45000
	while not game._startup_ready and Time.get_ticks_msec()<until:await process_frame
	check(game._startup_ready,"actual verified roster boots")
	check(game._progress.selected_runner()=="r01" and game._selected_owner=="c01","actual default pair")
	check(game._player_body==game._skin_manager.actor("r01") and game._skin_bindings.size()==1,"actual new mobile player")
	check(game._progress_data.owned_outfits.has("r01") and game._progress_data.owned_outfits.has("r02"),"free entitlement")
	for id in Roster.IDS:
		check(game._progress_data.owned_outfits.has(id)==Roster.FREE.has(id),id+" exact new install lock state")
	game._open_arcade("characters")
	check(game._arcade_menu._runner_tabs.size()==32,"all 32 actual selectable portraits visible")
	game._arcade_menu._browse_to("r02")
	game._select_outfit("r02")
	check(game._progress.selected_runner()=="r02" and game._selected_owner=="c02","actual free switch works")
	game._prepare_capture_shutdown()
	await create_timer(.2).timeout
	game.queue_free()
	await process_frame
	print("V19_RELEASE_GATE_OK checks=",checks)
	quit(0)
