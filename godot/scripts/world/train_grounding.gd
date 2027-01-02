extends RefCounted
## Grounded rolling-stock art for the fictional arcade scene. No rail or
## traversal physics. The imported mesh is never altered; no runtime allocation.
const Profiles = preload("res://scripts/world/hazard_profiles.gd")
const Aligned = preload("res://scripts/world/aligned_track.gd")
const Coach = preload("res://scripts/world/arcade_coach.gd")
const Datum = preload("res://scripts/world/rail_datum.gd")
const Projected = preload("res://scripts/world/projected_contact.gd")
const SHADOW_Y := .139 # .014m above highest measured sleeper; below rail head .34
const RAIL_HEAD_HALF_WIDTH := Datum.HEAD_HALF_WIDTH
static var _mesh: PlaneMesh
static var _material: ShaderMaterial
static var _vertices: Dictionary = {}
static var _startup_reports: Dictionary = {}
static var _selected: Array[MultiMeshInstance3D]=[]
static var _scores: PackedFloat32Array=[]

# One placement rule: tread plane = rail datum, visual top bounded by
# the existing independent hazard profile. Metro preserves its historical top.
# All six authored source/LOD meshes are zero-based and contact-verified.
static func align_vehicle(visual: Node3D, kind: String) -> void:
	if kind == "metro":
		var local := Coach.bounds(visual)
		assert(local.size.y > .01)
		visual.scale.y *= (Profiles.METRO_TOP-Datum.TOP)/local.size.y
	visual.position.y=Datum.TOP
	# Compensate for any non-zero imported offset, not for individual wheel
	# drift (which must fail the offline/runtime asset validation).
	var grounded := Coach.bounds(visual)
	visual.position.y += Datum.TOP - grounded.position.y

static func align_metro(visual: Node3D) -> void:
	align_vehicle(visual, "metro")

static func _collect(node: Node3D, parent_transform: Transform3D, output: Array[Dictionary]) -> void:
	var xf := parent_transform * node.transform
	if node is MeshInstance3D:
		var item := node as MeshInstance3D
		if item.mesh != null:
			output.append({"mesh":item.mesh,"transform":xf,"bounds":xf*item.get_aabb()})
	for child in node.get_children():
		if child is Node3D:
			_collect(child, xf, output)

static func _mesh_points(mesh: Mesh) -> PackedVector3Array:
	var id := mesh.get_instance_id()
	if _vertices.has(id):
		return _vertices[id]
	var points := PackedVector3Array()
	for i in range(mesh.get_surface_count()):
		var arrays := mesh.surface_get_arrays(i)
		if not arrays.is_empty() and arrays[Mesh.ARRAY_VERTEX]!=null:
			var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
			var indices=arrays[Mesh.ARRAY_INDEX]
			if indices==null or indices.is_empty():
				points.append_array(vertices)
			else:
				var seen:=PackedByteArray()
				seen.resize(vertices.size())
				for j in indices:
					if seen[j]==0:
						points.append(vertices[j])
						seen[j]=1
	_vertices[id]=points
	return points

