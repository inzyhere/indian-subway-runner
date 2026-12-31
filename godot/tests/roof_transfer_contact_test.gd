extends SceneTree
const Coach=preload("res://scripts/world/arcade_coach.gd")
const Motor=preload("res://scripts/player/runner_motor.gd")
const Profiles=preload("res://scripts/world/hazard_profiles.gd")
const STEP:=1.0/60.0
var failures:=0

func _initialize()->void:
	call_deferred("_run")

func require(ok:bool,message:String)->void:
	if not ok:
		failures+=1
		printerr("FAIL: ",message)

func add_coach(game:Node,lane:int,kind:String,z:float,extra:float=0.0)->Dictionary:
	game._spawn_obstacle(lane,kind,z)
	var entry:Dictionary=game._obstacles.back()
	entry["move_speed"]=extra
	entry["activation"]=0.0
	var row:Dictionary={"center":game._distance-z,"lane":lane,"support_id":2*int(entry["id"]),"mode":kind,"node":entry["node"],"generation":int((entry["node"] as Node3D).get_meta("pool_generation",-1)),"move_speed":extra,"activation":0.0,"link_next":false}
	game._roof_courses.append(row)
	return row

func set_support(game:Node,row:Dictionary)->void:
	var lane:=int(row["lane"])
	game._motor.lane=lane
	game._motor.x=float(Motor.LANES[lane])
	game._support_solver.reset(Coach.HEIGHT,int(row["support_id"]))
	game._roof_floor=Coach.HEIGHT
	game._roof_kind="roof"
	game._roof_center=float(row["center"])
	game._player.position=Vector3(game._motor.x,Coach.HEIGHT+0.018,0)

func tick(game:Node,speed:float)->void:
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
	game._check_collisions()

