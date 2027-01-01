extends SceneTree
## Real main.tscn QA recording, not a mocked player or synthetic video.
## Frame labels are written to log/screenshot names only (no added subtitles).
const Motor=preload("res://scripts/player/runner_motor.gd")
const Coach=preload("res://scripts/world/arcade_coach.gd")
const Profiles=preload("res://scripts/world/hazard_profiles.gd")
const STEP:=1.0/60.0
var game:Node
var output_dir:=""
var stages:=0

func _initialize()->void:
	call_deferred("_run")

func frames(count:int)->void:
	for i in range(count):
		await process_frame

func witness(label:String)->void:
	stages+=1
	print("V7_CONTACT_STAGE ",label)
	if DisplayServer.get_name()!="headless" and not output_dir.is_empty():
		await RenderingServer.frame_post_draw
		var image:=root.get_texture().get_image()
		assert(image!=null and not image.is_empty())
		assert(image.save_png(output_dir.path_join(label+".png"))==OK)

func step_frames(count:int)->void:
	# At fixed 30 FPS, two authoritative 60 Hz ticks per captured frame.
	# _process remains live for real UI and licensed audio playback.
	for i in range(count):
		game._physics_process(STEP)
		game._physics_process(STEP)
		await process_frame

func prepare(speed:float=18.0)->void:
	game._reset_run(true,421337)
	game._capture_witness_enabled=false
	game._tutorial_spawned=true
	# Deterministic QA fixture is independent of the normal route director;
	# all ordinary gameplay logic and pooled collisions remain active.
	game._route.reset(421337,10000.0)
	game._speed=speed
	game._pa_pending=false

func coach(lane:int,z:float,kind:String="coach",extra:float=0.0)->Dictionary:
	game._spawn_obstacle(lane,kind,z)
	var entry:Dictionary=game._obstacles.back()
	var node:=entry["node"] as Node3D
	entry["move_speed"]=extra
	entry["activation"]=0.0
	entry["parked"]=kind!="moving_coach"
	var row:Dictionary={"center":game._distance-z,"lane":lane,"support_id":2*int(entry["id"]),"mode":kind,"node":node,
		"generation":int(node.get_meta("pool_generation",-1)),"move_speed":extra,"activation":0.0,"link_next":false}
	game._roof_courses.append(row)
	return row

func chain(lane:int)->Array[Dictionary]:
	var rows:Array[Dictionary]=[]
	for i in range(3):
		var row:=coach(lane,-5.5-float(i)*(2.0*Coach.HALF+Coach.COUPLER_GAP))
		if not rows.is_empty():
			var prev:Dictionary=rows.back()
			prev["link_next"]=true
			(prev["node"] as Node3D).get_node("CoachArt/CoachJoint").show()
			row["link_prev_id"]=int(prev["support_id"])
		rows.append(row)
	return rows

func support(row:Dictionary)->void:
	var lane:=int(row["lane"])
	game._motor.lane=lane
	game._motor.x=float(Motor.LANES[lane])
	game._support_solver.reset(Coach.HEIGHT,int(row["support_id"]))
	game._roof_floor=Coach.HEIGHT
	game._roof_kind="roof"
	game._roof_center=float(row["center"])
	game._player.position=Vector3(game._motor.x,Coach.HEIGHT+0.018,0)
	game._camera_lift=Coach.HEIGHT
	game._camera.position=game._camera_base+Vector3(game._motor.x*0.45,Coach.HEIGHT,0)
	# Warm the existing pursuit pose history on the same verified deck so the
	# QA start does not briefly place the other actor below the train surface.
	for sample in game._pursuit.samples:
		sample["x"]=game._motor.x
		sample["floor"]=Coach.HEIGHT
	game._pursuit.follow_x=game._motor.x
	game._pursuit.camera_x=game._motor.x*0.45
	game._pursuer.position=Vector3(game._motor.x+0.17,Coach.HEIGHT+game.PLAYER_Y,1.25)

func rail_contact_witness(kind:String,lane:int,label:String)->void:
	prepare()
	game._spawn_obstacle(lane,kind,-5.0)
	var node:=game._obstacles.back()["node"] as Node3D
	var shadow:=node.get_node("TrainGroundContact") as MultiMeshInstance3D
	var reports:Array=shadow.get_meta("grounding_reports")
	assert(not reports.is_empty(),"actual approved train wheel reports exist")
	var contacts:=0
	for report in reports:
		assert(bool(report.get("all_grounded",false)),"every individual tread contact was verified")
		contacts+=(report["contacts"] as PackedVector3Array).size()
	assert(contacts>=4)
	# Close QA camera: real rendered train and real rail at authored datum.
	# Gameplay camera is restored by prepare() before either swipe segment.
	game.set_process(false)
	game._hud.hide()
	game._camera.position=Vector3(float(Motor.LANES[lane])-2.25,0.88,-1.2)
	game._camera.look_at(Vector3(float(Motor.LANES[lane]),0.65,-5.2),Vector3.UP)
	await frames(12)
	await witness(label)
	await frames(33)
	print("V7_GROUNDING kind=",kind," tread_contacts=",contacts)
	game._hud.show()
	game.set_process(true)