# Test actual wheel-tread vertices in an independent window around EVERY
# baked axle/side. An AABB minimum elsewhere in the car cannot satisfy this.
# The visual model can be nested under a normalized coach or rotated consist.
static func inspect_car(car: Node3D, parent_transform: Transform3D=Transform3D.IDENTITY) -> Dictionary:
	var items: Array[Dictionary] = []
	_collect(car,parent_transform,items)
	assert(not items.is_empty())
	var bounds: AABB = items[0]["bounds"]
	for item in items:
		bounds=bounds.merge(item["bounds"])
	var model := Datum.find_model(car, parent_transform)
	assert(not model.is_empty(), "Rolling stock is missing measured source axle metadata")
	if model.is_empty():
		return {"bounds":bounds,"rail_hits":[false,false],"contacts":PackedVector3Array(),"axles":[],"all_grounded":false}
	var xf: Transform3D = model["transform"]
	var source_axles: Array = Datum.AXLES[model["name"]]
	var window := Datum.SAMPLE_RADIUS * xf.basis.z.length()
	var samples := PackedVector3Array()
	for item in items:
		if (item["bounds"] as AABB).position.y > Datum.TOP+.20:
			continue
		var transform: Transform3D = item["transform"]
		for v in _mesh_points(item["mesh"]):
			var p := transform * v
			if p.y <= Datum.TOP+.20:
				samples.append(p)
	var axle_reports: Array[Dictionary] = []
	var rail_hits := [true,true]
	var contacts := PackedVector3Array()
	var all_grounded := true
	for side in [-1.0,1.0]:
		for z in source_axles:
			var nominal := xf * Vector3(side*Datum.OFFSET,0,float(z))
			var side_index := 0 if nominal.x < bounds.get_center().x else 1
			var x := bounds.get_center().x + (-1.0 if side_index==0 else 1.0)*Datum.OFFSET
			var best := Vector3(x,INF,nominal.z)
			for p in samples:
				if absf(p.x-x)<=Datum.HEAD_HALF_WIDTH+.005 and absf(p.z-nominal.z)<window and p.y<best.y:
					best=p
			var found := best.is_finite()
			var grounded := found and absf(best.y-Datum.TOP)<=Datum.CONTACT_TOLERANCE
			rail_hits[side_index] = rail_hits[side_index] and grounded
			all_grounded = all_grounded and grounded
			axle_reports.append({"nominal": Vector3(x,Datum.TOP,nominal.z),"actual":best,"grounded":grounded})
			if found:
				contacts.append(best)
	return {"bounds":bounds,"rail_hits":rail_hits,"contacts":contacts,"axles":axle_reports,"all_grounded":all_grounded}

static func _inspect_startup_clone(car: Node3D, parent_transform: Transform3D=Transform3D.IDENTITY) -> Dictionary:
	var model := Datum.find_model(car,parent_transform)
	assert(not model.is_empty())
	var key := str(model.get("transform"))+":"+str(model.get("name"))
	# Full-detail and mobile asset paths share a basename, but not mesh data.
	# Include mesh instance IDs (shared by pooled duplicates) to distinguish them.
	var meshes: Array[Dictionary] = []
	_collect(car,parent_transform,meshes)
	for mesh in meshes:
		key += ":"+str(mesh["mesh"].get_instance_id())
	if not _startup_reports.has(key):
		_startup_reports[key] = inspect_car(car,parent_transform)
	return _startup_reports[key]

static func _prepare() -> void:
	if _mesh!=null:
		return
	_mesh=PlaneMesh.new()
	_mesh.size=Vector2.ONE
	var shader:=Shader.new()
	shader.code="""
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
varying float opacity_strength;
instance uniform float opacity_multiplier : hint_range(0.0, 1.0) = 1.0;
void vertex() { opacity_strength = INSTANCE_CUSTOM.x; }
void fragment() {
	vec2 p=abs(UV*2.0-1.0);
	float falloff=(1.0-smoothstep(0.38,1.0,p.x))*(1.0-smoothstep(0.67,1.0,p.y));
	ALBEDO=vec3(.037,.029,.023);
	ALPHA=falloff*opacity_strength*opacity_multiplier;
}
"""
	_material=ShaderMaterial.new()
	_material.shader=shader

