extends Node
signal foot_contact(half:int,on_roof:bool,landing:bool)
## Real, licensed field recordings. Foot contact events follow animation phase,
## not a looping running sample or the speed of the scrolling scenery.
const ROOT := "res://assets/audio/environment/real/"
const GRAVEL := ["gravel_a", "gravel_b", "gravel_c"]
const METAL := ["metal_a", "metal_b"]
# Physical-recording one-shots, preloaded once. Priority only arbitrates
# this single feedback voice; real foot contacts and coin streaks stay separate.
const FEEDBACK := {
	"powerup_activate":{"clip":"arcade_power_on","gain":-7.0,"priority":25,"cooldown_ms":350},
	"powerup_expire":{"clip":"arcade_power_off","gain":-11.0,"priority":10,"cooldown_ms":500},
	"magnet_activate":{"clip":"arcade_magnet_on","gain":-7.0,"priority":30,"cooldown_ms":500},
	"near_miss":{"clip":"arcade_close_whoosh","gain":-11.0,"priority":40,"cooldown_ms":1100},
	"box_open":{"clip":"arcade_box_open","gain":-9.0,"priority":60,"cooldown_ms":600,"menu":true},
	"skin_unlock":{"clip":"arcade_unlock","gain":-8.0,"priority":55,"cooldown_ms":500,"menu":true},
}
var _clips: Dictionary = {}
var _step: AudioStreamPlayer
var _station: AudioStreamPlayer
var _birds: AudioStreamPlayer
var _reaction: AudioStreamPlayer
var _coin: AudioStreamPlayer
var _action: AudioStreamPlayer
var _breath: AudioStreamPlayer
var _cloth: AudioStreamPlayer
var _feedback_voice: AudioStreamPlayer
var _feedback_priority := -1
var _feedback_last: Dictionary = {}
var feedback_events: Dictionary = {}
var last_feedback_kind := ""
var _exertion_time := 0.0
var _breath_next := 8.0
var breath_events := 0
var cloth_events := 0
var jump_events := 0
var roll_events := 0
var coin_events := 0
var _enabled := true
var _voice_enabled := true
var _paused := false
var _active := false
var _menu_ambience := false
var _gait := ""
var _half := -1
var _airborne := false
var _sequence := 0
var gravel_contacts := 0
var metal_contacts := 0
var landings := 0

func _player(label: String, gain: float, route: StringName=&"Foley") -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.name = label
	p.volume_db = gain
	p.bus = route if AudioServer.get_bus_index(route)>=0 else &"Master"
	add_child(p)
	return p

