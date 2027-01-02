extends SceneTree

var failures := 0
func _initialize() -> void:
	# V22Legacy exercises the former catalog on the supported migration path.
	# The V19 and map integration suites load the shipped manifest separately.
	var legacy_roster=preload("res://scripts/world/character_roster_v19.gd")
	legacy_roster._ready_checked=true
	legacy_roster._ready=false
	var legacy_map=preload("res://scripts/world/rail_chapter_catalog.gd")
	legacy_map._checked=true
	legacy_map._enabled=false
	call_deferred("_run")
func require(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", detail)
func skeleton_of(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child in node.get_children():
		var skeleton := skeleton_of(child)
		if skeleton != null:
			return skeleton
	return null

func _run() -> void:
	var game: Node = (load("res://main.tscn") as PackedScene).instantiate()
	game.presentation_audio_enabled = false
	game.progress_persistence_enabled = false
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	var crowd = game._crowd
	require(crowd.actors.size() == 6, "six fixed skinned station actors, no NPCs in rural chunks or dynamic crowd churn")
	var identities: Array[int] = []
	for item in crowd.actors:
		var actor := item["actor"] as Node3D
		var skeleton := skeleton_of(actor)
		var animator := item["animation"] as AnimationPlayer
		identities.append(actor.get_instance_id())
		require(skeleton != null and skeleton.get_bone_count() == 62, "real full skeleton")
		require(animator.has_animation("idle") and animator.has_animation("walk"), "locomotion only")
		require(animator.callback_mode_process == AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL, "hidden rigs not automatically ticking")
		require(actor.find_children("*", "CollisionObject3D", true, false).is_empty(), "decorative NPC no collision object")
		require(absf(actor.position.x) > 4.8 and absf(actor.position.x) < 6.0, "outside run corridor on platform")
		require(absf(actor.position.y - 0.535) < 0.001, "platform foot plane")
	game._reset_run(true,42)
	var saw_vendor := false
	var saw_worker := false
	var saw_public := false
	var saw_motion := false
	var previous: Dictionary = {}
	# Actual game world recycling across multiple full chunk cycles.
	for tick in range(900):
		game._speed = 32.0
		game._update_world(1.0/60.0)
		require(crowd.active_count <= crowd.MAX_ACTIVE, "hard active limit")
		for item in crowd.actors:
			var actor := item["actor"] as Node3D
			require(absf(actor.position.x)>4.8, "never enters running corridor")
			require(absf(actor.position.z-float(item["base"].z)) <= 1.441, "bounded station-local movement")
			if actor.visible:
				saw_vendor = saw_vendor or actor.name == "ChaiVendor"
				saw_worker = saw_worker or actor.name == "PlatformWorker"
				saw_public = saw_public or String(actor.name).begins_with("Commuter")
				if actor.name == "PlatformWorker":
					var skeleton := skeleton_of(actor)
					var poses: Array[Transform3D] = []
					for bone in range(skeleton.get_bone_count()):
						poses.append(skeleton.get_bone_pose(bone))
					var id := actor.get_instance_id()
					if previous.has(id):
						for bone in range(poses.size()):
							if not poses[bone].is_equal_approx(previous[id][bone]):
								saw_motion = true
								break
					previous[id] = poses
		if DisplayServer.get_name() != "headless" and tick % 120 == 0:
			await RenderingServer.frame_post_draw
	require(saw_vendor and saw_worker and saw_motion and saw_public, "both NPCs visible and live skinned walking poses")
	require(crowd.actors.size()==identities.size(), "same pool size after recycling")
	for i in range(identities.size()):
		require(crowd.actors[i]["actor"].get_instance_id()==identities[i], "same actor reused")
	game._set_paused(true)
	var elapsed: float = crowd.elapsed
	game._physics_process(1.0 / 60.0)
	require(is_equal_approx(crowd.elapsed, elapsed), "NPC time freezes in pause")
	game._reset_run(false,42)
	require(is_zero_approx(crowd.elapsed), "restart resets crowd")
	if DisplayServer.get_name() != "headless":
		for frame in range(3):
			await RenderingServer.frame_post_draw
	game.queue_free()
	await process_frame
	if DisplayServer.get_name() != "headless":
		for frame in range(3):
			await RenderingServer.frame_post_draw
	print("platform_crowd_test failures=",failures," pooled=",identities.size()," vendor=",saw_vendor," worker=",saw_worker," animated=",saw_motion)
	quit(0 if failures == 0 else 1)
