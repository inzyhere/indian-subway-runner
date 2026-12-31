extends Node

## Original captions and stable context IDs. MP3 files are optional; absence is not an error.
## Production assets go in the curated, rights-reviewed story directory only.
signal caption_requested(text: String, duration: float)

const CUES := {
	"case_intro": {"text": "Detective: Arre! Woh ticket lekar bhaag raha hai!", "priority": 20, "cooldown": 8.0, "duration": 3.0},
	"platform_seven": {"text": "PA: Passengers, please pay attention. The next train will arrive on platform seven.", "priority": 30, "cooldown": 40.0, "group": "pa", "duration": 4.0},
	"express_coach": {"text": "Detective: Ticket mil gaya. Ab nazar rakho!", "priority": 20, "cooldown": 25.0, "duration": 3.0},
	"next_station": {"text": "PA: Next stop, Chai Chowk.", "priority": 30, "cooldown": 40.0, "group": "pa", "duration": 3.0},
	"night_yard": {"text": "PA: You are approaching the railway yard.", "priority": 30, "cooldown": 40.0, "group": "pa", "duration": 3.0},
	"bridge_ahead": {"text": "PA: Caution. Bridge ahead.", "priority": 30, "cooldown": 40.0, "group": "pa", "duration": 3.0},
	"gained_ground": {"text": "Detective: Bas, ab zyada door nahi!", "priority": 40, "cooldown": 25.0, "duration": 2.5},
	"caught": {"text": "Detective: Is baar pakad liya. Dobara koshish?", "priority": 100, "cooldown": 0.0, "duration": 3.0},
	"incoming_train": {"text": "PA: Caution. Train approaching ahead.", "priority": 90, "cooldown": 12.0, "duration": 3.0}
}
const APPROVED_ROOT := "res://assets/audio/story/"
const PREVIEW_ROOT := "user://story-voice-preview/"
const PREVIEW_CUES := ["platform_seven", "next_station", "night_yard", "bridge_ahead", "incoming_train"]
const VOICE_GAIN := -2.0
const DUCK_GAIN := 5.0

var _voice: AudioStreamPlayer
var _music: AudioStreamPlayer
var _music_base := -14.0
var _active_priority := -1
var _remaining := 0.0
var _now := 0.0
var _last: Dictionary = {}
var _groups: Dictionary = {}
var _preview := false
var _duck := 0.0

func configure(music: AudioStreamPlayer) -> void:
	_music = music
	_music_base = music.volume_db
	_voice = AudioStreamPlayer.new()
	_voice.name = "StoryVoice"
	_voice.volume_db = VOICE_GAIN
	add_child(_voice)
	# Explicit desktop debug preview only. These files never ship in an export.
	_preview = OS.is_debug_build() and not OS.has_feature("android") and "--private-story-voice-preview" in OS.get_cmdline_user_args()

func reset() -> void:
	_now = 0.0
	_last.clear()
	_groups.clear()
	_remaining = 0.0
	_active_priority = -1
	if is_instance_valid(_voice):
		_voice.stop()
		_voice.stream = null
	_duck = 0.0
	if is_instance_valid(_music):
		_music.volume_db = _music_base
	caption_requested.emit("", 0.0)

func set_audio_paused(value: bool) -> void:
	if is_instance_valid(_voice):
		_voice.stream_paused = value

func advance(dt: float) -> void:
	_now += maxf(0.0, dt)
	var was_active := _remaining > 0.0
	_remaining = maxf(0.0, _remaining - dt)
	if was_active and _remaining == 0.0:
		_active_priority = -1
		caption_requested.emit("", 0.0)
	var playing := is_instance_valid(_voice) and _voice.playing
	_duck = move_toward(_duck, DUCK_GAIN if playing else 0.0, dt * (62.5 if playing else 14.3))
	if is_instance_valid(_music):
		_music.volume_db = _music_base - _duck

func play_event(id: String) -> bool:
	if not CUES.has(id):
		return false
	var cue: Dictionary = CUES[id]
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
	_remaining = float(cue["duration"])
	if is_instance_valid(_voice):
		_voice.stop()
		_voice.stream = _resolve_stream(id)
		if _voice.stream != null:
			_remaining = maxf(_remaining, _voice.stream.get_length() + 0.25)
			_voice.play()
	caption_requested.emit(String(cue["text"]), _remaining)
	return true

func _resolve_stream(id: String) -> AudioStream:
	var shipped := APPROVED_ROOT + id + ".mp3"
	if ResourceLoader.exists(shipped, "AudioStream"):
		return load(shipped) as AudioStream
	if _preview and id in PREVIEW_CUES:
		var local := PREVIEW_ROOT + id + ".mp3"
		if FileAccess.file_exists(local):
			var f := FileAccess.open(local, FileAccess.READ)
			if f != null and f.get_length() <= 2 * 1024 * 1024:
				return AudioStreamMP3.load_from_file(local)
	return null
