extends SceneTree

const Consist = preload("res://scripts/world/rail_consist.gd")
const Profiles = preload("res://scripts/world/hazard_profiles.gd")
const Grounding = preload("res://scripts/world/train_grounding.gd")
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
	require(int(result["count"]) == 12, "12 explicit palette mesh groups")
	var blue := node.find_child("RailCar_blue", true, false) as MeshInstance3D
	require(blue != null, "blue livery geometry exists")
	if blue != null:
		var mat := blue.mesh.surface_get_material(0) as StandardMaterial3D
		require(mat != null and not mat.vertex_color_use_as_albedo and mat.albedo_color.b > mat.albedo_color.r * 2.0, "blue paint uses actual material albedo")
	require(absf(bounds.size.x - Profiles.TRAIN_HALF_WIDTH * 2.0) < 0.01, "width matches collision profile")
	require(absf(bounds.size.z - Profiles.TRAIN_HALF_DEPTH * 2.0) < 0.01, "length matches collision profile")
	require(absf(bounds.size.y + Profiles.TRAIN_RAIL_TOP - Profiles.TRAIN_TOP) < 0.01, "height matches collision profile")
	require(absf(bounds.position.x + bounds.size.x * 0.5) < 0.01, "train laterally centered")
	require(absf(bounds.position.z + bounds.size.z * 0.5) < 0.01, "train centered along route")
	require(absf(bounds.position.y) < 0.01, "wheel-contact plane")
	node.free()
	var metro := (load(Profiles.METRO_MODEL) as PackedScene).instantiate() as Node3D
	var metro_result := {"count": 0, "bounds": AABB()}
	visit(metro, Transform3D.IDENTITY, metro_result)
	var metro_bounds: AABB = metro_result["bounds"]
	require(int(metro_result["count"]) == 8, "Metro uses eight explicit PBR groups")
	require(absf(metro_bounds.size.x - Profiles.METRO_HALF_WIDTH*2.0) < 0.01, "Metro width")
	require(absf(metro_bounds.size.z - Profiles.METRO_HALF_DEPTH*2.0) < 0.01, "Metro length")
	require(absf(metro_bounds.position.y)<0.01,"Metro source wheel plane is zero-based")
	require(absf(metro_bounds.get_center().z) < 0.01 and absf(metro_bounds.get_center().x) < 0.01, "Metro centered")
	metro.position.y=Profiles.METRO_BASE_Y
	Grounding.align_metro(metro)
	var measured:Dictionary=Grounding.inspect_car(metro)
	var grounded:AABB=measured["bounds"]
	require(absf(grounded.position.y-Profiles.TRAIN_RAIL_TOP)<0.002 and measured["rail_hits"]==[true,true],"measured Metro wheel tread meets both rails")
	require(absf(grounded.end.y-Profiles.METRO_TOP)<0.003,"Metro corrected visual top matches collision")
	var red := metro.find_child("MetroCar_red",true,false) as MeshInstance3D
	require(red != null, "Metro red stripe geometry exists")
	if red != null:
		var color := red.mesh.surface_get_material(0) as StandardMaterial3D
		require(color != null and color.albedo_color.r > color.albedo_color.b*3.0, "actual Metro red material")
	metro.free()
	var engine := (load(Profiles.ENGINE_MODEL) as PackedScene).instantiate() as Node3D
	var engine_result := {"count":0,"bounds":AABB()}
	visit(engine,Transform3D.IDENTITY,engine_result)
	var engine_bounds: AABB=engine_result["bounds"]
	require(absf(engine_bounds.size.z-2.0*Profiles.ENGINE_HALF_DEPTH)<0.02,"short engine envelope matches source artwork")
	require(absf(engine_bounds.size.x-2.0*Profiles.ROLLING_WIDTH)<0.02,"engine width matches envelope")
	engine.free()
	for coach_path in [Profiles.COACH_MODEL,Profiles.LHB_MODEL]:
		var consist := Consist.build(coach_path)
		require(consist!=null and consist.get_child_count()==4,"actual locomotive and three separate coaches")
		var consist_result := {"count":0,"bounds":AABB()}
		visit(consist,Transform3D.IDENTITY,consist_result)
		var cb: AABB=consist_result["bounds"]
		require(absf(cb.size.z-2.0*Profiles.CONSIST_HALF_DEPTH)<0.05,"long consist envelope matches imported geometry")
		require(absf(cb.get_center().z)<0.02,"full consist centered")
		require(cb.size.y+Profiles.TRAIN_RAIL_TOP<=Profiles.ROLLING_TOP+0.02,"visuals below platform")
		consist.free()
	print("train_geometry_test failures=", failures, " mesh_groups=",result["count"]," bounds=",bounds)
	quit(0 if failures == 0 else 1)
