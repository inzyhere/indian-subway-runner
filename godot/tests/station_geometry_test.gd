extends SceneTree
const Aligned = preload("res://scripts/world/aligned_track.gd")
const Neighbourhood = preload("res://scripts/world/neighbourhood.gd")
const Art = preload("res://scripts/world/station_art.gd")
var failures := 0
func _initialize() -> void:
	call_deferred("_run")
func require(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", message)
func measure(node: Node3D, t: Transform3D, result: Dictionary) -> void:
	var transform := t * node.transform
	if node is MeshInstance3D:
		var bounds := transform * (node as MeshInstance3D).get_aabb()
		result["bounds"] = bounds if int(result["count"]) == 0 else (result["bounds"] as AABB).merge(bounds)
		result["count"] = int(result["count"]) + 1
	for child in node.get_children():
		if child is Node3D:
			measure(child as Node3D, transform, result)
func _run() -> void:
	var kit := (load("res://assets/models/modular20/SM_Track_Kit.glb") as PackedScene).instantiate() as Node3D
	require(Aligned.rebuild(kit), "original track mesh samples found")
	var heads := kit.get_node("AlignedRailHeads") as MultiMeshInstance3D
	var feet := kit.get_node("AlignedRailFeet") as MultiMeshInstance3D
	var sleepers := kit.get_node("AlignedSleepers") as Node3D
	var wires := kit.get_node("AlignedContactWires") as MultiMeshInstance3D
	require(heads.multimesh.instance_count == 6 and feet.multimesh.instance_count == 6,"three independent track pairs")
	var sleeper_count:=0
	for batch in sleepers.get_children():
		require(batch is MultiMeshInstance3D and batch.multimesh.use_colors,"weathered sleeper batch seed tint")
		sleeper_count+=batch.multimesh.instance_count
	require(sleepers.get_child_count()==3 and sleeper_count==3*Aligned.SLEEPER_COUNT,"three authored variants and 27 sleepers per lane")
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
		require(absf(box.position.z + Aligned.SEGMENT_LENGTH*.5) < 0.001 and absf(box.end.z - Aligned.SEGMENT_LENGTH*.5) < 0.001,"seam endpoints")
	require(wires.multimesh.instance_count == 3, "three finer contact wires")
	var wire_plan := Aligned.wire_transforms(wires.multimesh.mesh.get_aabb())
	for i in range(3):
		var t: Transform3D = wire_plan[i] if OS.has_feature("headless") or DisplayServer.get_name() == "headless" else wires.multimesh.get_instance_transform(i)
		var box: AABB = t * wires.multimesh.mesh.get_aabb()
		require(absf(box.get_center().x - float(Aligned.LANES[i])) < 0.01 and absf(box.get_center().y - Aligned.WIRE_Y) < 0.01, "wire centered above each lane")
		require(box.size.x < 0.02 and absf(box.size.z - Aligned.SEGMENT_LENGTH) < 0.01, "fine seamless wire")
	require(kit.find_children("Sleeper*", "MeshInstance3D", true, false).is_empty(),"old shared sleepers removed")
	kit.free()
	var props := (load("res://assets/models/SM_Props_RailwayKit.glb") as PackedScene).instantiate() as Node3D
	require(Art.replace_tea_counter(props),"textured tea stall instantiated")
	var stall := props.get_node("TexturedChaiStall") as Node3D
	require(absf(stall.position.y + Art.TEA_FOOT_Y*Art.TEA_SCALE - Art.PLATFORM_Y) < 0.001,"station floor aligned")
	require(props.find_children("Chai*", "MeshInstance3D", true, false).is_empty(),"old counter removed")
	props.free()
	var platform := (load("res://assets/models/modular20/SM_Platform_Kit.glb") as PackedScene).instantiate() as Node3D
	Art.label_platform(platform)
	var labels := platform.find_children("*", "Label3D", true, false)
	require(labels.size() == 4, "two bilingual platform boards")
	for sign in labels:
		var label := sign as Label3D
		if label.text == "चाय चौक":
			require(label.font == Art.HINDI_FONT and label.font.has_char("च".unicode_at(0)), "actual Devanagari font glyph")
	platform.free()
	for variant in range(6):
		var segment := Node3D.new()
		Neighbourhood.build(segment, variant)
		var district := segment.get_node("Neighbourhood") as Node3D
		var buildings := 0
		for child in district.get_children():
			if child.name.begins_with("NeighbourhoodGround"):
				continue
			var result := {"count": 0, "bounds": AABB()}
			measure(child as Node3D, Transform3D.IDENTITY, result)
			var bounds: AABB = result["bounds"]
			require(int(result["count"]) > 0, "real building mesh")
			require(bounds.position.x > 8.0 or bounds.end.x < -8.0, "outside track and platform corridor")
			require(absf(bounds.position.y - Neighbourhood.GROUND_Y) < 0.02, "building feet meet ground")
			require(bounds.position.z >= -18.0 and bounds.end.z <= 18.0, "recycled scene stays inside segment")
			buildings += 1
		require(buildings == 4,"deterministic four building placements")
		segment.free()
	print("station_geometry_test failures=",failures)
	quit(0 if failures == 0 else 1)
