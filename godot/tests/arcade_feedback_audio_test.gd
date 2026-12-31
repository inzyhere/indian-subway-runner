extends SceneTree
const Field = preload("res://scripts/audio/field_audio.gd")
const Story = preload("res://scripts/audio/story_voice.gd")
var checks := 0
var failures := 0
func _initialize() -> void:
	call_deferred("_run")
func check(ok: bool, detail: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",detail)
func _run() -> void:
	var field:=Field.new()
	root.add_child(field)
	field.configure()
	check(not field.feedback("powerup_activate"),"pickup sound ignored outside active run")
	check(field.feedback("box_open"),"real claimed gift sound can play in results")
	check(field._feedback_voice.stream==field._clips["arcade_box_open"] and field._feedback_voice.bus==&"UI","real recorded cardboard routed UI")
	check(not field.feedback("box_open"),"duplicate reward event throttled")
	field._feedback_voice.stop()
	field.set_active(true)
	check(field.feedback("powerup_activate"),"real switch activation")
	check(not field.feedback("powerup_activate"),"duplicate switch event suppressed")
	check(field.feedback("magnet_activate") and field.last_feedback_kind=="magnet_activate","distinct magnet snap higher priority")
	check(field.feedback("near_miss") and field._feedback_voice.bus==&"Foley","real air movement uses separate foley routing")
	check(not field.feedback("powerup_expire"),"low-priority expiry cannot interrupt close pass")
	field.action("impact",false)
	check(not field._feedback_voice.playing and field._action.stream==field._clips["gravel_impact"],"impact preempts obsolete close-pass noise")
	check(field.feedback("powerup_expire"),"actual expiration has own switch clip")
	check(field._feedback_voice.stream==field._clips["arcade_power_off"],"expiry distinct from activation")
	check(field.feedback("lane_change"),"accepted lane alias uses recorded cloth")
	check(not field.feedback("lane_change"),"lane alias doesn't stack cloth")
	field.set_active(false)
	check(field.feedback("skin_unlock") and field._feedback_voice.stream==field._clips["arcade_unlock"],"actual unlock feedback after durable purchase")
	check(not field.feedback("new_record"),"caught result never requests applause")
	field._feedback_voice.stop()
	check(not field.feedback("new_record") and not field._clips.has("arcade_record_clap"),"personal best is silent and no clapping clip is loaded")
	field.action("caught",true)
	check(field._action.stream==field._clips["metal_impact"] and field._action.bus==&"Foley","metallic contact chooses real recorded metal impact")
	field.action("caught",false)
	check(field._action.stream==field._clips["gravel_impact"],"nonmetal contact preserves gravel impact")
	field._feedback_voice.stream=field._clips["arcade_box_open"]
	field._feedback_voice.play()
	await create_timer(0.04).timeout
	field.set_paused(true)
	check(field._feedback_voice.stream_paused and not field.feedback("skin_unlock"),"feedback pauses without queued stale event")
	field.set_paused(false)
	field.set_enabled(false)
	check(not field._feedback_voice.playing and not field.feedback("new_record"),"effects off silences all feedback")
	field.set_enabled(true)
	check(not field._feedback_voice.playing,"effects on does not replay old feedback")
	var names: Dictionary={}
	for key: String in Field.FEEDBACK:
		var spec: Dictionary=Field.FEEDBACK[key]
		var stream:=field._clips.get(spec["clip"]) as AudioStreamOggVorbis
		check(stream!=null and stream.get_length()>0.1 and stream.get_length()<3.0 and not stream.loop,"real finite one-shot "+key)
		names[String(spec["clip"])]=true
	check(names.size()==6 and field.feedback_events.size()>=6,"six independent listed resources")
	var music:=AudioStreamPlayer.new()
	root.add_child(music)
	var story:=Story.new()
	root.add_child(story)
	story.configure(music)
	var new_ids=["run_start","phone_owner_reacts","chase_start","near_miss","powerup","new_record","caught_confirmed","phone_recovered"]
	for id: String in new_ids:
		story.reset()
		check(story.play_event(id),"new original line accepted as caption "+id)
		check(story._resolve_stream(id)==null and not story._voice.playing and not story.audible_cue_active(),"NO invented recorded words "+id)
		var text:=String(Story.CUES[id]["text"])
		check(not text.is_empty() and not String(Story.ORIGINAL_ENGLISH_CAPTIONS[id]).is_empty(),"bilingual authored texts "+id)
		if story.has_method("caption_text"):
			check(story.call("caption_text","english",text)==Story.ORIGINAL_ENGLISH_CAPTIONS[id] and story.call("caption_text","off",text)=="","integrated caption resolver/off "+id)
	story.reset()
	check(story.play_event("phone_owner_reacts") and not story.play_event("powerup"),"important cinematic line preempts incidental caption")
	story.advance(1.8)
	check(story.play_event("chase_start"),"next cinematic event after prior caption duration")
	check(story._resolve_stream("platform_seven") is AudioStreamOggVorbis,"actual documented field PA retained")
	check(story._resolve_stream("vendor_chai")==null,"chai phrase still explicitly absent")
	story.reset()
	field.reset()
	check(field.feedback_events.is_empty() and not field._feedback_voice.playing,"replay resets feedback receipts")
	field.shutdown()
	check(field._feedback_voice.stream==null,"feedback decoder drained")
	story.queue_free()
	field.queue_free()
	music.queue_free()
	await create_timer(0.2).timeout
	print("arcade_feedback_audio_test checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)
