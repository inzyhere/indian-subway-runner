extends Node3D
## Audio director for the actual scroll-world. Existing phase-locked footfall
## and train players remain authoritative; no soundtrack reconstruction.
const HOME_MUSIC_DB := -30.0
const RUN_MUSIC_DB := -25.0
const CINEMA_MUSIC_DB := -28.0
const RESULTS_MUSIC_DB := -32.0
const PAUSE_MUSIC_DB := -34.0
const DUCK_DB := 5.0
const TRAIN_SOUND_COOLDOWN := 3.0
const FILTER_HOME_HZ := 3200.0
const FILTER_RUN_HZ := 5400.0
const FILTER_CINEMA_HZ := 4300.0
const FILTER_PAUSE_HZ := 950.0
const FILTER_RESULTS_HZ := 1700.0
const TRAFFIC_VOICES := 2
const TRAFFIC_RANGE := 34.0
const VENDOR_RANGE := 18.0
const TRAFFIC_COOLDOWN := 8.0
const VENDOR_COOLDOWN := 16.0
const SOURCE_ROOT := "res://assets/audio/environment/real/"
const TRAFFIC_CLIP := SOURCE_ROOT + "spatial_truck_pass.ogg"
const ROAD_HORN_CLIP := SOURCE_ROOT + "india_road_horn.ogg"
const MARKET_CLIP := SOURCE_ROOT + "spatial_indian_street.ogg"
const MAGNET_CLIP := SOURCE_ROOT + "magnet_transformer_loop.ogg"
var _music: AudioStreamPlayer
var _music_filter: AudioEffectLowPassFilter
var _music_cutoff := FILTER_HOME_HZ
var _last_train_sound := -100000.0
var _field: Node
var _story: Node
var _night: AudioStreamPlayer
var _generic_sfx: AudioStreamPlayer
var _player: Node3D
var _traffic: Array[AudioStreamPlayer3D] = []
var _traffic_targets: Array[Node3D] = []
var _last_traffic: Dictionary = {}
var _road_horn: AudioStreamPlayer3D
var _road_horn_target: Node3D
var _road_horn_stream: AudioStream
var _road_horn_next := 5.0
var road_horn_events := 0
var _vendor: AudioStreamPlayer3D
var _vendor_target: Node3D
var _magnet: AudioStreamPlayer3D
var _traffic_stream: AudioStream
var _vendor_stream: AudioStream
var _magnet_stream: AudioStream
var _configured := false
var _stopped := false
var _music_enabled := true
var _sfx_enabled := true
var _voice_enabled := true
var _paused := false
var _backgrounded := false
var _clock := 0.0
var _last_vendor := -100000.0
var _vendor_next := 0.0
var _base_db := HOME_MUSIC_DB
var _duck_db := 0.0
var _duck_seconds := 0.0
var _spatial_accumulator := 0.0
var traffic_events := 0
var vendor_events := 0
var magnet_starts := 0
var caught_events := 0
var recovery_events := 0

static func ensure_bus_layout() -> void:
	# Migrate an old editor bus layout in place; preference keys have not changed.
	var old:=AudioServer.get_bus_index(&"BGM")
	if old>=0 and AudioServer.get_bus_index(&"Music")<0:
		AudioServer.set_bus_name(old,&"Music")
	# The resource is loaded at project startup. Tests/embedded tools can call
	# this idempotent fallback; it does not destroy existing buses/effects.
	for pair: Array in [["Music","Master"],["SFX","Master"],["Ambient","SFX"],["Voice","Master"],["Foley","SFX"],["UI","SFX"]]:
		var bus_name: String = pair[0]
		var index := AudioServer.get_bus_index(bus_name)
		if index < 0:
			AudioServer.add_bus()
			index = AudioServer.bus_count-1
			AudioServer.set_bus_name(index,bus_name)
		AudioServer.set_bus_send(index,pair[1])
	_ensure_master_limiter()

# Music is the primary route; persisted preference keys remain unchanged. The Voice
# sidechain is signal-driven (not an invented cue), with gentle compression
# in addition to the existing bounded transient foley duck envelope.
## A small master headroom safety net; no gain boost or loudness maximizer.
static func _ensure_master_limiter() -> void:
	var master:=AudioServer.get_bus_index(&"Master")
	for i in range(AudioServer.get_bus_effect_count(master)):
		if AudioServer.get_bus_effect(master,i) is AudioEffectHardLimiter:
			return
	var limiter:=AudioEffectHardLimiter.new()
	limiter.ceiling_db=-1.0
	AudioServer.add_bus_effect(master,limiter)

