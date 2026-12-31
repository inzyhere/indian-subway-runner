extends SceneTree
const Aligned = preload("res://scripts/world/aligned_track.gd")
const Art = preload("res://scripts/world/station_art.gd")
var failures := 0
func _initialize() -> void:
	call_deferred("_run")
func require(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", message)
func _run() -> void:
	var kit := (load("res://assets/models/SM_Track_Kit.glb") as PackedScene).instantiate() as Node3D
	require(Aligned.rebuild(kit), "original track mesh samples found")
	var heads := kit.get_node("AlignedRailHeads") as MultiMeshInstance3D
	var feet := kit.get_node("AlignedRailFeet") as MultiMeshInstance3D
	var sleepers := kit.get_node("AlignedSleepers") as MultiMeshInstance3D
	require(heads.multimesh.instance_count == 6 and feet.multimesh.instance_count == 6,"three independent track pairs")
	require(sleepers.multimesh.instance_count == 144,"48 sleepers per lane")
	# Dummy rendering server reports identity for every MultiMesh transform.
	# Exercise exact generated transforms in headless mode; in Xvfb CI read
	# back the actual rendering server instance transforms instead.
	var planned: Array[Transform3D] = Aligned.rail_transforms(heads.multimesh.mesh.get_aabb())
	for i in range(6):
		var transform: Transform3D = planned[i] if OS.has_feature("headless") or DisplayServer.get_name() == "headless" else heads.multimesh.get_instance_transform(i)
		var box: AABB = transform * heads.multimesh.mesh.get_aabb()
		var lane := float(Aligned.LANES[floori(float(i)/2.0)])
		var side := -1.0 if i % 2 == 0 else 1.0
		require(absf(box.get_center().x - (lane + side*Aligned.RAIL_OFFSET)) < 0.001,"measured wheel alignment")
		require(absf(box.end.y - Aligned.RAIL_TOP) < 0.001,"rail-head height")
		require(absf(box.position.z + 18.0) < 0.001 and absf(box.end.z - 18.0) < 0.001,"seam endpoints")
	require(kit.find_children("Sleeper*", "MeshInstance3D", true, false).is_empty(),"old shared sleepers removed")
	kit.free()
	var props := (load("res://assets/models/SM_Props_RailwayKit.glb") as PackedScene).instantiate() as Node3D
	require(Art.replace_tea_counter(props),"textured tea stall instantiated")
	var stall := props.get_node("TexturedChaiStall") as Node3D
	require(absf(stall.position.y + Art.TEA_FOOT_Y*Art.TEA_SCALE - Art.PLATFORM_Y) < 0.001,"station floor aligned")
	require(props.find_children("Chai*", "MeshInstance3D", true, false).is_empty(),"old counter removed")
	props.free()
	print("station_geometry_test failures=",failures)
	quit(0 if failures == 0 else 1)
