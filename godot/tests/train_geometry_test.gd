extends SceneTree

const Profiles = preload("res://scripts/world/hazard_profiles.gd")
var failures := 0
func _initialize() -> void:
	call_deferred("_run")
func require(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", message)
func visit(node: Node3D, parent_transform: Transform3D, result: Dictionary) -> void:
	var transform := parent_transform * node.transform
	if node is MeshInstance3D:
		var mesh := node as MeshInstance3D
		var bounds := transform * mesh.get_aabb()
		result["bounds"] = bounds if int(result["count"]) == 0 else (result["bounds"] as AABB).merge(bounds)
		result["count"] = int(result["count"]) + 1
	for child in node.get_children():
		if child is Node3D:
			visit(child as Node3D, transform, result)
func _run() -> void:
	var packed := load(Profiles.TRAIN_MODEL) as PackedScene
	require(packed != null, "reviewed train must exist")
	if packed == null:
		quit(1)
		return
	var node := packed.instantiate() as Node3D
	var result: Dictionary = {"count": 0, "bounds": AABB()}
	visit(node, Transform3D.IDENTITY, result)
	var bounds: AABB = result["bounds"]
	require(int(result["count"]) == 4, "four mesh groups")
	require(absf(bounds.size.x - Profiles.TRAIN_HALF_WIDTH * 2.0) < 0.01, "width matches collision profile")
	require(absf(bounds.size.z - Profiles.TRAIN_HALF_DEPTH * 2.0) < 0.01, "length matches collision profile")
	require(absf(bounds.size.y + Profiles.TRAIN_RAIL_TOP - Profiles.TRAIN_TOP) < 0.01, "height matches collision profile")
	require(absf(bounds.position.x + bounds.size.x * 0.5) < 0.01, "train laterally centered")
	require(absf(bounds.position.z + bounds.size.z * 0.5) < 0.01, "train centered along route")
	require(absf(bounds.position.y) < 0.01, "wheel-contact plane")
	node.free()
	print("train_geometry_test failures=", failures, " mesh_groups=",result["count"]," bounds=",bounds)
	quit(0 if failures == 0 else 1)