static func _ensure_music_effects() -> AudioEffectLowPassFilter:
	var index := AudioServer.get_bus_index(&"Music")
	var filter: AudioEffectLowPassFilter
	var compressor: AudioEffectCompressor
	for i in range(AudioServer.get_bus_effect_count(index)):
		var effect:=AudioServer.get_bus_effect(index,i)
		if effect is AudioEffectLowPassFilter:
			filter=effect
		elif effect is AudioEffectCompressor:
			compressor=effect
	if filter==null:
		filter=AudioEffectLowPassFilter.new()
		filter.cutoff_hz=FILTER_HOME_HZ
		filter.resonance=0.45
		AudioServer.add_bus_effect(index,filter)
	if compressor==null:
		compressor=AudioEffectCompressor.new()
		compressor.sidechain=&"Voice"
		compressor.threshold=-26.0
		compressor.ratio=1.7
		compressor.attack_us=16000.0
		compressor.release_ms=350.0
		compressor.mix=0.65
		AudioServer.add_bus_effect(index,compressor)
	return filter

func configure(music: AudioStreamPlayer,field: Node,story: Node,night: AudioStreamPlayer,player: Node3D,generic_sfx: AudioStreamPlayer=null) -> void:
	if _configured:
		return
	_configured=true
	ensure_bus_layout()
	_music_filter=_ensure_music_effects()
	_music=music
	_field=field
	_story=story
	_night=night
	_player=player
	_generic_sfx=generic_sfx
	_music.bus=&"Music"
	_music.volume_db=HOME_MUSIC_DB
	if is_instance_valid(_night):
		_night.bus=&"Ambient"
	if is_instance_valid(_generic_sfx):
		_generic_sfx.bus=&"Foley"
	_field.route_buses()
	_story.set_external_mix(true)
	_story.cue_started.connect(_on_cue)
	# All nodes and streams prewarmed once. Absent licensed assets stay silent.
	_traffic_stream=_load_stream(TRAFFIC_CLIP,false)
	_vendor_stream=_load_stream(MARKET_CLIP,false)
	_road_horn_stream=_load_stream(ROAD_HORN_CLIP,false)
	_magnet_stream=_load_stream(MAGNET_CLIP,true)
	for i in range(TRAFFIC_VOICES):
		_traffic.append(_new_spatial("RoadPass%d"%i,_traffic_stream,&"Ambient",TRAFFIC_RANGE,10.0,-18.0))
		_traffic_targets.append(null)
	_road_horn=_new_spatial("IndianRoadHorn",_road_horn_stream,&"Ambient",TRAFFIC_RANGE,9.0,-17.0)
	_vendor=_new_spatial("StallStreetBed",_vendor_stream,&"Ambient",VENDOR_RANGE,5.0,-23.0)
	_magnet=_new_spatial("CarriedMagnetHum",_magnet_stream,&"Foley",12.0,3.0,-58.0)

func _load_stream(path: String,looping: bool) -> AudioStream:
	if not ResourceLoader.exists(path,"AudioStream"):
		return null
	var result:=load(path) as AudioStream
	if result is AudioStreamOggVorbis:
		var independent:=result.duplicate() as AudioStreamOggVorbis
		independent.loop=looping
		return independent
	return result

func _new_spatial(label: String,stream: AudioStream,route: StringName,radius: float,unit: float,gain: float) -> AudioStreamPlayer3D:
	var voice:=AudioStreamPlayer3D.new()
	voice.name=label
	voice.stream=stream
	voice.bus=route
	voice.max_distance=radius
	voice.unit_size=unit
	voice.volume_db=gain
	voice.max_polyphony=1
	voice.attenuation_model=AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	# Existing scroll-world can rebase in one step; disable Doppler pitch
	# inference to avoid a fictitious spike when a pooled car teleports.
	voice.doppler_tracking=AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
	add_child(voice)
	return voice

