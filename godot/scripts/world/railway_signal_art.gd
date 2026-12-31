extends RefCounted
## Original decorative colour-light signal props. These visual lamps are not
## a real railway signal system or an instruction to operate railway equipment.
static var _materials: Dictionary = {}

static func _mat(label: String, color: Color, emissive: bool = false) -> StandardMaterial3D:
	if _materials.has(label):
		return _materials[label]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.68
	if emissive:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = 1.6
	_materials[label] = m
	return m

static func _mesh(parent: Node3D, label: String, shape: Mesh, position: Vector3, material: Material, turn: float = 0.0) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.name = label
	item.mesh = shape
	item.position = position
	item.rotation.x = turn
	item.material_override = material
	item.visibility_range_end = 110.0
	item.visibility_range_end_margin = 12.0
	parent.add_child(item)
	return item

static func _box(parent: Node3D, label: String, size: Vector3, position: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_mesh(parent,label,mesh,position,material)

static func _cylinder(parent: Node3D, label: String, radius: float, height: float, position: Vector3, material: Material, forward: bool = false) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 16
	mesh.rings = 1
	_mesh(parent,label,mesh,position,material,PI/2.0 if forward else 0.0)

static func replace(kit: Node3D, variant: int) -> void:
	for child in kit.find_children("Signal*","MeshInstance3D",true,false):
		child.get_parent().remove_child(child)
		child.free()
	var root := Node3D.new()
	root.name = "DecorativeIndianSignals"
	kit.add_child(root)
	for i in range(2):
		var prop := Node3D.new()
		prop.name = "ColourLight%d" % i
		var side := -1.0 if (variant+i)%2==0 else 1.0
		prop.position = Vector3(side*4.38,0.09,-6.0+float(i)*12.0)
		root.add_child(prop)
		_build(prop,(variant+i)%3)
		_batch_signal(prop)

static func _build(parent: Node3D, active: int) -> void:
	var steel := _mat("steel",Color(0.63,0.66,0.66))
	var dark := _mat("head",Color(0.055,0.067,0.075))
	var cement := _mat("base",Color(0.52,0.48,0.41))
	var lens_off := _mat("lens_off",Color(0.11,0.13,0.12))
	_box(parent,"ConcretePlinth",Vector3(0.48,0.20,0.55),Vector3(0,0.10,0),cement)
	_cylinder(parent,"GalvanizedMast",0.065,3.76,Vector3(0,1.95,0),steel)
	_cylinder(parent,"BlackMastCollar",0.074,0.18,Vector3(0,1.0,0),dark)
	_box(parent,"ThreeAspectBackplate",Vector3(0.38,1.25,0.16),Vector3(0,3.46,0.02),dark)
	var colors := [Color(0.92,0.06,0.025),Color(1.0,0.65,0.04),Color(0.05,0.88,0.38)]
	for i in range(3):
		var y := 3.86-float(i)*0.40
		_cylinder(parent,"LampHood%d" % i,0.172,0.25,Vector3(0,y,0.16),dark,true)
		_cylinder(parent,"Lens%d" % i,0.122,0.024,Vector3(0,y,0.30),_mat("lit%d" % i,colors[i],true) if i==active else lens_off,true)
	_box(parent,"InspectionCabinet",Vector3(0.24,0.43,0.25),Vector3(0.24,0.74,-0.04),steel)
	for y in [0.65,1.0,1.35,1.70,2.05,2.40,2.75,3.10]:
		_box(parent,"LadderRung",Vector3(0.24,0.035,0.045),Vector3(0,y,-0.16),steel)
	for x in [-0.12,0.12]:
		_box(parent,"LadderUpright",Vector3(0.035,2.65,0.035),Vector3(x,1.90,-0.16),steel)

# Fuse static parts sharing a material into one surface. Keeps the original
# detailed silhouette while avoiding hundreds of mobile draw submissions.
static func _batch_signal(parent: Node3D) -> void:
	var groups: Dictionary = {}
	var mats: Dictionary = {}
	var parts := 0
	for child in parent.get_children():
		var item := child as MeshInstance3D
		if item == null or item.mesh == null:
			continue
		var mat := item.material_override
		var key := mat.get_instance_id()
		if not groups.has(key):
			var tool := SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			groups[key] = tool
			mats[key] = mat
		var tool := groups[key] as SurfaceTool
		for i in range(item.mesh.get_surface_count()):
			tool.append_from(item.mesh,i,item.transform)
		parts += 1
		parent.remove_child(item)
		item.free()
	var combined := ArrayMesh.new()
	for key in groups:
		var tool := groups[key] as SurfaceTool
		tool.set_material(mats[key])
		tool.commit(combined)
	var result := MeshInstance3D.new()
	result.name = "BatchedSignalHousing"
	result.mesh = combined
	result.visibility_range_end = 110.0
	result.visibility_range_end_margin = 12.0
	parent.add_child(result)
	parent.set_meta("detail_part_count",parts)


# Release script-owned references when the scene exits; scene meshes keep their own references.
static func clear_cache()->void:
	_materials.clear()
