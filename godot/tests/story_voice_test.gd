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
	require(cues[-1].begins_with("घोषणा:"), "matching subtitle")
	require(director._voice.stream is AudioStreamOggVorbis and director._voice.playing, "genuine station announcement plays")
	require(director._voice.stream.get_length() > 1.0, "decoded field recording duration")
	director.set_audio_paused(true)
	require(director._voice.stream_paused, "pause freezes actual recorded announcement")
	director.set_audio_paused(false)
	for id in StoryVoice.CUES:
		var clip := director._resolve_stream(id)
		if StoryVoice.REAL_CUES.has(id):
			require(clip is AudioStreamOggVorbis and clip.get_length() > 1.0 and clip.get_length() <= 15.0, "licensed actual field recording for " + id)
		else:
			require(clip == null, "no fabricated or substituted spoken line for " + id)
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
	director.set_audio_enabled(false)
	require(not director._voice.playing, "effects off stops existing dialogue")
	director.reset()
	require(director.play_event("vendor_chai"), "vendor context accepted")
	require(cues[-1].begins_with("विक्रेता:") and not director._voice.playing, "muted voice still has matching caption")
	director.set_audio_enabled(true)
	require(not director._voice.playing, "enabling effects never replays old cues")
	require(director.play_event("incoming_train") and not director._voice.playing, "warning uses caption and the separate spatial train horn, not invented speech")
	director.reset()
	# A playing MP3 decoder is released by the audio server on a later mix.
	await create_timer(0.2).timeout
	director.queue_free()
	music.queue_free()
	await process_frame
	await create_timer(0.1).timeout
	print("story_voice_test failures=", failures, " captions=", cues.size())
	quit(0 if failures == 0 else 1)
