extends RefCounted
## Grounded rolling-stock art for the fictional arcade scene. No rail or
## traversal physics. The imported mesh is never altered; no runtime allocation.
const Profiles = preload("res://scripts/world/hazard_profiles.gd")
const Aligned = preload("res://scripts/world/aligned_track.gd")
const Coach = preload("res://scripts/world/arcade_coach.gd")
const TREAD_BAND := 0.025
const SHADOW_Y := .175
const RAIL_HEAD_HALF_WIDTH := .07 # measured authored game track mesh
static var _mesh: PlaneMesh
static var _material: ShaderMaterial
static var _vertices: Dictionary = {}

# Legacy Metro offset was based on pre-normalization source data. Current
# glTF has zero-based tread vertices. Maintain the existing collision top.
static func align_metro(visual: Node3D) -> void:
	var local := Coach.bounds(visual)
	assert(local.size.y > 0.01)
	var previous_scale := visual.scale.y
	visual.scale.y *= (Profiles.METRO_TOP-Aligned.RAIL_TOP)/local.size.y
	visual.position.y = Aligned.RAIL_TOP + (visual.position.y-local.position.y) * visual.scale.y/previous_scale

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
			points.append_array(arrays[Mesh.ARRAY_VERTEX])
	_vertices[id]=points
	return points

# Actual lowest band vertices, post-transform, tested against the authored
# rail-head envelope. Wheels are separated along the local longitudinal axis.
static func inspect_car(car: Node3D, parent_transform: Transform3D=Transform3D.IDENTITY) -> Dictionary:
	var items: Array[Dictionary] = []
	_collect(car,parent_transform,items)
	assert(not items.is_empty())
	var bounds: AABB = items[0]["bounds"]
	for item in items:
		bounds=bounds.merge(item["bounds"])
	var sides: Array[Array] = [[],[]]
	var hit_by_side := [false,false]
	for item in items:
		if (item["bounds"] as AABB).position.y > bounds.position.y + TREAD_BAND:
			continue
		var transform: Transform3D = item["transform"]
		for v in _mesh_points(item["mesh"]):
			var p := transform * v
			if p.y>bounds.position.y+TREAD_BAND:
				continue
			var lateral:=p.x-bounds.get_center().x
			if absf(absf(lateral)-Aligned.RAIL_OFFSET)>RAIL_HEAD_HALF_WIDTH + .005:
				continue
			var index := 0 if lateral < 0 else 1
			sides[index].append(p.z)
			hit_by_side[index]=true
	var contact_centers:=PackedVector3Array()
	for i in range(2):
		var zs:Array=sides[i]
		zs.sort()
		if zs.is_empty():
			continue
		var lo:=float(zs[0])
		var hi:=lo
		for sample in zs:
			if float(sample)-hi>.36:
				contact_centers.append(Vector3(bounds.get_center().x+(-1.0 if i==0 else 1.0)*Aligned.RAIL_OFFSET,bounds.position.y,(lo+hi)*.5))
				lo=float(sample)
			hi=float(sample)
		contact_centers.append(Vector3(bounds.get_center().x+(-1.0 if i==0 else 1.0)*Aligned.RAIL_OFFSET,bounds.position.y,(lo+hi)*.5))
	return {"bounds":bounds,"rail_hits":hit_by_side,"contacts":contact_centers}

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
void vertex() { opacity_strength = INSTANCE_CUSTOM.x; }
void fragment() {
	vec2 p=abs(UV*2.0-1.0);
	float falloff=(1.0-smoothstep(0.24,1.0,p.x))*(1.0-smoothstep(0.45,1.0,p.y));
	ALBEDO=vec3(.037,.029,.023);
	ALPHA=falloff*opacity_strength;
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
				reports.append(inspect_car(child,art.transform))
	else:
		reports.append(inspect_car(art))
	var transforms: Array[Transform3D] = []
	var opacity: PackedFloat32Array = []
	for report in reports:
		var b: AABB = report["bounds"]
		var c:=b.get_center()
		transforms.append(Transform3D(Basis.from_scale(Vector3(b.size.x*1.22,1,b.size.z*1.04)),Vector3(c.x,SHADOW_Y,c.z)))
		opacity.append(.47)
		for contact in report["contacts"]:
			var p: Vector3 = contact
			# One stronger soft wheel contact per axle/side, same shared draw.
			transforms.append(Transform3D(Basis.from_scale(Vector3(.57,1,.78)),Vector3(p.x,SHADOW_Y+.002,p.z)))
			opacity.append(.38)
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
	shadow.visibility_range_end=42.0
	shadow.visibility_range_end_margin=4.0
	shadow.set_meta("grounding_reports",reports)
	parent.add_child(shadow)
	return shadow


# Release script-owned references when the scene exits; scene meshes keep their own references.
static func clear_cache()->void:
	_vertices.clear()
	_mesh=null
	_material=null
