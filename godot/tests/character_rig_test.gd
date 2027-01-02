extends SceneTree
const Motor=preload("res://scripts/player/runner_motor.gd")
var failures := 0
func _initialize() -> void:
	call_deferred("_run")
func require(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", message)
func find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child in node.get_children():
		var found := find_skeleton(child)
		if found != null:
			return found
	return null
func motion_at(player: AnimationPlayer, skeleton: Skeleton3D, clip: String, first: float, second: float) -> bool:
	player.play(clip, 0.0)
	player.pause()
	player.seek(first, true)
	var poses: Array[Transform3D] = []
	for i in range(skeleton.get_bone_count()):
		poses.append(skeleton.get_bone_pose(i))
	player.seek(second, true)
	for i in range(skeleton.get_bone_count()):
		if not poses[i].is_equal_approx(skeleton.get_bone_pose(i)):
			return true
	return false
func _run() -> void:
	var game: Node = (load("res://main.tscn") as PackedScene).instantiate()
	game.presentation_audio_enabled = false
	game.progress_persistence_enabled = false
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	for actor in [game._player_body, game._pursuer]:
		var skeleton := find_skeleton(actor)
		var player: AnimationPlayer = game._find_animation_player(actor)
		require(skeleton != null and player != null, "actual skeleton and animation player")
		if skeleton == null or player == null:
			continue
		require(skeleton.get_bone_count() >= 53 and skeleton.find_bone("Sole.L")>=0 and skeleton.find_bone("Sole.R")>=0 and skeleton.find_bone("HairTip")>=0, "full skinned skeleton")
		for clip in ["idle", "run", "walk", "jump", "slide"]:
			require(player.has_animation(clip), "required real clip: " + clip)
			if player.has_animation(clip):
				var anim := player.get_animation(clip)
				require(motion_at(player, skeleton, clip, 0.0, anim.length * 0.35), "varying actual joint transforms: " + clip)
				if clip in ["idle", "run", "walk"]:
					require(anim.loop_mode == Animation.LOOP_LINEAR, "locomotion loops")
	game._reset_run(true, 42)
	game._slide()
	for tick in range(10):
		game._update_player(1.0 / 60.0)
	require(game._player_anim.assigned_animation == "roll", "actual original roll clip")
	require(absf(game._player_anim.current_animation_position - Motor.roll_pose_time(game._motor.slide_ticks)) < 0.005, "slide samples the measured low clip envelope at fixed physics time")
	require(game._low_slide_pose(game._motor.slide_ticks), "mid slide low envelope")
	var runner_skeleton := find_skeleton(game._player_body)
	var root_bone := runner_skeleton.find_bone("Root")
	require(root_bone>=0 and game._player_anim.has_animation("roll"),"real rig contains original roll animation")
	# The mobile clip turns earlier than the legacy one. Check the full
	# measured action interval instead of sampling two near-identical poses.
	game._pose_action("roll",0.0)
	var first_pose:=runner_skeleton.get_bone_pose(root_bone).basis.orthonormalized().get_rotation_quaternion()
	var furthest:=0.0
	var last:=0.0
	for frame in range(1,Motor.SLIDE_TICKS):
		game._pose_action("roll",frame/60.0)
		var turn:=runner_skeleton.get_bone_pose(root_bone).basis.orthonormalized().get_rotation_quaternion()
		last=first_pose.angle_to(turn)
		furthest=maxf(furthest,last)
	require(furthest>2.0 and last<0.25,"roll turns and returns upright")
	game._pose_action("roll",Motor.roll_pose_time(game._motor.slide_ticks))

	for tick in range(Motor.SLIDE_TICKS-10):
		game._update_player(1.0 / 60.0)
	require(game._player_anim.current_animation == "run" and game._player_anim.is_playing(), "returns to run")
	game._jump()
	for tick in range(12):
		game._update_player(1.0 / 60.0)
	require(game._player_anim.assigned_animation == "jump", "actual jump clip")
	require(absf(game._player_anim.current_animation_position - 12.0 / 60.0) < 0.02, "jump samples fixed physics time")
	require(game._player.position.y > game.PLAYER_Y, "motor independently elevates skinned runner")
	game._reset_run(true,42)
	for lane in range(3):
		game._pursuit.reset()
		game._motor.lane = lane
		game._motor.x = float(game.LANES[lane])
		for settle in range(24):
			game._update_player(1.0/60.0)
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			var viewport := root.get_visible_rect().size
			var feet: Vector2 = game._camera.unproject_position(game._player.global_position)
			var head: Vector2 = game._camera.unproject_position(game._player.global_position + Vector3(0,1.70,0))
			require(feet.x > viewport.x*0.06 and feet.x < viewport.x*0.94, "outer lane stays framed")
			require((feet.y-head.y)/viewport.y > 0.115 and (feet.y-head.y)/viewport.y < 0.28, "character readable at play camera distance")
			var detective_head: Vector2 = game._camera.unproject_position(game._pursuer.global_position + Vector3(0,1.65,0))
			require(detective_head.x > viewport.x*0.02 and detective_head.x < viewport.x*0.98 and detective_head.y > viewport.y*0.10 and detective_head.y < viewport.y*0.93, "detective is actually framed behind runner")
			require(absf(detective_head.x-head.x) > viewport.x * 0.025, "detective keeps a readable offset behind runner")
	# Exercise the actual main-scene buffer and high-barrier clearance
	# using the authoritative virtual-support solver and swept volumes.
	game._reset_run(true,42)
	game._jump()
	for tick in range(32):
		game._update_player(Motor.STEP)
	require(not game._support_solver.grounded,"real main-scene runner airborne before buffered command")
	game._jump()
	for tick in range(12):
		game._update_player(Motor.STEP)
	require(not game._support_solver.grounded and game._motor.vy>0.0,"real main-scene jump buffer triggers following landing")
	game._reset_run(true,42)
	game._spawn_obstacle(1,"high",0)
	game._motor.slide_ticks=1
	game._update_player(Motor.STEP)
	require(game._motor.slide_ticks==1,"actual overhead prevents premature final roll expansion")
	var beam:Node3D=game._obstacles[-1]["node"]
	beam.position.z=4.0
	game._update_player(Motor.STEP)
	require(game._motor.slide_ticks==0,"clear overhead releases held low pose")
	require(is_equal_approx(game._camera.rotation_degrees.x,-18.0),"actual closer chase pitch")
	require(absf(game._camera_base.y-4.8)<0.001 and absf(game._camera_base.z-6.8)<0.001,"actual requested chase offset")
	game._spawn_coin(1,-4)
	var coin: Node3D = game._coins[-1]["node"]
	var gold_count := 0
	for node in coin.find_children("*","MeshInstance3D",true,false):
		var mesh := node as MeshInstance3D
		for surface in range(mesh.mesh.get_surface_count()):
			var gold := mesh.material_override as StandardMaterial3D
			if gold == null:
				gold = mesh.get_surface_override_material(surface) as StandardMaterial3D
			if mesh.visible and gold != null and gold.metallic < 0.3 and gold.emission_enabled and gold.albedo_color.r > gold.albedo_color.b:
				gold_count += 1
	require(gold_count > 0,"coins use warm compatible actual materials")
	# Let the actual renderer initialize and drain deferred texture uploads before teardown.
	if DisplayServer.get_name() != "headless":
		for frame in range(3):
			await RenderingServer.frame_post_draw
	game.queue_free()
	await process_frame
	if DisplayServer.get_name() != "headless":
		for frame in range(3):
			await RenderingServer.frame_post_draw
	print("character_rig_test failures=", failures)
	quit(0 if failures == 0 else 1)