# parent = existing parked/moving obstacle pool root. art = imported visual
# after normalized placement. Call AFTER train material assignment.
# Every shadow sits under the rail heads; rails and wheels remain opaque.
static func attach(parent: Node3D, art: Node3D, kind: String) -> MultiMeshInstance3D:
	_prepare()
	var reports: Array[Dictionary] = []
	if kind=="consist":
		for child in art.get_children():
			if child is Node3D:
				reports.append(_inspect_startup_clone(child,art.transform))
	else:
		reports.append(_inspect_startup_clone(art))
	var transforms: Array[Transform3D] = []
	var opacity: PackedFloat32Array = []
	for report in reports:
		if not bool(report["all_grounded"]):
			push_error("Unverified rolling-stock wheel/rail contact: "+kind)
		var b: AABB = report["bounds"]
		var c:=b.get_center()
		transforms.append(Transform3D(Basis.from_scale(Vector3(b.size.x*1.16,1,b.size.z*1.02)),Vector3(c.x,SHADOW_Y,c.z)))
		opacity.append(.60)
		for contact in report["contacts"]:
			var p: Vector3 = contact
			# One stronger soft wheel contact per axle/side, same shared draw.
			transforms.append(Transform3D(Basis.from_scale(Vector3(.57,1,.78)),Vector3(p.x,SHADOW_Y+.002,p.z)))
			opacity.append(.44)
	var multi:=MultiMesh.new()
	multi.transform_format=MultiMesh.TRANSFORM_3D
	multi.use_custom_data=true
	multi.mesh=_mesh
	multi.instance_count=transforms.size()
	for i in range(transforms.size()):
		multi.set_instance_transform(i,transforms[i])
		multi.set_instance_custom_data(i,Color(opacity[i],0,0,1))
	var shadow:=MultiMeshInstance3D.new()
	shadow.name="TrainGroundContact"
	shadow.multimesh=multi
	shadow.material_override=_material
	shadow.layers=1
	shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	shadow.visibility_range_end=52.0
	shadow.visibility_range_end_margin=4.0
	shadow.set_meta("grounding_reports",reports)
	# Mark the existing train/arcade-deck meshes after their reflection layer
	# assignment; actors never receive this contact projection. Keep all
	# original geometry/collision/visual transforms intact.
	for item in parent.find_children("*","MeshInstance3D",true,false):
		Projected.mark_receiver(item as MeshInstance3D)
	parent.add_child(shadow)
	if Projected.supported() and not reports.is_empty():
		var union:AABB=reports[0]["bounds"]
		for report in reports:
			union=union.merge(report["bounds"])
		var c:=union.get_center()
		var size:=Vector3(union.size.x*1.16,Projected.TRAIN_DEPTH,union.size.z*1.02)
		var decal:=Projected.make("ProjectedUnderbody",size,false,.44)
		decal.position=Vector3(c.x,SHADOW_Y,c.z)
		decal.hide() # Only four nearest train roots are enabled per update.
		shadow.add_child(decal)
	return shadow

# Strict projection budget avoids Mobile's per-mesh eight-decal limit.
# Existing multimesh contact quads remain on all other trains. The four
# slots are reused; setters run only when a train enters/leaves the budget.
static func update_projected_shadows(obstacles:Array, camera_z:float)->void:
	if not Projected.supported():
		return
	if _selected.size()!=Projected.TRAIN_LIMIT:
		_selected.resize(Projected.TRAIN_LIMIT)
		_scores.resize(Projected.TRAIN_LIMIT)
	_selected.fill(null)
	_scores.fill(INF)
	for entry in obstacles:
		var node:=entry.get("node") as Node3D
		if not is_instance_valid(node) or not node.visible:
			continue
		var shadows:=node.get_node_or_null("TrainGroundContact") as MultiMeshInstance3D
		if shadows==null:
			continue
		var decal:=shadows.get_node_or_null("ProjectedUnderbody") as Decal
		if decal==null:
			continue
		# Distance to projected train extent, not car center; a long
		# consist can be near the camera while its center is off-screen.
		var delta:=maxf(0.0,absf(node.global_position.z+decal.position.z-camera_z)-decal.size.z*.5)
		if delta>33.0: continue
		for i in range(Projected.TRAIN_LIMIT):
			if delta>=_scores[i]: continue
			for j in range(Projected.TRAIN_LIMIT-1,i,-1):
				_selected[j]=_selected[j-1]
				_scores[j]=_scores[j-1]
			_selected[i]=shadows
			_scores[i]=delta
			break
	for entry in obstacles:
		var node:=entry.get("node") as Node3D
		if not is_instance_valid(node):
			continue
		var shadows:=node.get_node_or_null("TrainGroundContact") as MultiMeshInstance3D
		if shadows==null:
			continue
		var decal:=shadows.get_node_or_null("ProjectedUnderbody") as Decal
		var enabled:=shadows in _selected
		if decal!=null and decal.visible!=enabled:
			decal.visible=enabled
			shadows.set_instance_shader_parameter("opacity_multiplier",.72 if enabled else 1.0)
	_selected.fill(null)

# Release script-owned references when the scene exits; scene meshes keep their own references.
static func clear_cache()->void:
	_vertices.clear()
	_startup_reports.clear()
	_selected.clear()
	_scores.clear()
	_mesh=null
	_material=null
	Projected.clear_cache()
