extends Node

## Original captions and stable context IDs. MP3 files are optional; absence is not an error.
## Production assets go in the curated, rights-reviewed story directory only.
signal caption_requested(text: String, duration: float)
signal cue_started(id: String, audio_playing: bool)
const RailBank=preload("res://scripts/audio/rail_voice_bank.gd")
var _rail_bank=RailBank.new()
var _rail_chapter:=""
var _rail_runner:=""
var _rail_owner:=""
var _rail_index:=0
var _active_rail:Dictionary={}
var _ambient_cue:=""

const CUES := {
	# Original scripted subtitles only until a matching authorized performer
	# recording is approved. Never resolve to unrelated reaction/PA audio.
	"run_start": {"text":"चलो, शुरू करते हैं!","priority":22,"cooldown":45.0,"duration":1.5},
	"phone_owner_reacts": {"text":"अरे! मेरा फोन!","priority":70,"cooldown":12.0,"duration":1.7},
	"chase_start": {"text":"रुको!","priority":75,"cooldown":15.0,"duration":1.3},
	"near_miss": {"text":"बाल-बाल बचे!","priority":45,"cooldown":12.0,"duration":1.5},
	"powerup": {"text":"अब मज़ा आएगा!","priority":25,"cooldown":12.0,"duration":1.6},
	"new_record": {"text":"कमाल कर दिया!","priority":60,"cooldown":15.0,"duration":1.7},
	"caught_confirmed": {"text":"पकड़े गए!","priority":100,"cooldown":0.0,"duration":1.5},
	"phone_recovered": {"text":"फोन मिल गया!","priority":105,"cooldown":8.0,"duration":1.5},
	"case_intro": {"text": "फोन का मालिक चौंक गया।", "priority": 20, "cooldown": 8.0, "duration": 3.0},
	"platform_seven": {"text": "घोषणा: [स्टेशन की वास्तविक घोषणा]", "priority": 30, "cooldown": 40.0, "group": "pa", "duration": 4.0},
	"express_coach": {"text": "पीछे फोन का मालिक है।", "priority": 20, "cooldown": 25.0, "duration": 3.0},
	"next_station": {"text": "चाय चौक स्टेशन", "priority": 30, "cooldown": 40.0, "group": "pa", "duration": 3.0},
	"night_yard": {"text": "आगे रेल यार्ड है।", "priority": 30, "cooldown": 40.0, "group": "pa", "duration": 3.0},
	"bridge_ahead": {"text": "आगे पुल है।", "priority": 30, "cooldown": 40.0, "group": "pa", "duration": 3.0},
	"gained_ground": {"text": "फोन का मालिक पास है।", "priority": 40, "cooldown": 25.0, "duration": 2.5},
	"caught": {"text": "फोन वापस मिल गया।", "priority": 100, "cooldown": 0.0, "duration": 3.0},
	"incoming_train": {"text": "सावधान! सामने ट्रेन है!", "priority": 90, "cooldown": 12.0, "duration": 3.0},
	"vendor_chai": {"text": "विक्रेता: [चाय वाला पास है]", "priority": 10, "cooldown": 14.0, "duration": 2.4}
}
# Only documented, genuine field recordings. No synthesized speech, no
# unreviewed files, and no caption presented as a transcript of another voice.
const ORIGINAL_ENGLISH_CAPTIONS := {
	"run_start":"Let's get moving!",
	"phone_owner_reacts":"Hey! My phone!",
	"chase_start":"Stop!",
	"near_miss":"That was close!",
	"powerup":"Now we're talking!",
	"new_record":"What a run!",
	"caught_confirmed":"Caught!",
	"phone_recovered":"Got my phone back!",
}
const ENGLISH_CAPTIONS := {
	"case_intro":"The phone owner looks surprised.",
	"platform_seven":"Station announcement",
	"express_coach":"The phone owner is behind.",
	"next_station":"Chai Chowk station",
	"night_yard":"Railway yard ahead.",
	"bridge_ahead":"Bridge ahead.",
	"gained_ground":"The phone owner is getting closer.",
	"caught":"The phone has been recovered.",
	"incoming_train":"Train approaching!",
	"vendor_chai":"Tea vendor nearby."
}
func caption_text(language:String,text:String)->String:
	if text.is_empty() or language=="off": return ""
	if not _active_rail.is_empty():return _rail_bank.caption(_active_rail,language)
	return String(ORIGINAL_ENGLISH_CAPTIONS.get(active_id,ENGLISH_CAPTIONS.get(active_id,""))) if language=="english" else text

const REAL_ROOT := "res://assets/audio/environment/real/"
const REAL_CUES := {"platform_seven": "station_pa"}
const VOICE_GAIN := -6.0
const DUCK_GAIN := 5.0

var _voice: AudioStreamPlayer
var _music: AudioStreamPlayer
var _music_base := -14.0
var _music_target := -14.0
var _active_priority := -1
var _remaining := 0.0
var _now := 0.0
var _last: Dictionary = {}
var _groups: Dictionary = {}
var _duck := 0.0
var _audio_enabled := true
var _external_mix := false
var active_id := ""

func configure(music: AudioStreamPlayer) -> void:
	_music = music
	_music_base = music.volume_db
	_music_target = _music_base
	_voice = AudioStreamPlayer.new()
	_voice.name = "StoryVoice"
	_voice.volume_db = VOICE_GAIN
	_voice.bus = &"Voice" if AudioServer.get_bus_index(&"Voice")>=0 else &"Master"
	add_child(_voice)