func configure() -> void:
	for clip in GRAVEL + METAL + ["gravel_land", "metal_land", "metal_impact", "station_crowd", "sparrow", "reaction", "coin_collect", "roll_gravel", "ui_click", "gravel_impact", "runner_breath", "runner_cloth"] + ["arcade_power_on","arcade_power_off","arcade_magnet_on","arcade_close_whoosh","arcade_box_open","arcade_unlock"]:
		_clips[clip] = load(ROOT + clip + ".ogg") as AudioStreamOggVorbis
	_step = _player("RealFootContacts", -9.0)
	_station = _player("RealStationCrowd", -22.0, &"Ambient")
	_birds = _player("RealBirds", -25.0, &"Ambient")
	_reaction = _player("HumanReaction", -9.0, &"Voice")
	_coin = _player("CoinCollection", -6.0, &"UI")
	_coin.stream = _clips["coin_collect"]
	_action = _player("RecordedAction", -10.0)
	_breath = _player("RunnerExertion", -17.0)
	_breath.stream = _clips["runner_breath"]
	_cloth = _player("RunnerCloth", -16.0)
	_cloth.stream = _clips["runner_cloth"]
	_feedback_voice = _player("ArcadeRecordedFeedback",-10.0,&"UI")
	var station := (_clips["station_crowd"] as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
	station.loop = true
	_station.stream = station
	var birds := (_clips["sparrow"] as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
	birds.loop = true
	_birds.stream = birds

func set_enabled(value: bool) -> void:
	_enabled = value
	if not value:
		_stop_effects()
	elif (_active or _menu_ambience) and not _paused:
		_start_ambience()

func set_voice_enabled(value: bool) -> void:
	_voice_enabled=value
	if not value and is_instance_valid(_reaction):
		_reaction.stop()

func set_paused(value: bool) -> void:
	_paused = value
	for p in [_step, _station, _birds, _reaction, _coin, _action, _breath, _cloth, _feedback_voice]:
		p.stream_paused = value
	if not value and (_active or _menu_ambience) and _enabled:
		_start_ambience()

func set_active(value: bool) -> void:
	if _active == value:
		return
	_active = value
	if value:
		_start_ambience()
	else:
		_stop()
		_gait = ""
		_half = -1
		_airborne = false

func set_menu_ambience(value: bool) -> void:
	_menu_ambience = value
	if value and not _active:
		_start_ambience()
	elif not value and not _active:
		_stop()

# Keep the recorded station crowd at the station rather than carrying
# a busy platform through fictional jungle and farmland.
func mix_territory(biome: String, dt: float) -> void:
	if not _enabled or _paused:
		return
	var station_gain := -22.0 if biome == "station" else -62.0
	var bird_gain := -19.0 if biome in ["jungle","ghat_bridge"] else (-22.0 if biome == "farmland" else -25.0)
	_station.volume_db = move_toward(_station.volume_db,station_gain,maxf(dt,0.0)*32.0)
	_birds.volume_db = move_toward(_birds.volume_db,bird_gain,maxf(dt,0.0)*10.0)

func _start_ambience() -> void:
	if not _enabled or _paused:
		return
	if not _station.playing:
		_station.play()
	if not _birds.playing:
		_birds.play()

func _stop_effects() -> void:
	for p in [_step, _station, _birds, _coin, _action, _breath, _cloth, _feedback_voice]:
		p.stop()

func _stop() -> void:
	_stop_effects()
	_reaction.stop()

func reset() -> void:
	_menu_ambience = false
	_station.volume_db = -22.0
	_birds.volume_db = -25.0
	set_active(false)
	_stop()
	_gait = ""
	_half = -1
	_airborne = false
	_sequence = 0
	gravel_contacts = 0
	metal_contacts = 0
	landings = 0
	coin_events = 0
	jump_events = 0
	roll_events = 0
	breath_events = 0
	cloth_events = 0
	feedback_events.clear()
	_feedback_last.clear()
	_feedback_priority=-1
	last_feedback_kind=""
	_exertion_time = 0.0
	_breath_next = 8.0

func coin(pitch: float = 1.0) -> void:
	if _active and _enabled and not _paused:
		_coin.pitch_scale = clampf(pitch,1.0,1.30)
		_coin.play()
		coin_events += 1

func action(kind: String, on_roof: bool = false) -> void:
	if FEEDBACK.has(kind) or kind=="lane_change":
		feedback(kind)
		return
	if not _enabled or _paused or (not _active and kind not in ["ui","impact","caught","recovery"]):
		return
	var sound := ""
	var gain := -9.0
	match kind:
		"jump":
			sound = "metal_a" if on_roof else "gravel_a"
			jump_events += 1
		"roll":
			sound = "metal_b" if on_roof else "roll_gravel"
			roll_events += 1
		"impact":
			sound = "metal_impact" if on_roof else "gravel_impact"
			gain = -13.0
		"caught":
			sound = "metal_impact" if on_roof else "gravel_impact"
			gain = -11.0
		"recovery":
			sound = "metal_a" if on_roof else "gravel_land"
			gain = -13.0
		"ui":
			sound = "ui_click"
			gain = -12.0
		"reward":
			sound = "coin_collect"
			gain = -8.0
	if not sound.is_empty():
		if kind in ["impact","caught"] and is_instance_valid(_feedback_voice) and _feedback_priority<45:
			_feedback_voice.stop()
		_action.stop()
		_action.volume_db = gain
		var route: StringName = &"UI" if kind in ["ui","reward"] else &"Foley"
		_action.bus = route if AudioServer.get_bus_index(route)>=0 else &"Master"
		_action.stream = _clips[sound]
		_action.play()

# Call only on committed game/receipt events, never from per-frame UI refresh.
# Monotonic real-time per-kind throttles plus priority arbitration avoid noise
# even if a caller repeats an event. No delayed or queued stale sound.
func feedback(kind: String) -> bool:
	if not _enabled or _paused:
		return false
	if kind=="lane_change":
		# Existing movement rustle is a dedicated channel and already guards overlap.
		var before:=cloth_events
		cloth()
		return cloth_events!=before
	if not FEEDBACK.has(kind) or not is_instance_valid(_feedback_voice):
		return false
	var spec: Dictionary=FEEDBACK[kind]
	var menu_event:=bool(spec.get("menu",false))
	if not _active and not menu_event:
		return false
	var now:=Time.get_ticks_msec()
	if now-int(_feedback_last.get(kind,-1000000000))<int(spec["cooldown_ms"]):
		return false
	var priority:=int(spec["priority"])
	if _feedback_voice.playing and priority<=_feedback_priority:
		return false
	var clip_name:=String(spec["clip"])
	var stream:=_clips.get(clip_name) as AudioStream
	if stream==null or stream.get_length()<=0.0:
		return false
	_feedback_voice.stop()
	_feedback_voice.stream=stream
	_feedback_voice.volume_db=float(spec["gain"])
	var bus_name: StringName=&"Foley" if kind=="near_miss" else &"UI"
	_feedback_voice.bus=bus_name if AudioServer.get_bus_index(bus_name)>=0 else &"Master"
	_feedback_voice.play()
	_feedback_priority=priority
	_feedback_last[kind]=now
	feedback_events[kind]=int(feedback_events.get(kind,0))+1
	last_feedback_kind=kind
	return true

func exertion(dt: float, speed: float) -> void:
	# Human panting is sparse and tied to sustained pursuit, not every frame.
	if not _active or not _enabled or _paused or speed < 3.5:
		return
	_exertion_time += maxf(0.0, dt)
	if _exertion_time < _breath_next or _breath.playing:
		return
	_breath.volume_db = lerpf(-21.0, -15.0, clampf((speed - 4.0) / 12.0, 0.0, 1.0))
	_breath.play()
	breath_events += 1
	_breath_next = _exertion_time + 11.0

func cloth() -> void:
	# Short actual jacket rustle when a lane input is accepted or a real action begins.
	if _active and _enabled and not _paused and not _cloth.playing:
		_cloth.play()
		cloth_events += 1

func reaction() -> void:
	if _voice_enabled and not _paused and _active:
		_reaction.stream = _clips["reaction"]
		_reaction.play()

func sync_anim(animator: AnimationPlayer, airborne: bool, on_roof: bool) -> void:
	if not is_instance_valid(animator):
		return
	var clip := String(animator.assigned_animation)
	var phase := 0.0
	if animator.has_animation(clip):
		phase = fposmod(animator.current_animation_position / maxf(animator.current_animation_length, 0.001), 1.0)
	contact_sample(clip, fposmod(phase+0.25,1.0) if clip in ["walk","run"] else phase, airborne, on_roof)

func contact_sample(clip: String, phase: float, airborne: bool, on_roof: bool) -> void:
	if not _active or _paused:
		return
	if airborne or clip == "jump" or clip == "roll" or clip == "slide":
		_airborne = airborne or clip == "jump"
		_gait = ""
		_half = -1
		return
	if _airborne:
		_airborne = false
		landings += 1
		foot_contact.emit(-1,on_roof,true)
		_play_contact("metal_land" if on_roof else "gravel_land")
		_gait = ""
		_half = -1
		return
	if clip != "walk" and clip != "run":
		_gait = ""
		_half = -1
		return
	var half := int(floor(fposmod(phase, 1.0) * 2.0))
	if clip == _gait and half == _half:
		return
	# Clip transitions seed phase; avoid an extra hit when switching gait.
	var first := _gait.is_empty()
	var crossing := clip == _gait and half != _half
	_gait = clip
	_half = half
	if not first and not crossing:
		return
	var variants := METAL if on_roof else GRAVEL
	var sample_name := String(variants[_sequence % variants.size()])
	_sequence += 1
	if on_roof:
		metal_contacts += 1
	else:
		gravel_contacts += 1
	foot_contact.emit(half,on_roof,false)
	_play_contact(sample_name)

func _play_contact(sample_name: String) -> void:
	if not _enabled:
		return
	_step.stream = _clips[sample_name]
	_step.play()

# Called by AudioManager after applying the shared default bus layout.
func route_buses() -> void:
	for p: AudioStreamPlayer in [_step,_action,_breath,_cloth]:
		if is_instance_valid(p):
			p.bus=&"Foley"
	for p: AudioStreamPlayer in [_station,_birds]:
		if is_instance_valid(p):
			p.bus=&"Ambient"
	if is_instance_valid(_reaction):
		_reaction.bus=&"Voice"
	if is_instance_valid(_coin):
		_coin.bus=&"UI"
	if is_instance_valid(_feedback_voice):
		_feedback_voice.bus=&"UI"

func shutdown() -> void:
	for p in [_step,_station,_birds,_reaction,_coin,_action,_breath,_cloth,_feedback_voice]:
		if is_instance_valid(p):
			p.stop()
			p.stream = null

	_clips.clear()

func _exit_tree() -> void:
	shutdown()
