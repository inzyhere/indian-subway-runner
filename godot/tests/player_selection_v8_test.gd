extends SceneTree
const Store=preload("res://scripts/save/progress_store.gd")
const Selection=preload("res://scripts/save/player_selection.gd")
const Catalog=preload("res://scripts/world/skin_catalog.gd")
var checks:=0
var failures:=0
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
	var base:="user://selection_v8_%d"%Time.get_ticks_usec()
	var store:=Store.new(base)
	store.load_progress()
	var cfg:=ConfigFile.new()
	var path:=base.path_join("settings.cfg")
	require(cfg.load(path)==OK and cfg.get_value("player","selected_character_id","")=="male_01","fresh deterministic selection")
	var identities:Dictionary={}
	for row in Catalog.rows(): identities[row["selected_character_id"]]=row["gender"]
	require(identities.size()==6 and identities.values().count("Male")==3 and identities.values().count("Female")==3,"six identities/three of each")
	require(store.select_outfit("meera"),"select unlocked female")
	require(store.set_preference("voices",false) and store.set_preference("voice_volume",36),"persist independent audio state")
	for i in range(12):
		var reopened:=Store.new(base)
		reopened.load_progress()
		require(reopened.selected_runner()=="meera","stable runner after process/store recreation")
		var run:=reopened.begin_run()
		require(run>0 and reopened.finish_run(12,10.0,1,0,run),"complete persisted run")
		require(cfg.load(path)==OK and cfg.get_value("player","selected_character_id","")=="female_01" and cfg.get_value("audio","voices",true)==false and cfg.get_value("audio","voice_volume",0)==36,"selection and audio mirror unchanged across run")
	# Deliberately stale/tampered config cannot change ownership or equipped ID.
	cfg.set_value("player","selected_character_id","male_03")
	cfg.set_value("player","selected_outfit","kabir")
	cfg.set_value("other","sentinel","keep me")
	cfg.save(path)
	var recovered:=Store.new(base); recovered.load_progress()
	require(recovered.selected_runner()=="meera" and not recovered.data["owned_outfits"].has("kabir"),"stale config does not equip locked asset")
	require(cfg.load(path)==OK and cfg.get_value("other","sentinel","")=="keep me" and cfg.get_value("player","selected_outfit","")=="meera","repair retains unrelated settings sections")
	# A valid identity-only preference is honored if both journal slots
	# genuinely do not exist (e.g., restoring Android preferences only).
	var no_journal:=base.path_join("prefs_only")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(no_journal))
	var saved:=ConfigFile.new()
	saved.set_value("player","selected_character_id","female_02")
	saved.save(no_journal.path_join("settings.cfg"))
	var recovered_preferences:=Store.new(no_journal)
	recovered_preferences.load_progress()
	require(recovered_preferences.selected_runner()=="anaya","known free identity survives preferences-only recovery")
	saved.clear()
	saved.set_value("player","selected_character_id","male_03")
	saved.save(no_journal.path_join("settings.cfg"))
	var locked_preferences:=Store.new(no_journal)
	locked_preferences.load_progress()
	require(locked_preferences.selected_runner()=="classic" and not locked_preferences.data["owned_outfits"].has("kabir"),"missing journal cannot grant paid identity")
	saved.clear()
	saved.set_value("player","selected_character_id",["invalid"])
	saved.save(no_journal.path_join("settings.cfg"))
	var invalid_preferences:=Store.new(no_journal)
	invalid_preferences.load_progress()
	require(invalid_preferences.selected_runner()=="classic","invalid ConfigFile identity falls back deterministically")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(no_journal.path_join("settings.cfg")))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(no_journal))
	# Exercise actual prewarmed game path and verify no seed changes the actor instance.
	var game:Node=(load("res://main.tscn") as PackedScene).instantiate()
	game.presentation_audio_enabled=false
	game.progress_persistence_enabled=false
	root.add_child(game)
	game.set_process(false);game.set_physics_process(false)
	await process_frame
	game._select_outfit("meera")
	var chosen:Node3D=game._skin_manager.actor("meera")
	var fixed_owner:Node3D=game._owner_manager.actor("rohan")
	for seed_value in [11,103,919,5121,33617,773421,1000001,7654321]:
		game._reset_run(false,seed_value)
		require(game._player_body==chosen and chosen.visible and game._progress.selected_runner()=="meera","actual seeded home/restart preserves exact actor")
		require(Catalog.valid_pair("meera",game._selected_owner),"owner remains distinct")
		require(game._selected_owner=="rohan" and game._pursuer==fixed_owner and fixed_owner.visible,"different world seed retains exact story owner")
		game._begin_chase(seed_value)
		require(game._running and game._player_body==chosen,"actual run uses equipped actor")
		require(game._pursuer==fixed_owner and game._selected_owner=="rohan","run starts with same story owner")
		game._go_home()
	game.queue_free();await process_frame
	for file in ["settings.cfg","runner_progress_0.json","runner_progress_1.json"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(base.path_join(file)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(base))
	print("PLAYER_SELECTION_V8 checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)
