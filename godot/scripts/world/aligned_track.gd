extends RefCounted

const Surfaces = preload("res://scripts/world/railway_surfaces.gd")
const Trim=preload("res://scripts/world/trim_atlas.gd")
const Projected=preload("res://scripts/world/projected_contact.gd")
const SLEEPERS=preload("res://assets/models/modular20/WeatheredSleepers.glb")
static var _variants:Array[Mesh]=[]

const Datum = preload("res://scripts/world/rail_datum.gd")
const LANES := [-2.6, 0.0, 2.6]
# Measured wheel tread outer radius extends to +/-0.8m in source,
# and the car is uniformly scaled by .68. Rail-head centres therefore
# follow the scaled wheel treads, not the previous shared four rails.
const RAIL_OFFSET := Datum.OFFSET
const RAIL_TOP := Datum.TOP
const SEGMENT_LENGTH := 20.0
const SLEEPER_WIDTH := 1.78
const SLEEPER_COUNT := 27
const WIRE_Y := 4.35
const WIRE_THICKNESS_SCALE := 0.24

static func rebuild(kit: Node3D,seed_value:int=0) -> bool:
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

	var heads := _batch("AlignedRailHeads",head.mesh,rail_positions)
	heads.material_override = Surfaces.surface("rail_head")
	heads.layers=2
	kit.add_child(heads)
	var feet := _batch("AlignedRailFeet",foot.mesh,foot_positions)
	feet.material_override = Surfaces.surface("rail_base")
	feet.layers=2
	feet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	kit.add_child(feet)
	if _variants.is_empty():
		var authored:=SLEEPERS.instantiate() as Node3D
		for i in range(3):
			var v:=authored.find_child("WeatheredSleeper%d"%i,true,false) as MeshInstance3D
			assert(v!=null)
			_variants.append(v.mesh)
		authored.free()
	var sleepers:=Node3D.new()
	sleepers.name="AlignedSleepers"
	kit.add_child(sleepers)
	var rng:=RandomNumberGenerator.new()
	rng.seed=seed_value+6193
	var choices:=PackedInt32Array()
	var tints:=PackedColorArray()
	for i in range(LANES.size()*SLEEPER_COUNT):
		choices.append(rng.randi_range(0,2))
		var wear:=rng.randf_range(.63,.98)
		tints.append(Color(wear,wear*.96,wear*.90))
	for variant in range(3):
		var transforms:=sleeper_transforms(_variants[variant].get_aabb())
		var selected:Array[Transform3D]=[]
		var colors:=PackedColorArray()
		for i in range(transforms.size()):
			if choices[i]==variant:
				selected.append(transforms[i])
				colors.append(tints[i])
		var batch:=_batch("WeatheredSleeperBatch%d"%variant,_variants[variant],selected,colors)
		batch.material_override=Trim.material("trim_arch")
		Projected.mark_receiver(batch)
		sleepers.add_child(batch)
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
			var basis:=Basis.from_scale(Vector3(1,1,SEGMENT_LENGTH/maxf(bounds.size.z,.001)))
			transforms.append(Transform3D(basis, Vector3(x - center.x, 0, -center.z*basis.z.z)))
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

static func _batch(name: String, mesh: Mesh, transforms: Array[Transform3D],colors:PackedColorArray=PackedColorArray()) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.name = name
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.use_colors = not colors.is_empty()
	mm.instance_count = transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
		if mm.use_colors:
			mm.set_instance_color(i,colors[i])
	node.multimesh = mm
	return node


# Release script-owned references when the scene exits; scene meshes keep their own references.
static func clear_cache()->void:
	_variants.clear()
