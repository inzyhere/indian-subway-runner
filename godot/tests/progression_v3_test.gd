extends SceneTree
const Store = preload("res://scripts/save/progress_store.gd")
var checks := 0
var failures := 0
func _initialize() -> void:
	# V22Legacy exercises the former catalog on the supported migration path.
	# The V19 and map integration suites load the shipped manifest separately.
	var legacy_roster=preload("res://scripts/world/character_roster_v19.gd")
	legacy_roster._ready_checked=true
	legacy_roster._ready=false
	var legacy_map=preload("res://scripts/world/rail_chapter_catalog.gd")
	legacy_map._checked=true
	legacy_map._enabled=false
	call_deferred("_run")

func require(ok: bool, reason: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ",reason)

func clean(path: String) -> void:
	for slot in range(2):
		for suffix: String in ["",".tmp"]:
			var absolute := ProjectSettings.globalize_path(path.path_join("runner_progress_%d.json%s" % [slot,suffix]))
			if FileAccess.file_exists(absolute):
				DirAccess.remove_absolute(absolute)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func _run() -> void:
	var base := "user://progression_v3_fixture_%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(base))
	var old := {"best_score":250,"best_distance_m":95,"runs":4,"coins_total":500,"coins_wallet":140,"owned_outfits":["classic","metro","monsoon"],"selected_outfit":"monsoon","music":false,"effects":true}
	var payload := JSON.stringify(old)
	var old_path := base.path_join("runner_progress_0.json")
	var file := FileAccess.open(old_path,FileAccess.WRITE)
	file.store_string(JSON.stringify({"version":2,"generation":8,"payload":payload,"checksum":Store._checksum(2,8,payload)}))
	file.close()
	var store = Store.new(base)
	store.load_progress()
	require(store.data["coins_wallet"]==140 and store.data["coins_total"]==500 and store.data["best_score"]==250 and not store.data["music"],"v2 wallet/stats/settings preserved")
	require(store.data["owned_outfits"]==["classic","metro","monsoon","aarav","meera","anaya"] and store.data["selected_outfit"]=="monsoon","all existing outfit IDs/select preserved")
	var id: int = store.begin_run()
	require(id>0 and store.generation==9,"durable first v3 begin")
	require(FileAccess.file_exists(old_path),"prior v2 generation retained at first v3 write")
	require(store.finish_run(500,120.0,10,3,id),"bank earned coins/gifts together")
	var generation: int = store.generation
	require(store.finish_run(500,120.0,10,3,id) and store.generation==generation and store.data["coins_wallet"]==150,"run receipt prevents duplicate bank")
	var pending: Dictionary = store.data["pending_boxes"][0].duplicate(true)
	var reveal: Dictionary = store.open_box()
	require(reveal==pending,"fixed prior gift, no reveal RNG")
	var opened = Store.new(base)
	opened.load_progress()
	generation=opened.generation
	var balance: int = opened.data["coins_wallet"]
	require(opened.open_box()==pending and opened.generation==generation and opened.data["coins_wallet"]==balance,"reopen returns same committed reveal")
	require(opened.acknowledge_box() and opened.open_box()["id"]!=pending["id"],"new box only after acknowledge")
	require(opened.acknowledge_box(),"second reveal closed")
	var fixture: Dictionary = opened.data.duplicate(true)
	fixture["headstarts"]=1
	fixture["coins_wallet"]=min(500,int(fixture["coins_total"]))
	require(opened.commit(fixture),"seed isolated headstart/upgrade")
	id=opened.begin_run(true)
	require(id>0 and opened.data["active_headstart"] and opened.data["headstarts"]==0 and not opened.consume_headstart(),"headstart spent exactly once at open")
	require(opened.finish_run(50,20.0,0,0,id) and not opened.data["active_headstart"],"headstart off after finish")
	require(opened.upgrade_magnet(250) and opened.data["magnet_level"]==1,"upgrade debits once")
	require(opened.purchase_outfit("new_imported_id",1) and opened.data["selected_outfit"]=="new_imported_id","trusted new catalogue ID persists")
	var readback = Store.new(base)
	readback.load_progress()
	require(readback.data["owned_outfits"].has("new_imported_id") and readback.data["magnet_level"]==1,"new imported skin and upgrade survive reload")
	clean(base)

	# Real main.gd scene and real pooled meshes; no original player progress.
	var game: Node=(load("res://main.tscn") as PackedScene).instantiate()
	game.progress_persistence_enabled=false
	game.presentation_audio_enabled=false
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game._progress_data["magnet_level"]=1
	game._begin_chase(42)
	require(game._running and game._progress_run_id>0 and game._progress.memory_only,"run opens memory-only for test")
	game._speed=36.0
	game._roof_floor=3.2
	game._motor.x=0.0
	game._motor.y=0.0
	game._previous_feet=Vector3(0,3.2,0)
	game._apply_powerup("magnet")
	require(game._magnet_timer==12.0 and game._magnet_visual.visible,"upgraded timer and mounted magnet actual scene")
	game._spawn_coin(0,-10.0,0.0,"ground",-2.6)
	game._spawn_coin(2,-9.0,3.2,"roof",2.6)
	game._tick_displacement=0.6
	game._update_coin_motion(1.0/60.0)
	game._check_collisions()
	require(game._coin_count==0 and game._coins[0]["flying"],"magnet moves distant coins, does not teleport/credit")
	for i in range(100):
		game._distance+=0.6
		game._update_coin_motion(1.0/60.0)
		game._check_collisions()
	require(game._coin_count==2 and game._roof_coins==1,"real cross-lane/roof pull at 36 m/s")
	require(game._coins.is_empty(),"attracted visual pop returns pool")
	var old_timer: float=game._magnet_timer
	game._paused=true
	game._physics_process(1.0/60.0)
	require(game._magnet_timer==old_timer,"pause freezes magnet timer")
	game._paused=false
	game._spawn_powerup(1,0.0,"gift",3.2)
	require(game._powerups.size()==1 and game._powerups[0]["kind"]=="gift","actual gift model pooled")
	game._check_collisions()
	require(game._gift_count==1 and game._powerups.is_empty(),"gift pickup counts once")
	game._score=900.0
	game._end_run()
	require(game._progress_data["pending_boxes"].size()==1 and game._progress_data["coins_wallet"]==2,"actual game bank gifts/coins atomically")
	var reward: Dictionary=game._open_mystery_box()
	var stored_balance: int=game._progress_data["coins_wallet"]
	require(not reward.is_empty() and game._open_mystery_box()==reward and game._progress_data["coins_wallet"]==stored_balance,"actual game repeated opening cannot double credit")
	require(game._acknowledge_mystery_box(),"actual game reveal dismissed")
	game._begin_chase(43)
	game._coin_count=3
	game._gift_count=1
	game._progress.read_only=true
	var before_balance: int=game._progress_data["coins_wallet"]
	game._end_run()
	require(not game._pending_run_save.is_empty() and game._progress_data["coins_wallet"]==before_balance,"failed save retains exact receipt and credits nothing")
	require(not game._begin_progress_run(),"failed previous save blocks new run")
	game._progress.read_only=false
	require(game._retry_pending_save() and game._pending_run_save.is_empty() and game._progress_data["coins_wallet"]==before_balance+3,"retry banks exactly once")
	require(game._retry_pending_save() and game._progress_data["coins_wallet"]==before_balance+3,"repeated retry no duplicate")
	game._prepare_capture_shutdown()
	game.queue_free()
	await process_frame
	print("progression_v3_test checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)
