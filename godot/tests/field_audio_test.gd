extends SceneTree
const Field = preload("res://scripts/audio/field_audio.gd")
var failures := 0
func _initialize() -> void:
	call_deferred("_run")
func require(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",detail)
func _run() -> void:
	var field := Field.new()
	root.add_child(field)
	field.configure()
	field.set_active(true)
	require(field._station.playing and field._birds.playing,"licensed ambient loops start")
	field.contact_sample("idle",0.0,false,false)
	require(field.gravel_contacts==0,"no stationary footsteps")
	field.contact_sample("walk",0.0,false,false)
	field.contact_sample("walk",0.1,false,false)
	field.contact_sample("walk",0.49,false,false)
	require(field.gravel_contacts==1,"one step per phase crossing")
	field.contact_sample("walk",0.5,false,false)
	require(field.gravel_contacts==2,"opposite foot lands")
	field.contact_sample("run",0.0,false,false)
	require(field.gravel_contacts==2,"gait changes don't duplicate a contact")
	field.contact_sample("run",0.5,false,false)
	require(field.gravel_contacts==3,"run cadence")
	field.contact_sample("jump",0.5,true,false)
	field.contact_sample("jump",0.9,true,false)
	require(field.gravel_contacts==3 and field.landings==0,"silent airborne")
	field.contact_sample("run",0.1,false,true)
	require(field.landings==1 and field._step.stream == field._clips["metal_land"],"roof landing uses metal")
	field.contact_sample("run",0.5,false,true)
	require(field.metal_contacts==1,"roof footstep uses metal")
	field.set_paused(true)
	field.contact_sample("run",0.0,false,true)
	require(field.metal_contacts==1 and field._station.stream_paused,"pause freezes sound and contact processing")
	field.set_paused(false)
	field.set_enabled(false)
	require(not field._station.playing and not field._step.playing and not field._birds.playing,"effects off stops field audio")
	field.set_enabled(true)
	require(field._station.playing and not field._step.playing,"enabling resumes ambience, not stale step")
	field.reset()
	require(not field._station.playing and field.gravel_contacts==0,"retry resets field audio")
	await create_timer(0.2).timeout
	field.queue_free()
	await process_frame
	print("field_audio_test failures=",failures)
	quit(0 if failures==0 else 1)