func _run()->void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--contact-dir="):
			output_dir=arg.trim_prefix("--contact-dir=")
	if not output_dir.is_empty():
		DirAccess.make_dir_recursive_absolute(output_dir)
	game=(load("res://main.tscn") as PackedScene).instantiate()
	game.progress_persistence_enabled=false
	root.add_child(game)
	game.set_physics_process(false)
	await frames(12)
	assert(is_instance_valid(game._audio))
	# Rail contact proof uses installed approved geometry, not a mesh proxy.
	await rail_contact_witness("train",0,"01_vande_bharat_rail_contact")
	await rail_contact_witness("metro",1,"02_metro_rail_contact")
	# Gameplay fixture: same actual controller, no jump command, no blocked
	# contacts suppressed. Both decks overlap at the start of each swipe.
	prepare(18.0)
	var left:=chain(0)
	var center:=chain(1)
	var right:=chain(2)
	support(center[0])
	await step_frames(5)
	assert(game._running and game._support_solver.support_id==int(center[0]["support_id"]))
	await witness("03_center_roof_before_swipe")
	game._move_lane(1)
	await step_frames(5)
	assert(game._running and game._support_solver.grounded and game._support_solver.support_id==int(right[0]["support_id"]) and absf(game._support_solver.y-Coach.HEIGHT)<0.002 and game._motor.air_ticks==0)
	await witness("04_right_swipe_only")
	await step_frames(18)
	assert(game._running and game._support_solver.support_id==int(right[1]["support_id"]),"linked coaches keep real rooftop support")
	game._move_lane(-1)
	await step_frames(5)
	assert(game._running and game._support_solver.grounded and game._support_solver.support_id==int(center[1]["support_id"]) and game._motor.air_ticks==0)
	await witness("05_left_swipe_only")
	await step_frames(5)
	game._move_lane(-1)
	await step_frames(5)
	assert(game._running and game._support_solver.support_id==int(left[1]["support_id"]))
	await witness("06_leftmost_roof")
	await step_frames(8)
	# Separate moving-coach adjacent transfer with deterministic safe interval.
	prepare(27.0)
	var moving_source:=coach(1,-5.0)
	var moving_receiver:=coach(2,-6.0,"moving_coach",12.0)
	support(moving_source)
	await step_frames(3)
	game._move_lane(1)
	await step_frames(5)
	assert(game._running and game._support_solver.grounded and game._support_solver.support_id==int(moving_receiver["support_id"]) and game._motor.air_ticks==0)
	await witness("07_moving_coach_swipe_only")
	await step_frames(2)
	# Standard ground running into a real metal barrier: no direct caught()
	# call, no artificial audio. Capture the first harmful contact.
	prepare(18.0)
	game._spawn_obstacle(1,"low",-23.0)
	var solid:=game._obstacles.back()["node"] as Node3D
	var before:int=game._audio.caught_events
	await step_frames(13)
	assert(game._running)
	await witness("08_approach_solid")
	var caught_frame:=false
	for i in range(60):
		game._physics_process(STEP)
		if game._running: game._physics_process(STEP)
		if game._caught_active:
			assert(game._last_contact_metal and game._audio.caught_events==before+1)
			assert(game._field_audio._action.stream==game._field_audio._clips["metal_impact"])
			var clearance:float=game._player.position.z-solid.position.z-Profiles.LOW_HALF_DEPTH-0.29
			assert(clearance>=0.009,"caught pose stops at or before the solid contact")
			print("V7_IMPACT t=",game._last_contact["time"]," clearance=",clearance," sound=",game._field_audio._action.stream.resource_path)
			await witness("09_metal_contact")
			caught_frame=true
			break
		await process_frame
	assert(caught_frame)
	var frozen_distance:float=game._distance
	var frozen_z:float=solid.position.z
	await step_frames(10)
	assert(solid.position.z==frozen_z and game._distance==frozen_distance and game._audio.caught_events==before+1)
	await witness("10_recoil_no_penetration")
	await step_frames(25)
	assert(game._phone_recovered and game._ui_flow.shell.current_screen()=="results")
	await witness("11_phone_recovered_results")
	await frames(40)
	# V8 nonlethal first lateral scrape and repeat within recovery window.
	prepare(18.0)
	game._spawn_obstacle(2,"consist",-8.0)
	await witness("12_side_train_before_swipe")
	game._move_lane(1)
	await step_frames(3)
	assert(game._running and game._stumble_recovery>6.0)
	await witness("13_first_scrape_stumble_live")
	await step_frames(12)
	assert(game._running and game._motor.lane==1)
	await witness("14_recovered_previous_lane")
	game._move_lane(1)
	for i in range(8):
		if game._running: await step_frames(1)
	assert(game._caught_active and game._last_contact_metal)
	await witness("15_second_scrape_caught")
	await step_frames(35)
	assert(game._phone_recovered)
	await witness("16_second_scrape_results")
	# Live, real speed witnesses use a fixture high score and elapsed clock;
	# do not claim the full warm-up elapsed in the edited preview.
	prepare(18.0)
	game._score=1200.0
	await step_frames(5)
	assert(absf(game._speed-18.0)<0.001)
	await witness("17_warmup_holds_speed")
	game._run_elapsed=25.0
	await step_frames(30)
	assert(game._speed>18.015 and game._speed<18.025)
	await witness("18_capped_acceleration")
	print("V7_CONTACT_CAPTURE_PASS ",stages," actual stages; caught audio once")
	game._prepare_capture_shutdown()
	game.set_physics_process(false)
	game.set_process(false)
	game._juice.reset()
	await frames(10)
	OS.delay_msec(250)
	game.hide()
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
	game.queue_free()
	await frames(4)
	OS.delay_msec(200)
	quit()
