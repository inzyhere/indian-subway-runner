extends SceneTree
const Chase = preload("res://scripts/player/chase_presentation.gd")
const Intro = preload("res://scripts/world/intro_course.gd")
const Motor = preload("res://scripts/player/runner_motor.gd")
const Contacts = preload("res://scripts/player/swept_contacts.gd")
const Profiles = preload("res://scripts/world/hazard_profiles.gd")
var failures := 0
func require(ok: bool,msg: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",msg)
func _initialize() -> void:
	var c := Chase.new()
	c.reset()
	var prior_x := 0.0
	var prior_y := 0.0
	var motor := Motor.new()
	var d := 0.0
	var jumped := false
	var slid := false
	var delayed_jump := false
	var delayed_crouch := false
	var first_action_frame := -1
	var delayed_action_frame := -1
	for tick in range(420):
		# Replay the exact authored opening via the real motor, with no
		# input bypass or mocked collision result.
		var v := 18.0
		if not jumped and d+v*0.28>=Intro.LOW_CENTER:
			jumped = motor.jump()
			first_action_frame = tick
		if not slid and d+v*0.23>=Intro.HIGH_CENTER:
			slid = motor.slide()
		var y0 := motor.y
		var slide0 := motor.slide_ticks
		var d0 := d
		motor.step()
		d += v*Motor.STEP
		var cue := c.update(motor.x,motor.y,0,motor.slide_ticks,motor.air_ticks,motor.vx,8.0,v,Motor.STEP)
		if int(cue["air"])>0:
			delayed_jump = true
			if delayed_action_frame<0: delayed_action_frame=tick
		if int(cue["slide"])>0:
			delayed_crouch = true
		for event in Intro.EVENTS:
			var pos := float(event["center"])
			var height := 1.10 if Motor.is_low_slide(slide0) and Motor.is_low_slide(motor.slide_ticks) else 1.85
			for s in Profiles.volumes(event["kind"]):
				var x := float(Motor.LANES[int(event["lane"])])+float(s["x"])
				require(Contacts.solid(Vector3(-x,y0,d0-pos),Vector3(-x,motor.y,d-pos),s["width"],s["depth"],s["bottom"],s["top"],height)==INF,"authored opening actual swept collision")
		if tick==10:
			require(float(cue["z"])<2.0,"pursuer starts close")
	require(jumped and slid and delayed_jump and delayed_crouch,"pursuer repeats the player's real action history")
	require(delayed_action_frame>first_action_frame,"pursuit actions are delayed, not mirroring same frame")
	require(c.follow_z>3.0,"clean play expands visual pursuit gap")
	for tick in range(120):
		c.update(2.6,0,0,0,0,0,2.0,18,Motor.STEP)
	require(c.follow_z<2.0 and c.follow_x>1.5,"mistake brings pursuit close in same lane")
	require(absf(c.camera_x-2.6*.45)<.01,"high camera follows 45% of actual player X")
	require(c.samples.size()==Chase.CAPACITY,"history is bounded")
	print("chase_presentation_test failures=",failures)
	quit(0 if failures==0 else 1)
