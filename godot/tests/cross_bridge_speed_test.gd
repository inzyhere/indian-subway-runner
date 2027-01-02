extends SceneTree
const Roof=preload("res://scripts/world/roof_course.gd")
const Motor=preload("res://scripts/player/runner_motor.gd")
func _initialize()->void:
	call_deferred("_run")
func _run()->void:
	var game:Node=(load("res://main.tscn") as PackedScene).instantiate()
	game.presentation_audio_enabled=false
	game.progress_persistence_enabled=false
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	for speed:float in [15.0,18.0,24.0,30.0,36.0]:
		game._reset_run(true,42)
		game._speed=speed
		game._distance=100-Roof.COURSE_HALF-2
		game._capture_witness_enabled=true
		game._spawn_wave({"center":100.0,"safe_lane":1,"blocked_lane":0,"kind":"low","reward":"","roof":true})
		var before:float=game._gap
		while game._distance<100+Roof.COURSE_HALF+3:
			game._capture_bridge_drive()
			game._previous_feet=Vector3(game._motor.x,game._motor.y+game._roof_floor,0)
			game._tick_displacement=speed*Motor.STEP
			game._distance+=game._tick_displacement
			game._update_player(Motor.STEP)
			for item in game._obstacles:
				(item["node"] as Node3D).position.z+=game._tick_displacement
			for item in game._coins:
				(item["node"] as Node3D).position.z+=game._tick_displacement
			game._check_collisions()
		assert(game._bridge_phase==4,"playable cross-track bridge must return at virtual speed "+str(speed))
		assert(game._bridge_ticks>0,"actually supported on bridge")
		assert(game._gap==before,"no bridge/training collision")
		assert(game._roof_floor==0,"returns to ground")
	# Independent ordinary route remains available under the arcade deck.
	game._reset_run(true,42)
	game._motor.lane=2
	game._motor.x=2.6
	game._speed=28.0
	game._distance=100-Roof.COURSE_HALF-2
	game._spawn_wave({"center":100.0,"safe_lane":1,"blocked_lane":0,"kind":"low","reward":"","roof":true})
	var before:float=game._gap
	while game._distance<100+Roof.COURSE_HALF+3:
		game._previous_feet=Vector3(game._motor.x,game._motor.y+game._roof_floor,0)
		game._tick_displacement=game._speed*Motor.STEP
		game._distance+=game._tick_displacement
		game._update_player(Motor.STEP)
		for item in game._obstacles:
			(item["node"] as Node3D).position.z+=game._tick_displacement
		game._check_collisions()
	assert(game._gap==before and game._roof_floor==0,"safe alternate ground path")
	# Verify the gameplay camera shortens below the real playable deck
	# and returns to its original angle; collision geometry is untouched.
	game._reset_run(true,42)
	game._spawn_obstacle(2,"consist",2.5,1.0,true)
	var entry:Dictionary=game._obstacles.back()
	var bridge:Node3D=entry["node"]
	game._player.position=Vector3(0,.11,0)
	game._camera_desired=Vector3(0,4.8,6.8)
	game._update_bridge_camera_clearance(Motor.STEP)
	assert(game._bridge_camera_fraction<1.0 and game._camera.position.y<Roof.BRIDGE_HEIGHT-Roof.BRIDGE_THICKNESS-.31)
	assert(bridge.get_node("ArcadeBridge").visible and not entry["hit"])
	bridge.position.z=50.0
	for i in range(100): game._update_bridge_camera_clearance(Motor.STEP)
	assert(game._bridge_camera_fraction==1.0 and game._camera.position.is_equal_approx(game._camera_desired))
	print("cross_bridge_speed_test failures=0 speeds=5 ground_alternate=true camera_boom=true")
	game.queue_free()
	await process_frame
	quit()
