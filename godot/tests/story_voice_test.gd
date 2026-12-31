extends SceneTree

const StoryVoice = preload("res://scripts/audio/story_voice.gd")
var failures := 0
var cues: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func require(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", message)

func _run() -> void:
	var music := AudioStreamPlayer.new()
	root.add_child(music)
	var director := StoryVoice.new()
	root.add_child(director)
	director.configure(music)
	director.caption_requested.connect(func(text: String, _time: float): cues.append(text))
	require(not director.play_event("not_a_real_cue"), "unknown ID rejected")
	require(director.play_event("case_intro"), "intro accepted")
	require(not director.play_event("express_coach"), "equal-priority line dropped instead of queueing")
	require(director.play_event("incoming_train"), "warning preempts intro")
	require(not director.play_event("case_intro"), "lower-priority line cannot interrupt warning")
	director.advance(5.0)
	require(not director.play_event("incoming_train"), "per-cue cooldown")
	require(director.play_event("platform_seven"), "PA eligible")
	require(cues[-1].begins_with("PA:"), "matching subtitle")
	if "--private-story-voice-preview" in OS.get_cmdline_user_args():
		require(director._voice.stream is AudioStreamMP3, "private sample MP3 loads")
		require(director._voice.stream.get_length() > 1.0, "decoded sample duration")
	else:
		require(director._voice.stream == null, "unavailable voice still shows original caption")
	director.advance(10.0)
	require(not director.play_event("next_station"), "global PA spacing avoids chatter pileup")
	director.advance(40.0)
	require(director.play_event("next_station"), "PA resumes later")
	require(director.play_event("caught"), "catch overrides stale PA")
	director.advance(4.0)
	var n := cues.size()
	director.advance(1.0)
	require(cues.size() == n, "caption cleared only once")
	director.reset()
	require(director.play_event("case_intro"), "retry resets event cooldowns")
	require(music.volume_db == 0.0, "retry restored original volume")
	print("story_voice_test failures=", failures, " captions=", cues.size())
	quit(0 if failures == 0 else 1)
