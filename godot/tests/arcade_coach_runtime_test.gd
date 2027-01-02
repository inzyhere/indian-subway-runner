extends SceneTree
const Route=preload("res://scripts/world/route_planner.gd")
const Coach=preload("res://scripts/world/arcade_coach.gd")
const Motor=preload("res://scripts/player/runner_motor.gd")
const STEP:=1.0/60.0
func _initialize()->void:
	call_deferred("_run")
func _fixed_tick(game:Node,speed:float)->void:
	game._previous_feet=Vector3(game._motor.x,game._motor.y+game._roof_floor,0)
	game._previous_slide_ticks=game._motor.slide_ticks
	game._tick_displacement=speed*STEP
	var before:float=game._distance
	game._distance+=game._tick_displacement
	game._update_player(STEP)
	for e in game._obstacles:
		var node:=e["node"] as Node3D
		e["previous_z"]=node.position.z
		node.position.z+=game._entry_motion(e,before,game._distance,STEP)
	for q in game._coins:
		(q["node"] as Node3D).position.z+=game._tick_displacement
	for q in game._powerups:
		(q["node"] as Node3D).position.z+=game._tick_displacement
	game._check_collisions()
func _run()->void:
	var game:Node=(load("res://main.tscn") as PackedScene).instantiate()
	game.presentation_audio_enabled=false
	game.progress_persistence_enabled=false
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	for speed:float in [18.0,27.0,36.0]:
		# Explicitly select the authored optional rooftop showcase before seed reset.
		# Ordinary production generation uses a different, certified ground witness.
		game._capture_witness_enabled=true
		game._reset_run(true,7)
		game._speed=speed
		var p:=Route.plan_pattern(0,12.0,speed,1,7)
		game._spawn_wave(p)
		var count:int=game._dynamic.get_child_count()
		var coach_node:=game._obstacles[0]["node"] as Node3D
		var art:=coach_node.get_node("CoachArt/NormalizedImport") as Node3D
		var box:=Coach.bounds(art)
		assert(absf(box.size.z-14.0)<0.002 and absf(box.end.y-3.2)<0.002 and absf(box.position.y-Coach.RAIL_TOP)<0.002)
		var launched:=false
		for t in range(600):
			game._capture_route_drive()
			_fixed_tick(game,speed)
			launched=launched or game._capture_parkour_phase>0
			assert(game._dynamic.get_child_count()==count,"no new node after pool warmup")
			if game._capture_roof_transfer:
				break
		assert(game._running and launched and game._capture_roof_transfer and game._support_solver.grounded and absf(game._support_solver.y-3.2)<0.002,"actual coach ramp and adjacent roof transfer at speed "+str(speed))
		print("ACTUAL_COACH_TRANSFER speed=",speed," at=",game._distance," y=",game._support_solver.y," lane=",game._motor.lane)
		# Separate physical witness starts on the ramp lane of G. This is the
		# optional game-only moving roof path, not the ordinary ground witness.
		game._reset_run(true,7)
		game._capture_witness_enabled=false
		game._speed=speed
		var moving_p:=Route.plan_pattern(7,12.0,speed,0,7)
		var moving_h:Dictionary=moving_p["hazards"][0]
		var ramp_h:Dictionary=moving_p["hazards"][1]
		game._spawn_wave(moving_p)
		var moving:Dictionary=game._obstacles[0]
		var moving_node:=moving["node"] as Node3D
		var ramp_lane:=int(ramp_h["lane"])
		game._motor.lane=ramp_lane
		game._motor.x=float(Motor.LANES[ramp_lane])
		var target_lane:=int(moving_h["lane"])
		var jumped:=false
		var landed:=false
		var transfer_velocity:=speed+float(moving_h["move_speed"])
		var moving_support:=2*int(moving["id"])
		for t in range(600):
			if not jumped and game._support_solver.grounded and absf(game._roof_floor-3.2)<0.002 and moving_node.position.z>=-transfer_velocity*2.0*Route.JUMP_VELOCITY/Route.GRAVITY:
				game._jump()
				game._move_lane(target_lane-ramp_lane)
				jumped=true
			_fixed_tick(game,speed)
			if jumped and game._support_solver.grounded and game._support_solver.support_id==moving_support:
				landed=true
				break
			if not game._running:
				break
		assert(game._running and jumped and landed and game._motor.lane==target_lane and absf(game._support_solver.y-3.2)<0.002,"actual moving train roof landing at "+str(speed))
		print("ACTUAL_MOVING_ROOF_TRANSFER speed=",speed," extra=",moving_h["move_speed"]," y=",game._support_solver.y," lane=",game._motor.lane)
	# Any genuine oncoming front impact is terminal.
	game._reset_run(true,7)
	game._spawn_obstacle(1,"moving_coach",-6.9)
	game._previous_feet=Vector3.ZERO
	game._tick_displacement=.6
	game._check_collisions()
	assert(not game._running,"moving coach ground front ends run")
	game._reset_run(true,7)
	game._spawn_obstacle(1,"moving_coach",-6.9)
	game._shield_charges=1
	game._previous_feet=Vector3.ZERO
	game._tick_displacement=.6
	game._check_collisions()
	assert(not game._running and game._caught_active,"legacy shield cannot absorb first genuine impact")
	assert(game._gameplay_pool.exhausted==0 and game._gameplay_pool.rejected_waves==0)
	# Trigger each item via the real wallet/coin contact path.
	game._reset_run(true,7)
	for i in range(12):
		game._spawn_coin(1,0.0)
		game._collect_coin(game._coins.size()-1)
	assert(game._gear.board.visible)
	game._spawn_obstacle(1,"moving_coach",-6.9)
	game._previous_feet=Vector3.ZERO
	game._tick_displacement=.6
	game._check_collisions()
	assert(game._running and not game._gear.board.visible and game._gear.grace>0)
	game._gear.tick(1.3,0)
	for i in range(16):
		game._spawn_coin(1,0.0)
		game._collect_coin(game._coins.size()-1)
	game._gear.tick(1.0,0)
	game._update_player(STEP)
	assert(game._gear.jet.visible and game._player.position.y>=game.Skyrail.JET_CRUISE)
	# Actual gameplay crosses a physical bridge in cruise. Camera stays
	# above its geometry, the playable deck remains, and flight expires safely.
	game._spawn_obstacle(2,"consist",-8.0,1.0,true)
	var bridge:Node3D=game._obstacles.back()["node"]
	assert(not game._jet_transition_clear())
	game._gear.remaining=game.Skyrail.JET_TRANSITION
	game._route.reset(7,10000.0)
	game._tutorial_spawned=true
	for i in range(12): game._physics_process(STEP)
	assert(game._gear.mode==game.Skyrail.JET and game._player.position.y>=game.Skyrail.JET_CRUISE and game._running)
	assert(bridge.get_node("ArcadeBridge").visible and game._camera.position.y>game.RoofCourse.BRIDGE_HEIGHT+1.0)
	# An ordinary coin still enters the jet attraction radius at sky altitude.
	game._spawn_coin(1,-4.0)
	var start_coins:int=game._coin_count
	for i in range(90): game._physics_process(STEP)
	assert(game._coin_count>start_coins and game._running,"jet coin attraction and protected landing")
	assert(game._gear.mode==0,"transition resumes once the deck is behind the player")
	game._reset_run(true,7)
	assert(game._gear.charge==0 and not game._gear.jet.visible)
	print("ARCADE_COACH_RUNTIME_PASS three stationary and three moving roof transfers")
	game.queue_free()
	await process_frame
	quit()