func apply_settings(music_enabled: bool,sfx_enabled: bool,voice_enabled: Variant=null,music_volume: int=100,effects_volume: int=100,voice_volume: int=100) -> void:
	if not _configured or _stopped:
		return
	_music_enabled=music_enabled and music_volume>0
	_sfx_enabled=sfx_enabled and effects_volume>0
	# Two-argument callers preserve the historical combined-control contract.
	_voice_enabled=(sfx_enabled if voice_enabled==null else bool(voice_enabled)) and voice_volume>0
	for pair:Array in [["Music",music_volume],["SFX",effects_volume],["Voice",voice_volume]]:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(pair[0]),linear_to_db(maxf(0.0001,float(clampi(pair[1],0,100))/100.0)))
	_sync_bus_mutes()
	_field.set_enabled(_sfx_enabled)
	_field.set_voice_enabled(_voice_enabled)
	_story.set_audio_enabled(_voice_enabled)
	if not _sfx_enabled:
		_stop_spatial()
		_duck_seconds=0.0
		if is_instance_valid(_night):
			_night.stop()
		if is_instance_valid(_generic_sfx):
			_generic_sfx.stop()
	_sync_music()

func set_lifecycle(paused: bool,backgrounded: bool) -> void:
	if not _configured or _stopped:
		return
	var changed := paused!=_paused or backgrounded!=_backgrounded
	_paused=paused
	_backgrounded=backgrounded
	if not changed:
		_sync_music()
		return
	var freeze:=_paused or _backgrounded
	_sync_bus_mutes()
	_field.set_paused(freeze)
	_story.set_audio_paused(freeze)
	if is_instance_valid(_night):
		_night.stream_paused=freeze
	if is_instance_valid(_generic_sfx):
		_generic_sfx.stream_paused=freeze
	for voice: AudioStreamPlayer3D in _traffic:
		voice.stream_paused=freeze
	_vendor.stream_paused=freeze
	_road_horn.stream_paused=freeze
	_magnet.stream_paused=freeze
	_sync_music()

func _sync_bus_mutes() -> void:
	# Bus mute is an immediate safety net even if a 3D player has only queued
	# its playback and the audio server has not mixed the first frame yet.
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Music"),not _music_enabled or _backgrounded)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"SFX"),not _sfx_enabled or _paused or _backgrounded)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Voice"),not _voice_enabled or _paused or _backgrounded)

func _sync_music() -> void:
	if not is_instance_valid(_music):
		return
	if not _music_enabled:
		_music.stop()
		return
	if _backgrounded:
		_music.stream_paused=true
		return
	if not _music.playing and _music.stream!=null:
		_music.play()
	_music.stream_paused=false # explicit in-game pause retains calm BGM.

# Approach audio is admitted only for visible moving trains, and at most
# one train onset per cooldown. Captions may still warn of other hazards.
func admit_train_sound() -> bool:
	if not _configured or _stopped or not _sfx_enabled or _paused or _backgrounded:
		return false
	if _clock-_last_train_sound<TRAIN_SOUND_COOLDOWN:
		return false
	_last_train_sound=_clock
	return true

func request_duck(seconds: float=1.2) -> void:
	if _configured and not _stopped and _sfx_enabled and not _paused and not _backgrounded:
		_duck_seconds=maxf(_duck_seconds,clampf(seconds,0.0,15.0))

func _on_cue(_id: String,audible: bool) -> void:
	if audible and _voice_enabled and not _paused and not _backgrounded:
		_duck_seconds=maxf(_duck_seconds,0.25)

func play_caught(metal: bool = false) -> void:
	if not _configured or _stopped or not _sfx_enabled or _paused or _backgrounded:
		return
	_field.action("caught",metal)
	caught_events+=1
	request_duck(1.1)

func play_recovery(on_roof: bool=false) -> void:
	if not _configured or _stopped or not _sfx_enabled or _paused or _backgrounded:
		return
	_field.action("recovery",on_roof)
	recovery_events+=1
	request_duck(0.65)

