extends SceneTree
const Manager = preload("res://scripts/audio/audio_manager.gd")
const Field = preload("res://scripts/audio/field_audio.gd")
const Story = preload("res://scripts/audio/story_voice.gd")
var checks := 0
var failures := 0
func _initialize() -> void:
	call_deferred("_run")
func require(ok: bool, detail: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",detail)
func advance_many(manager: Node, count: int, chase: bool, magnet: bool, traffic: Array=[],crowd: Array=[]) -> void:
	for i in range(count):
		manager.advance(0.15,chase,magnet,traffic,crowd)

func _run() -> void:
	# Legacy editor layouts are promoted without changing bus indices or preferences.
	var music_index:=AudioServer.get_bus_index(&"Music")
	AudioServer.set_bus_name(music_index,&"BGM")
	Manager.ensure_bus_layout()
	require(AudioServer.get_bus_index(&"Music")==music_index and AudioServer.get_bus_index(&"BGM")==-1,"legacy BGM layout migrates in place")
	var world:=Node3D.new()
	root.add_child(world)
	var actor:=Node3D.new()
	world.add_child(actor)
	var camera:=Camera3D.new()
	world.add_child(camera)
	camera.current=true
	var music:=AudioStreamPlayer.new()
	var actual: AudioStreamOggVorbis=load("res://assets/audio/music/chase_real.ogg")
	music.stream=actual.duplicate()
	(music.stream as AudioStreamOggVorbis).loop=true
	world.add_child(music)
	var night:=AudioStreamPlayer.new()
	world.add_child(night)
	var field:=Field.new()
	world.add_child(field)
	field.configure()
	field.set_active(true)
	var story:=Story.new()
	world.add_child(story)
	story.configure(music)
	var manager:=Manager.new()
	world.add_child(manager)
	manager.configure(music,field,story,night,actor)
	manager.apply_settings(true,true)
	require(AudioServer.get_bus_count()>=7 and AudioServer.get_bus_send(AudioServer.get_bus_index(&"Ambient"))==&"SFX","hierarchical audio buses")
	require(music.bus==&"Music" and field._station.bus==&"Ambient" and field._step.bus==&"Foley" and story._voice.bus==&"Voice","existing real streams routed")
	require(music.playing and is_equal_approx(music.volume_db,-30.0),"real music starts quietly")
	var chain_count:=0
	var filter_count:=0
	var bgm_idx:=AudioServer.get_bus_index(&"Music")
	for i in range(AudioServer.get_bus_effect_count(bgm_idx)):
		var effect:=AudioServer.get_bus_effect(bgm_idx,i)
		if effect is AudioEffectCompressor and effect.sidechain==&"Voice": chain_count+=1
		if effect is AudioEffectLowPassFilter: filter_count+=1
	require(chain_count==1 and filter_count==1,"single independent voice sidechain and phase filter")
	Manager._ensure_music_effects()
	Manager.ensure_bus_layout()
	var limiter_count:=0
	for i in range(AudioServer.get_bus_effect_count(0)):
		if AudioServer.get_bus_effect(0,i) is AudioEffectHardLimiter: limiter_count+=1
	require(limiter_count==1,"master peak limiter registered exactly once")
	require(AudioServer.get_bus_effect_count(bgm_idx)==2,"effects registration idempotent")
	require(manager.admit_train_sound() and not manager.admit_train_sound(),"train onset bounded across adjacent coaches")
	advance_many(manager,12,true,false)
	require(is_equal_approx(music.volume_db,-25.0),"smooth chase gain")
	manager.request_duck(1.2)
	advance_many(manager,2,true,false)
	require(is_equal_approx(music.volume_db,-30.0),"5dB real cue duck")
	advance_many(manager,20,true,false)
	require(is_equal_approx(music.volume_db,-25.0),"duck releases after event")
	require(story.play_event("platform_seven"),"genuine field PA event")
	advance_many(manager,2,true,false)
	require(is_equal_approx(music.volume_db,-30.0),"audible PA ducks real BGM")
	var truck:=Node3D.new()
	truck.name="Truck"
	truck.position=Vector3(8,6,-12)
	world.add_child(truck)
	var second:=Node3D.new()
	second.position=Vector3(-9,7,-10)
	world.add_child(second)
	var pickup:=Node3D.new()
	pickup.position=Vector3(1,6,-3)
	world.add_child(pickup)
	var vendor:=Node3D.new()
	vendor.name="ChaiVendor"
	vendor.position=Vector3(5,0,-6)
	world.add_child(vendor)
	var traffic: Array=[{"actor":truck,"index":0},{"actor":second,"index":3},{"actor":pickup,"index":1}]
	var crowd: Array=[{"actor":vendor}]
	advance_many(manager,2,true,true,traffic,crowd)
	require(manager._traffic.size()==2 and manager.traffic_events==2,"bounded real truck pool both nearby")
	require(manager._traffic_targets.has(truck) and manager._traffic_targets.has(second) and not manager._traffic_targets.has(pickup),"vehicle type correct")
	require(manager._vendor.playing and manager.vendor_events==1 and manager._vendor_target==vendor,"field market bed at real visible stall")
	require(manager._vendor_next-manager._clock>=16.0 and manager._vendor_next-manager._clock<=23.0,"vendor cooldown varied and bounded")
	require(manager._magnet.playing and manager.magnet_starts==1 and manager._magnet.stream is AudioStreamOggVorbis and manager._magnet.stream.loop,"real transformer loop, not synthetic")
	var original_children:=manager.get_child_count()
	advance_many(manager,4,true,true,traffic,crowd)
	require(manager.get_child_count()==original_children and manager.magnet_starts==1 and manager.vendor_events==1,"pool reused and cooldown")
	truck.hide()
	advance_many(manager,1,true,true,traffic,crowd)
	require(not manager._traffic_targets.has(truck),"invisible pooled target stops")
	await physics_frame
	await create_timer(0.08).timeout
	manager.set_lifecycle(true,false)
	var clock_before: float=manager._clock
	advance_many(manager,10,true,true,traffic,crowd)
	require(manager._clock==clock_before and manager._magnet.stream_paused and story._voice.stream_paused,"explicit game pause freezes source clock and real PA")
	require(music.playing and not music.stream_paused,"game pause retains low-volume music")
	manager.set_lifecycle(true,true)
	require(music.stream_paused,"OS background pauses music too")
	manager.set_lifecycle(true,false)
	require(not music.stream_paused and manager._magnet.stream_paused,"OS foreground cannot unpause gameplay")
	manager.set_lifecycle(false,false)
	manager.apply_settings(false,true)
	require(not music.playing and AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music")) and not AudioServer.is_bus_mute(AudioServer.get_bus_index(&"SFX")),"BGM toggle independent")
	manager.apply_settings(true,false)
	require(music.playing and AudioServer.is_bus_mute(AudioServer.get_bus_index(&"SFX")) and not manager._magnet.playing and not story._voice.playing and not field._step.playing,"effects toggle immediately silences spatial/voice/foley, not music")
	manager.apply_settings(true,false,true,60,30,45)
	require(AudioServer.get_bus_send(AudioServer.get_bus_index(&"Voice"))==&"Master","Voice routes independently from SFX")
	require(not AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Voice")) and AudioServer.is_bus_mute(AudioServer.get_bus_index(&"SFX")),"voice independently enabled")
	require(is_equal_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(&"Music")),linear_to_db(.60)),"music volume")
	manager.apply_settings(true,false,true)
	field.reaction()
	require(field._reaction.playing,"voice exclamation remains audible while effects muted")
	manager.apply_settings(true,true,false)
	require(not field._reaction.playing,"voice mute stops currently playing exclamation")
	require(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Voice")) and not AudioServer.is_bus_mute(AudioServer.get_bus_index(&"SFX")),"voice independently muted")
	manager.apply_settings(true,true,true,0,0,0)
	require(not music.playing and AudioServer.is_bus_mute(bgm_idx) and AudioServer.is_bus_mute(AudioServer.get_bus_index(&"SFX")) and AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Voice")),"zero volumes stop and mute all three routes")
	manager.apply_settings(true,true)
	require(not story._voice.playing,"no stale dialogue replay")
	advance_many(manager,5,true,true,traffic,crowd)
	require(manager._magnet.playing and manager.magnet_starts==2,"ongoing powerup resumes real loop")
	advance_many(manager,5,true,false,traffic,crowd)
	require(not manager._magnet.playing,"magnet expires with fade then stop")
	manager.play_caught()
	require(manager.caught_events==1 and field._action.stream==field._clips["gravel_impact"],"caught uses genuine recorded impact")
	manager.play_recovery(true)
	require(manager.recovery_events==1 and field._action.stream==field._clips["metal_a"],"recovery uses genuine roof foot contact")
	manager._road_horn_next=manager._clock
	advance_many(manager,2,true,false,traffic,crowd)
	require(manager.road_horn_events>0 and manager._road_horn.playing and manager._road_horn.stream.get_length()>0.0,"actual Indian horn recording on visible traffic")
	advance_many(manager,20,true,false,traffic,crowd)
	require(manager.admit_train_sound(),"train onset cooldown recovers")
	for i in range(30): manager.advance(0.15,true,false,[],[],"pause")
	require(manager._music_filter.cutoff_hz<1000.0,"pause phase softens BGM")
	manager.reset_sources()
	require(not manager._road_horn.playing and not manager._vendor.playing and not manager._magnet.playing and not manager._traffic[0].playing and not manager._traffic[1].playing,"reset stops pooled sources")
	manager.shutdown()
	require(manager._magnet.stream==null and manager._vendor.stream==null and manager._traffic[0].stream==null and manager._traffic[1].stream==null,"capture/destroy drains all pooled decoders")
	field.shutdown()
	story.reset()
	music.stop()
	music.stream=null
	await create_timer(0.25).timeout
	world.queue_free()
	await process_frame
	await create_timer(0.1).timeout
	print("audio_manager_test checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)