func _run()->void:
	var game:Node=(load("res://main.tscn") as PackedScene).instantiate()
	game.presentation_audio_enabled=false
	game.progress_persistence_enabled=false
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	for speed:float in [18.0,27.0,36.0]:
		for direction:int in [-1,1]:
			for moving:bool in [false,true]:
				game._reset_run(true,7)
				game._speed=speed
				var source:=add_coach(game,1,"coach",-3.0)
				var receiver:=add_coach(game,1+direction,"moving_coach" if moving else "coach",-5.0 if moving else -3.0,12.0 if moving else 0.0)
				set_support(game,source)
				game._move_lane(direction) # reproduce reported swipe alone, NO jump
				var t:=0
				while game._running and t<12:
					tick(game,speed)
					t+=1
				var passed:bool=game._running and game._support_solver.grounded and game._support_solver.support_id==int(receiver["support_id"]) and absf(game._support_solver.y-Coach.HEIGHT)<0.002
				require(passed,"swipe only roof transfer speed=%d dir=%d moving=%s stopped tick=%d feet=%f"%[speed,direction,moving,t,game._support_solver.y])
	# No height grant from ground side-entry.
	game._reset_run(true,7)
	game._speed=27.0
	var high_deck:=add_coach(game,2,"coach",0.0)
	game._move_lane(1)
	for i in range(12):
		if game._running: tick(game,27.0)
	require(game._running and game._stumble_recovery>0.0 and game._support_solver.y<1.0,"first side scrape is nonlethal, does not grant roof support")
	# A receiving deck that cannot last six ticks is never artificially supported.
	game._reset_run(true,7)
	game._speed=36.0
	var short_source:=add_coach(game,1,"coach",0.0)
	var departing:=add_coach(game,2,"moving_coach",6.5,18.0)
	set_support(game,short_source)
	game._move_lane(1)
	for i in range(12):
		if game._running: tick(game,36.0)
	require(game._support_solver.support_id!=int(departing["support_id"]) and game._support_solver.y<Coach.HEIGHT,"invalid deck exits before transfer")
	# An additional ordinary solid intersecting the real route is still harmful.
	game._reset_run(true,7)
	game._speed=27.0
	var blocked_source:=add_coach(game,1,"coach",-3.0)
	add_coach(game,2,"coach",-3.0)
	game._spawn_obstacle(2,"train",-3.0)
	set_support(game,blocked_source)
	game._move_lane(1)
	for i in range(12):
		if game._running: tick(game,27.0)
	require(game._caught_active or game._stumble_recovery>0.0,"true collision is not suppressed during transfer")
	# Reversal before support is left and a commanded intentional jump both
	# cancel the bounded seam reservation rather than grant phantom support.
	game._reset_run(true,7)
	game._speed=27.0
	var reverse_source:=add_coach(game,1,"coach",-3.0)
	add_coach(game,2,"coach",-3.0)
	set_support(game,reverse_source)
	game._move_lane(1)
	tick(game,27.0)
	game._move_lane(-1)
	tick(game,27.0)
	require(game._running and game._support_solver.support_id==int(reverse_source["support_id"]) and game._roof_transfer.target_id<0,"reverse on source cancels seam")
	game._move_lane(1)
	game._jump()
	tick(game,27.0)
	require(not game._support_solver.grounded and game._roof_transfer.target_id<0 and game._support_solver.y>Coach.HEIGHT,"jump cancels seam and follows real ballistic trajectory")
	# Recycling invalidates the target identity even if the pooled node ID repeats.
	game._reset_run(true,7)
	game._speed=27.0
	var stale_source:=add_coach(game,1,"coach",-3.0)
	var stale_receiver:=add_coach(game,2,"coach",-3.0)
	set_support(game,stale_source)
	game._move_lane(1)
	tick(game,27.0)
	var old_node:=stale_receiver["node"] as Node3D
	var old_gen:=int(old_node.get_meta("pool_generation"))
	# Keep stale support metadata intentionally to exercise runtime generation check.
	game._gameplay_pool.release(old_node)
	game._obstacles.remove_at(1)
	var replacement:=add_coach(game,2,"coach",-3.0)
	require(int((replacement["node"] as Node3D).get_meta("pool_generation"))!=old_gen,"replacement has distinct pool generation")
	# The classifier must not hold stale target ID. The next actual tick may
	# begin a new crossing only if source still supports the runner.
	tick(game,27.0)
	require(game._roof_transfer.target_id!=int(stale_receiver["support_id"]),"pooled stale target rejected")
	# Contact-time witness: advance from clear position into actual solids.
	for fixture:Dictionary in [{"kind":"train","half":Profiles.TRAIN_HALF_DEPTH},{"kind":"metro","half":Profiles.METRO_HALF_DEPTH},{"kind":"low","half":Profiles.LOW_HALF_DEPTH}]:
		game._reset_run(true,7)
		var kind:=String(fixture["kind"])
		var boundary:float=-float(fixture["half"])-0.29
		game._spawn_obstacle(1,kind,boundary-0.12)
		var entry:Dictionary=game._obstacles[-1]
		var node:=entry["node"] as Node3D
		entry["previous_z"]=node.position.z
		node.position.z+=0.60
		game._previous_feet=Vector3.ZERO
		game._tick_displacement=0.60
		game._check_collisions()
		require(game._caught_active and not game._running,"actual swept solid terminal "+kind)
		var clearance:float=game._player.position.z-node.position.z-float(fixture["half"])-0.29
		require(clearance>=0.009 and clearance<=0.03,"runner separated at first contact, %s margin=%f"%[kind,clearance])
	# Lateral collision uses actual swept position and outward X normal.
	for direction:int in [-1,1]:
		game._reset_run(true,7)
		game._spawn_obstacle(1+direction,"low",0.0)
		var node:=game._obstacles[-1]["node"] as Node3D
		game._motor.x=float(Motor.LANES[1+direction])
		game._previous_feet=Vector3.ZERO
		game._tick_displacement=0.0
		game._check_collisions()
		require(game._caught_active and absf(absf(game._player.position.x-node.position.x)-1.28)<0.002,"side contact stops with safety margin")
		require(is_equal_approx((game._last_contact["normal"] as Vector3).x,-float(direction)),"side contact outward normal")
	# Runtime first-hit receipt keeps only pre-contact distance/score, and
	# subsequent caught ticks do not move the obstacle or issue another receipt.
	game._reset_run(true,7)
	game._tutorial_spawned=true
	game._speed=36.0
	game._spawn_obstacle(1,"low",-Profiles.LOW_HALF_DEPTH-0.29-0.12)
	var obstacle:=game._obstacles[-1]["node"] as Node3D
	var runs:int=game._progress_data["runs"]
	game._physics_process(STEP)
	require(game._caught_active and absf(game._distance-0.12)<0.001,"actual runtime distance committed at earliest contact")
	require(absf(game._score-0.12)<0.001,"no score after actual contact")
	require(game._last_contact_metal and String(game._last_contact.get("material",""))=="metal","terminal metal event delivered")
	var stopped:Vector3=obstacle.position
	for i in range(30):
		game._physics_process(STEP)
		require(game._player.position.z-obstacle.position.z-Profiles.LOW_HALF_DEPTH-0.29>=0.009,"caught recoil keeps player outside solid")
	require(obstacle.position.is_equal_approx(stopped) and absf(game._distance-0.12)<0.001 and game._progress_data["runs"]==runs+1,"world frozen and one receipt during caught")
	game.queue_free()
	await process_frame
	print("ROOF_TRANSFER_CONTACT_TEST failures=",failures)
	quit(0 if failures==0 else 1)
