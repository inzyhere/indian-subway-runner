extends Node
## Real, licensed field recordings. Foot contact events follow animation phase,
## not a looping running sample or the speed of the scrolling scenery.
const ROOT := "res://assets/audio/environment/real/"
const GRAVEL := ["gravel_a", "gravel_b", "gravel_c"]
const METAL := ["metal_a", "metal_b"]
var _clips: Dictionary = {}
var _step: AudioStreamPlayer
var _station: AudioStreamPlayer
var _birds: AudioStreamPlayer
var _reaction: AudioStreamPlayer
var _coin: AudioStreamPlayer
var coin_events := 0
var _enabled := true
var _paused := false
var _active := false
var _gait := ""
var _half := -1
var _airborne := false
var _sequence := 0
var gravel_contacts := 0
var metal_contacts := 0
var landings := 0

func _player(label: String, gain: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.name = label
	p.volume_db = gain
	add_child(p)
	return p

func configure() -> void:
	for clip in GRAVEL + METAL + ["gravel_land", "metal_land", "station_crowd", "sparrow", "reaction", "coin_collect"]:
		_clips[clip] = load(ROOT + clip + ".ogg") as AudioStreamOggVorbis
	_step = _player("RealFootContacts", -9.0)
	_station = _player("RealStationCrowd", -22.0)
	_birds = _player("RealBirds", -25.0)
	_reaction = _player("HumanReaction", -9.0)
	_coin = _player("CoinCollection", -3.0)
	_coin.stream = _clips["coin_collect"]
	var station := (_clips["station_crowd"] as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
	station.loop = true
	_station.stream = station
	var birds := (_clips["sparrow"] as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
	birds.loop = true
	_birds.stream = birds

func set_enabled(value: bool) -> void:
	_enabled = value
	if not value:
		_stop()
	elif _active and not _paused:
		_start_ambience()

func set_paused(value: bool) -> void:
	_paused = value
	for p in [_step, _station, _birds, _reaction, _coin]:
		p.stream_paused = value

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

func _start_ambience() -> void:
	if not _enabled or _paused:
		return
	if not _station.playing:
		_station.play()
	if not _birds.playing:
		_birds.play()

func _stop() -> void:
	for p in [_step, _station, _birds, _reaction, _coin]:
		p.stop()

func reset() -> void:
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

func coin() -> void:
	if _active and _enabled and not _paused:
		_coin.play()
		coin_events += 1

func reaction() -> void:
	if _enabled and not _paused and _active:
		_reaction.stream = _clips["reaction"]
		_reaction.play()

func sync_anim(animator: AnimationPlayer, airborne: bool, on_roof: bool) -> void:
	if not is_instance_valid(animator):
		return
	var clip := String(animator.assigned_animation)
	var phase := 0.0
	if animator.has_animation(clip):
		phase = fposmod(animator.current_animation_position / maxf(animator.current_animation_length, 0.001), 1.0)
	contact_sample(clip, phase, airborne, on_roof)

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
	_play_contact(sample_name)

func _play_contact(sample_name: String) -> void:
	if not _enabled:
		return
	_step.stream = _clips[sample_name]
	_step.play()