func interrupt_rail_ambient() -> void:
	if _rail_chapter.is_empty() or active_id not in ["vendor_chai","platform_seven","next_station"]:return
	_active_rail.clear()
	_remaining=0.0
	_active_priority=-1
	active_id=""
	if is_instance_valid(_voice):
		_voice.stop()
		_voice.stream=null
	caption_requested.emit("",0.0)

func reset() -> void:
	# A quick retry must not replay a nearby ambient line immediately.
	var saved_ambient:Dictionary={}
	var prior_pa:=float(_groups.get("pa",-100000.0))-_now
	if not _rail_chapter.is_empty():
		for id in ["vendor_chai","platform_seven","next_station"]:
			if _last.has(id):saved_ambient[id]=float(_last[id])-_now
	_active_rail.clear()
	_rail_index=0
	_now = 0.0
	_last.clear()
	_groups.clear()
	if not _rail_chapter.is_empty():
		_last.merge(saved_ambient,true)
		if prior_pa>=-40.0:_groups["pa"]=prior_pa
	_remaining = 0.0
	_active_priority = -1
	active_id = ""
	if is_instance_valid(_voice):
		_voice.stop()
		_voice.stream = null
	_duck = 0.0
	if is_instance_valid(_music) and not _external_mix:
		_music.volume_db = _music_base
	caption_requested.emit("", 0.0)

func set_audio_enabled(value: bool) -> void:
	_audio_enabled = value
	if not value and is_instance_valid(_voice):
		_voice.stop()
		# Captions remain active, and enabling audio later does not replay an old cue.

func set_audio_paused(value: bool) -> void:
	if value:interrupt_rail_ambient()
	if is_instance_valid(_voice):
		_voice.stream_paused = value

func advance(dt: float) -> void:
	_now += maxf(0.0, dt)
	var was_active := _remaining > 0.0
	_remaining = maxf(0.0, _remaining - dt)
	if was_active and _remaining == 0.0:
		_active_priority = -1
		active_id = ""
		caption_requested.emit("", 0.0)
	advance_mix(dt)

func set_external_mix(value: bool) -> void:
	_external_mix = value
	if value and is_instance_valid(_voice):
		_voice.bus = &"Voice"

func audible_cue_active() -> bool:
	return _audio_enabled and is_instance_valid(_voice) and _voice.playing and not _voice.stream_paused

func set_music_target(gain: float) -> void:
	_music_target = gain

func advance_mix(dt: float) -> void:
	_music_base = move_toward(_music_base, _music_target, maxf(0.0, dt) * 12.0)
	var playing := is_instance_valid(_voice) and _voice.playing and not _voice.stream_paused
	_duck = move_toward(_duck, DUCK_GAIN if playing else 0.0, dt * (62.5 if playing else 14.3))
	if is_instance_valid(_music) and not _external_mix:
		_music.volume_db = _music_base - _duck

func set_rail_context(chapter:String,runner:String,owner:String)->void:
	if chapter!=_rail_chapter:interrupt_rail_ambient()
	_rail_chapter=chapter
	_rail_runner=runner
	_rail_owner=owner
	if not chapter.is_empty():_rail_bank.prepare()

func _rail_override(id:String)->Dictionary:
	if _rail_chapter.is_empty():return {}
	match id:
		"phone_owner_reacts":return _rail_bank.cue(_rail_owner+"_owner_intro")
		"chase_start","run_start":return _rail_bank.cue(_rail_runner+"_runner_intro")
		"caught_confirmed":return _rail_bank.cue(_rail_runner+"_runner_recovery")
		"phone_recovered","caught":return _rail_bank.cue(_rail_owner+"_owner_recovery")
		"vendor_chai":
			if not _ambient_cue.is_empty():return _rail_bank.cue(_ambient_cue)
		"platform_seven","next_station":
			var row=_rail_bank.contextual(_rail_chapter,_rail_index)
			_rail_index+=1
			return row
	return {}

func play_rail_ambient(cue_id:String)->bool:
	if _rail_chapter.is_empty() or _rail_bank.cue(cue_id).is_empty():return false
	_ambient_cue=cue_id
	var played:=play_event("vendor_chai")
	_ambient_cue=""
	return played

func play_event(id: String) -> bool:
	if not CUES.has(id):
		return false
	var cue: Dictionary = CUES[id]
	var rail:=_rail_override(id)
	var priority := int(cue["priority"])
	if _remaining > 0.0 and priority <= _active_priority:
		return false
	if _now - float(_last.get(id, -100000.0)) < float(cue["cooldown"]):
		return false
	var group := String(cue.get("group", ""))
	if not group.is_empty() and _now - float(_groups.get(group, -100000.0)) < 40.0:
		return false

	_last[id] = _now
	if not group.is_empty():
		_groups[group] = _now
	_active_priority = priority
	active_id = id
	_active_rail=rail
	_remaining = float(cue["duration"])
	if is_instance_valid(_voice):
		_voice.stop()
		_voice.stream = _rail_bank.approved_audio(rail) if not rail.is_empty() else _resolve_stream(id)
		if _voice.stream != null:
			_remaining = maxf(_remaining, _voice.stream.get_length() + 0.25)
			if _audio_enabled:
				_voice.play()
	cue_started.emit(id, is_instance_valid(_voice) and _voice.playing)
	caption_requested.emit(String(rail.get("text","")) if not rail.is_empty() else String(cue["text"]), _remaining)
	return true

func _resolve_stream(id: String) -> AudioStream:
	if not REAL_CUES.has(id):
		return null
	var path := REAL_ROOT + String(REAL_CUES[id]) + ".ogg"
	if ResourceLoader.exists(path, "AudioStream"):
		return load(path) as AudioStream
	return null