## Called once per process tick. Source lists must be real actor records from
## Territory and PlatformCrowd. No injected imaginary vehicles/voices.
func advance(dt: float,pursuit: bool,magnet_active: bool,traffic_rows: Array=[],crowd_rows: Array=[],phase:String="",speed:float=18.0) -> void:
	if not _configured or _stopped:
		return
	dt=clampf(dt,0.0,0.25)
	var freeze:=_paused or _backgrounded
	if not freeze:
		_clock+=dt
		_duck_seconds=maxf(0.0,_duck_seconds-dt)
		_story.advance(dt)
		if _sfx_enabled:
			_follow_active_sources()
			_update_magnet(dt,magnet_active)
			_spatial_accumulator+=dt
			if _spatial_accumulator>=0.12:
				_spatial_accumulator=0.0
				_refresh_spatial(traffic_rows,crowd_rows)
	if not _backgrounded:
		var target:=RUN_MUSIC_DB if pursuit and not _paused else HOME_MUSIC_DB
		var filter_target:=FILTER_RUN_HZ if pursuit and not _paused else FILTER_HOME_HZ
		match phase:
			"cinema":
				target=CINEMA_MUSIC_DB
				filter_target=FILTER_CINEMA_HZ
			"pause":
				target=PAUSE_MUSIC_DB
				filter_target=FILTER_PAUSE_HZ
			"caught","results","rewards":
				target=RESULTS_MUSIC_DB
				filter_target=FILTER_RESULTS_HZ
			"run":
				target=RUN_MUSIC_DB+clampf((speed-18.0)/18.0,0.0,1.0)*2.0
				filter_target=FILTER_RUN_HZ
		if _paused:
			target=PAUSE_MUSIC_DB
			filter_target=FILTER_PAUSE_HZ
		_music_cutoff=lerpf(_music_cutoff,filter_target,1.0-exp(-dt*5.0))
		if is_instance_valid(_music_filter):
			_music_filter.cutoff_hz=_music_cutoff
		_base_db=move_toward(_base_db,target,dt*5.0)
		var actively_ducked: bool = not freeze and ((_sfx_enabled and _duck_seconds>0.0) or (_voice_enabled and _story.audible_cue_active()))
		_duck_db=move_toward(_duck_db,DUCK_DB if actively_ducked else 0.0,dt*(45.0 if actively_ducked else 8.0))
		if is_instance_valid(_music):
			_music.volume_db=_base_db-_duck_db

func _actor_ok(node: Node3D,radius: float) -> bool:
	return is_instance_valid(node) and node.is_visible_in_tree() and is_instance_valid(_player) and _player.global_position.distance_squared_to(node.global_position)<=radius*radius

func _follow_active_sources() -> void:
	for i in range(_traffic.size()):
		var voice:=_traffic[i]
		var target:=_traffic_targets[i]
		if not voice.playing or not _actor_ok(target,TRAFFIC_RANGE):
			if voice.playing:
				voice.stop()
			_traffic_targets[i]=null
		else:
			voice.global_position=target.global_position
	if not _road_horn.playing or not _actor_ok(_road_horn_target,TRAFFIC_RANGE):
		if _road_horn.playing:
			_road_horn.stop()
		_road_horn_target=null
	else:
		_road_horn.global_position=_road_horn_target.global_position
	if not _vendor.playing or not _actor_ok(_vendor_target,VENDOR_RANGE):
		if _vendor.playing:
			_vendor.stop()
		_vendor_target=null
	else:
		_vendor.global_position=_vendor_target.global_position

