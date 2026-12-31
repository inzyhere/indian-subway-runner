extends RefCounted

const Surfaces = preload("res://scripts/world/railway_surfaces.gd")

const LANES := [-2.5, 0.0, 2.5]
# Measured wheel tread outer radius extends to +/-0.8m in source,
# and the car is uniformly scaled by .68. Rail-head centres therefore
# follow the scaled wheel treads, not the previous shared four rails.
const RAIL_OFFSET := 0.52
const RAIL_TOP := 0.34
const SEGMENT_LENGTH := 36.0
const SLEEPER_WIDTH := 1.78
const SLEEPER_COUNT := 48
const WIRE_Y := 4.35
const WIRE_THICKNESS_SCALE := 0.24

static func rebuild(kit: Node3D) -> bool:
	var head: MeshInstance3D
	var foot: MeshInstance3D
	var sleeper: MeshInstance3D
	var wire: MeshInstance3D
	var to_remove: Array[Node] = []
	for item in kit.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := item as MeshInstance3D
		var name := String(mesh_node.name)
		if name.begins_with("ContactWire"):
			if wire == null:
				wire = mesh_node
			to_remove.append(mesh_node)
		elif name.begins_with("RailFoot"):
			if foot == null:
				foot = mesh_node
			to_remove.append(mesh_node)
		elif name.begins_with("Rail"):
			if head == null:
				head = mesh_node
			to_remove.append(mesh_node)
		elif name.begins_with("Sleeper"):
			if sleeper == null:
				sleeper = mesh_node
			to_remove.append(mesh_node)
	if head == null or foot == null or sleeper == null or wire == null:
		push_error("Track kit is missing an original rail/sleeper mesh.")
		return false
	var rail_positions := rail_transforms(head.get_aabb())
	var foot_positions := rail_transforms(foot.get_aabb())
	var sleeper_positions := sleeper_transforms(sleeper.get_aabb())
	var heads := _batch("AlignedRailHeads",head.mesh,rail_positions)
	heads.material_override = Surfaces.surface("rail_head")
	heads.layers=2
	kit.add_child(heads)
	var feet := _batch("AlignedRailFeet",foot.mesh,foot_positions)
	feet.material_override = Surfaces.surface("rail_base")
	feet.layers=2
	feet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	kit.add_child(feet)
	var sleeper_batch := _batch("AlignedSleepers",sleeper.mesh,sleeper_positions)
	sleeper_batch.material_override = Surfaces.surface("concrete")
	kit.add_child(sleeper_batch)
	var wire_batch := _batch("AlignedContactWires", wire.mesh, wire_transforms(wire.get_aabb()))
	wire_batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	kit.add_child(wire_batch)
	for n in to_remove:
		n.get_parent().remove_child(n)
		n.free()
	Surfaces.decorate_track(kit)
	return true

static func rail_transforms(bounds: AABB) -> Array[Transform3D]:
	var transforms: Array[Transform3D] = []
	var center := bounds.get_center()
	for lane in LANES:
		for side in [-1.0, 1.0]:
			var x := float(lane) + float(side) * RAIL_OFFSET
			transforms.append(Transform3D(Basis.IDENTITY, Vector3(x - center.x, 0, 0)))
	return transforms

static func sleeper_transforms(bounds: AABB) -> Array[Transform3D]:
	var transforms: Array[Transform3D] = []
	var center := bounds.get_center()
	var scale := SLEEPER_WIDTH / bounds.size.x
	for lane in LANES:
		for i in range(SLEEPER_COUNT):
			var z := -SEGMENT_LENGTH * 0.5 + (float(i) + 0.5) * SEGMENT_LENGTH / float(SLEEPER_COUNT)
			transforms.append(Transform3D(Basis.from_scale(Vector3(scale,1,1)), Vector3(float(lane)-center.x*scale,0,z-center.z)))
	return transforms

static func wire_transforms(bounds: AABB) -> Array[Transform3D]:
	var transforms: Array[Transform3D] = []
	var scaling := Vector3(WIRE_THICKNESS_SCALE, WIRE_THICKNESS_SCALE, SEGMENT_LENGTH / bounds.size.z)
	var basis := Basis.from_scale(scaling)
	for lane in LANES:
		transforms.append(Transform3D(basis, Vector3(float(lane), WIRE_Y, 0.0) - basis * bounds.get_center()))
	return transforms

static func _batch(name: String, mesh: Mesh, transforms: Array[Transform3D]) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.name = name
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
	node.multimesh = mm
	return node
