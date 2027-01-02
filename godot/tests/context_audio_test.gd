extends SceneTree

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
func require(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",detail)

func _run() -> void:
	var game: Node = (load("res://main.tscn") as PackedScene).instantiate()
	game.progress_persistence_enabled = false
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	game._reset_run(true,42)
	game._story_voice.reset()
	game._spawn_obstacle(0,"coach",-30.0,1.0)
	var stationary:Dictionary=game._obstacles[-1]
	game._check_train_warning(stationary)
	require(not stationary.has("horn_node") and not stationary.has("wheel_node"),"stationary train has no fake moving audio")
	game._story_voice.reset()
	game._spawn_obstacle(1,"train",-60.0,1.18)
	var e: Dictionary = game._obstacles[-1]
	var train := e["node"] as Node3D
	game._check_train_warning(e)
	require(not bool(e["warned"]) and not e.has("horn_node"),"no distant audio")
	train.position.z = -30.0
	game._check_train_warning(e)
	require(bool(e["warned"]) and game._story_voice.active_id=="incoming_train","actual approach fires warning once")
	var horn := e.get("horn_node") as AudioStreamPlayer3D
	require(horn != null and horn.get_parent()==train and horn.playing,"spatial horn attached to actual car")
	var wheels := e.get("wheel_node") as AudioStreamPlayer3D
	require(wheels != null and wheels.get_parent()==train and wheels.playing,"real moving train audio attached to car")
	game._check_train_warning(e)
	require(e["horn_node"] == horn and e["wheel_node"] == wheels,"no duplicate train audio")
	await process_frame
	await process_frame
	game._set_paused(true)
	await process_frame
	require(horn.stream_paused and wheels.stream_paused and game._field_audio._station.stream_paused,"pause freezes spatial and real ambient audio")
	game._set_paused(false)
	game._set_audio_setting("effects",false)
	require(not horn.playing and not wheels.playing and not game._story_voice._voice.playing,"effects toggle stops both")
	game._set_audio_setting("effects",true)
	require(not horn.playing,"stale warning not replayed")
	game._chapter = 4
	game._update_night_ambience(0.5)
	require(game._night_ambience.playing and game._night_ambience.stream is AudioStreamOggVorbis and game._night_ambience.stream.loop,"actual Kolkata night loop plays")
	game._chapter = 5
	for i in range(8):
		game._update_night_ambience(0.5)
	require(not game._night_ambience.playing,"ambience fades out off chapter")
	game._story_voice.reset()
	game._crowd.reset()
	var vendor:Node3D
	for item in game._crowd.actors:
		var actor:=item["actor"] as Node3D
		if actor.name=="ChaiVendor":
			vendor=actor
			break
	require(vendor!=null,"actual licensed tea vendor present")
	var segment := vendor.get_parent() as Node3D
	segment.position.z = -5.0
	game._crowd.update(1.0/60.0)
	require(game._crowd.consume_vendor_cue(),"near real tea seller creates an event")
	require(not game._crowd.consume_vendor_cue(),"single queue consumption")
	game._crowd.update(1.0/60.0)
	require(not game._crowd.consume_vendor_cue(),"no repeated vendor cue within same pass")
	segment.position.z = -144.0
	game._crowd.update(1.0/60.0)
	segment.position.z = -5.0
	game._crowd.update(1.0/60.0)
	require(game._crowd.consume_vendor_cue(),"recycled seller context re-arms")
	game._reset_run(true,42)
	game._story_voice.reset()
	segment.position.z = -5.0
	game._update_world(1.0/60.0)
	require(game._story_voice.active_id=="vendor_chai" and not game._story_voice._voice.playing,"vendor context remains caption-only without verified human call")
	game._reset_run(false,42)
	require(not game._night_ambience.playing,"reset ends ambient audio")
	game._story_voice.reset()
	game._music.stop()
	game._music.stream = null
	game._sfx.stop()
	game._sfx.stream = null
	game._night_ambience.stop()
	game._night_ambience.stream = null
	await create_timer(0.2).timeout
	game.queue_free()
	await process_frame
	await create_timer(0.1).timeout
	print("context_audio_test failures=",failures)
	quit(0 if failures==0 else 1)