func _refresh_spatial(traffic_rows: Array,crowd_rows: Array) -> void:
	if not is_instance_valid(_player):
		return
	if _traffic_stream!=null:
		for i in range(_traffic.size()):
			if _traffic[i].playing:
				continue
			var nearest: Node3D
			var best:=TRAFFIC_RANGE*TRAFFIC_RANGE
			for row: Dictionary in traffic_rows:
				var node:=row.get("actor") as Node3D
				if not _actor_ok(node,TRAFFIC_RANGE) or node in _traffic_targets:
					continue
				if _clock-float(_last_traffic.get(node.get_instance_id(),-100000.0))<TRAFFIC_COOLDOWN:
					continue
				# Existing truck is indices 0/3. Do not put a truck recording
				# on a different motor type or parked passenger model.
				if row.has("index") and int(row["index"]) not in [0,3]:
					continue
				var d:=_player.global_position.distance_squared_to(node.global_position)
				if d<best:
					best=d
					nearest=node
			if is_instance_valid(nearest):
				var voice:=_traffic[i]
				voice.global_position=nearest.global_position
				voice.pitch_scale=1.0
				voice.play()
				_traffic_targets[i]=nearest
				_last_traffic[nearest.get_instance_id()]=_clock
				traffic_events+=1
	# One occasional independently attenuated road horn, from an actual
	# visible passing road actor. Never combine voices on every car.
	if _road_horn_stream!=null and not _road_horn.playing and _clock>=_road_horn_next:
		var nearest: Node3D
		var best:=26.0*26.0
		for row: Dictionary in traffic_rows:
			var actor:=row.get("actor") as Node3D
			if not _actor_ok(actor,26.0):
				continue
			var d:=_player.global_position.distance_squared_to(actor.global_position)
			if d<best:
				best=d
				nearest=actor
		if is_instance_valid(nearest):
			_road_horn.global_position=nearest.global_position
			_road_horn.play()
			_road_horn_target=nearest
			road_horn_events+=1
			# Vary cooldown predictably without affecting gameplay PRNG.
			_road_horn_next=_clock+11.0+float((road_horn_events*7)%5)
	if _vendor_stream!=null and not _vendor.playing and _clock>=_vendor_next:
		var nearest: Node3D
		var best:=VENDOR_RANGE*VENDOR_RANGE
		for row: Dictionary in crowd_rows:
			var actor:=row.get("actor") as Node3D
			if not _actor_ok(actor,VENDOR_RANGE) or actor.name!=&"ChaiVendor":
				continue
			# First pass only; no detached, imaginary hawker or repeated loop.
			var relative_z:=actor.global_position.z-_player.global_position.z
			if relative_z < -13.0 or relative_z >= 0.0:
				continue
			var d:=_player.global_position.distance_squared_to(actor.global_position)
			if d<best:
				best=d
				nearest=actor
		if is_instance_valid(nearest):
			_vendor.global_position=nearest.global_position
			_vendor.play()
			_vendor_target=nearest
			_last_vendor=_clock
			vendor_events+=1
			# Deterministic 16-23 s variation; never consume gameplay RNG.
			_vendor_next=_clock+VENDOR_COOLDOWN+float((vendor_events*5)%8)

func _update_magnet(dt: float,active: bool) -> void:
	if _magnet_stream==null or not is_instance_valid(_player):
		return
	if active:
		_magnet.global_position=_player.global_position+Vector3(0.36,1.1,0.15)
		if not _magnet.playing:
			_magnet.volume_db=-58.0
			_magnet.play()
			magnet_starts+=1
		_magnet.volume_db=move_toward(_magnet.volume_db,-26.0,dt*105.0)
	elif _magnet.playing:
		_magnet.volume_db=move_toward(_magnet.volume_db,-58.0,dt*90.0)
		if _magnet.volume_db<=-57.9:
			_magnet.stop()

func _stop_spatial() -> void:
	for i in range(_traffic.size()):
		_traffic[i].stop()
		_traffic_targets[i]=null
	if is_instance_valid(_road_horn):
		_road_horn.stop()
	_road_horn_target=null
	if is_instance_valid(_vendor):
		_vendor.stop()
	_vendor_target=null
	if is_instance_valid(_magnet):
		_magnet.stop()
		_magnet.volume_db=-58.0

func reset_sources() -> void:
	if not _configured or _stopped:
		return
	_stop_spatial()
	_last_traffic.clear()
	_last_train_sound=-100000.0
	_road_horn_next=5.0
	_clock=0.0
	_last_vendor=-100000.0
	_vendor_next=0.0
	_duck_seconds=0.0
	_spatial_accumulator=0.0

func shutdown() -> void:
	if not _configured or _stopped:
		return
	_stopped=true
	_stop_spatial()
	for p: AudioStreamPlayer3D in _traffic:
		p.stream=null
	_road_horn.stream=null
	_road_horn_stream=null
	_vendor.stream=null
	_magnet.stream=null
	_traffic_stream=null
	_vendor_stream=null
	_magnet_stream=null
	if is_instance_valid(_story) and _story.cue_started.is_connected(_on_cue):
		_story.cue_started.disconnect(_on_cue)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Music"),false)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"SFX"),false)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Voice"),false)
	for route:String in ["Music","SFX","Voice"]:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(route),0.0)

func _exit_tree() -> void:
	shutdown()
