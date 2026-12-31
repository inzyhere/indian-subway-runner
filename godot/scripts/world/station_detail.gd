extends RefCounted
## Original Indian railway details, mostly batched and recycled with each
## 20-unit segment. None of these meshes are gameplay colliders.
const Cutaway = preload("res://scripts/world/decorative_overpass_visibility.gd")
const BRIDGE_CLEARANCE := 8.1
const DETAIL_RANGE := 70.0
static var _box_mesh: BoxMesh
static var _sphere: SphereMesh
static var _material: StandardMaterial3D

static func _prepare() -> void:
	if _box_mesh != null:
		return
	_box_mesh = BoxMesh.new()
	_box_mesh.size = Vector3.ONE
	_sphere = SphereMesh.new()
	_sphere.radius = 0.5
	_sphere.height = 1.0
	_sphere.radial_segments = 12
	_sphere.rings = 7
	_material = StandardMaterial3D.new()
	_material.vertex_color_use_as_albedo = true
	_material.roughness = 0.82

static func _row(pos: Vector3, size: Vector3, color: Color, rotation: float = 0.0) -> Dictionary:
	return {"transform":Transform3D(Basis(Vector3.UP,rotation).scaled(size),pos),"color":color}

static func _beam(a: Vector3, b: Vector3, width: float, color: Color) -> Dictionary:
	var difference := b-a
	var basis := Basis.looking_at(difference.normalized(),Vector3.UP)
	return {"transform":Transform3D(basis.scaled_local(Vector3(width,width,difference.length())),(a+b)*0.5),"color":color}

static func _batch(parent: Node3D, label: String, rows: Array[Dictionary], mesh: Mesh, shadow: bool = false) -> void:
	if rows.is_empty():
		return
	var batch := MultiMeshInstance3D.new()
	batch.name = label
	var data := MultiMesh.new()
	data.transform_format = MultiMesh.TRANSFORM_3D
	data.use_colors = true
	data.mesh = mesh
	data.instance_count = rows.size()
	for i in range(rows.size()):
		data.set_instance_transform(i,rows[i]["transform"])
		data.set_instance_color(i,rows[i]["color"])
	batch.multimesh = data
	batch.material_override = _material
	batch.visibility_range_end = DETAIL_RANGE
	batch.visibility_range_end_margin = 12.0
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(batch)

static func build(segment: Node3D, variant: int) -> void:
	_prepare()
	var root := Node3D.new()
	root.name = "RailwayDetail"
	segment.add_child(root)
	var platform: Array[Dictionary] = []
	var metal: Array[Dictionary] = []
	var foliage: Array[Dictionary] = []
	var props: Array[Dictionary] = []
	var bridge: Array[Dictionary] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 7941 + variant*359
	var red := Color(0.57,0.19,0.13)
	var sandstone := Color(0.78,0.57,0.36)
	var teal := Color(0.12,0.39,0.43)
	var yellow := Color(0.95,0.65,0.12)
	var dark := Color(0.15,0.18,0.19)
	for side in [-1.0,1.0]:
		# Platform riser stripes and tactile warning studs at safe locations.
		for i in range(13):
			var z := -9.0+1.5*i
			platform.append(_row(Vector3(side*4.724,0.22,z),Vector3(0.048,0.33,1.44), red if (i+variant)%4!=0 else sandstone))
		for i in range(73):
			var z := -9.72+0.27*i
			for row in [0,1]:
				platform.append(_row(Vector3(side*(4.98+0.17*row),0.545,z),Vector3(0.11,0.035,0.10),yellow.darkened(float((i+variant)%4)*0.028)))
		# Roof gutters, trim, and support collars.
		var gutter:Array[Dictionary]=[_row(Vector3(side*4.78,3.72,0),Vector3(0.12,0.20,19.75),teal)]
		_batch(root,"CanopyGutter%d"%(1 if side<0.0 else 2),gutter,_box_mesh,true)
		for z in [-7.9,-2.9,2.3,7.8]:
			props.append(_row(Vector3(side*6.9,1.04,z),Vector3(0.29,0.76,0.29),red))
			props.append(_row(Vector3(side*6.9,1.46,z),Vector3(0.30,0.12,0.30),yellow))
		# Distinct equipment and water stands are outside the active tracks.
		for z in [-6.0,4.5]:
			props.append(_row(Vector3(side*7.58,0.92,z),Vector3(0.58,0.78,0.50),teal))
			props.append(_row(Vector3(side*7.58,1.35,z),Vector3(0.66,0.12,0.58),sandstone))
			props.append(_row(Vector3(side*7.26,1.01,z),Vector3(0.035,0.45,0.37),Color(0.24,0.54,0.58)))
		# A second, softer silhouette layer at the boundary breaks the
		# repeated rectangular skyline: layered, rounded shade trees.
		for z in [-6.8,1.6,7.3]:
			var x: float = float(side)*(9.6+rng.randf_range(0.3,1.9))
			var h := rng.randf_range(3.2,4.4)
			props.append(_row(Vector3(x,h*0.45,z),Vector3(0.32,h*0.9,0.32),Color(0.33,0.22,0.15)))
			for k in range(3):
				var dx := float(k-1)*0.7
				foliage.append(_row(Vector3(x+dx,h+0.15,z+rng.randf_range(-0.65,0.65)),Vector3(2.0,2.1,2.3),Color(0.20,0.38,0.15).lightened(rng.randf_range(0.0,0.19))))
	# Real-world visual detail: rail clips and baseplates; they remain within
	# the existing sleeper/rail envelope and are purely decorative.
	for lane in [-2.6,0.0,2.6]:
		for i in range(27):
			var z := -10.0+(float(i)+0.5)*20.0/27.0
			for side in [-1.0,1.0]:
				metal.append(_row(Vector3(lane+side*0.52,0.139,z),Vector3(0.30,0.044,0.30),Color(0.29,0.21,0.15)))
				metal.append(_row(Vector3(lane+side*0.67,0.17,z),Vector3(0.085,0.08,0.16),dark))
	# Indian railway pedestrian overbridge with clearance above the highest
	# camera/arcade deck. The bridge repeats on alternating districts only.
	if variant%3==1:
		var z := -1.5
		bridge.append(_row(Vector3(0,BRIDGE_CLEARANCE+0.30,z),Vector3(18.7,0.60,2.65),sandstone))
		# Covered steel foot-overbridge: corrugated gabled roofing and
		# diagonal lattice sides above the deck, visible at the horizon.
		var roof_y := BRIDGE_CLEARANCE+2.66
		for roof_side in [-1.0,1.0]:
			var slope := float(roof_side)*0.24
			var roof_basis := Basis(Vector3.RIGHT,slope).scaled_local(Vector3(18.9,0.15,1.65))
			bridge.append({"transform":Transform3D(roof_basis,Vector3(0,roof_y,z+roof_side*0.78)),"color":Color(0.18,0.39,0.52)})
		for section in range(8):
			var ax := -8.8+float(section)*2.2
			var bx := ax+2.2
			for side in [-1.0,1.0]:
				var zz: float = z+float(side)*1.17
				bridge.append(_beam(Vector3(ax,BRIDGE_CLEARANCE+0.70,zz),Vector3(bx,BRIDGE_CLEARANCE+2.44,zz),0.13,teal))
				bridge.append(_beam(Vector3(ax,BRIDGE_CLEARANCE+2.44,zz),Vector3(bx,BRIDGE_CLEARANCE+0.70,zz),0.095,teal))
		for side in [-1.0,1.0]:
			bridge.append(_row(Vector3(side*8.95,BRIDGE_CLEARANCE/2.0,z),Vector3(0.72,BRIDGE_CLEARANCE,0.82),teal))
			bridge.append(_row(Vector3(side*8.95,0.60,z),Vector3(1.2,1.2,1.2),sandstone))
			# Visible return stairs and mid-landing beyond the platform edge.
			var stairs_x: float = float(side)*9.95
			for step in range(21):
				var progress := float(step+1)/21.0
				bridge.append(_row(Vector3(stairs_x,0.52+(BRIDGE_CLEARANCE*0.5-0.52)*progress,z-7.0+5.3*progress),Vector3(1.7,0.17,0.30),sandstone))
				bridge.append(_row(Vector3(stairs_x-side*1.2,BRIDGE_CLEARANCE*0.5+(BRIDGE_CLEARANCE*0.5+0.60)*progress,z-1.7-5.3*progress),Vector3(1.5,0.18,0.30),sandstone))
			bridge.append(_row(Vector3(stairs_x-side*0.55,BRIDGE_CLEARANCE*0.5,z-1.5),Vector3(3.0,0.26,1.1),teal))
			bridge.append(_row(Vector3(stairs_x-side*1.2,BRIDGE_CLEARANCE+0.45,z-4.0),Vector3(1.6,0.30,5.8),teal))
			for rail_side in [-1.0,1.0]:
				bridge.append(_row(Vector3(stairs_x-side*1.2+rail_side*0.73,BRIDGE_CLEARANCE+1.2,z-4.0),Vector3(0.10,0.10,5.8),teal))
			bridge.append(_row(Vector3(0,BRIDGE_CLEARANCE+1.28,z+side*1.20),Vector3(18.7,0.14,0.16),teal))
			for k in range(16):
				bridge.append(_row(Vector3(-8.8+float(k)*1.17,BRIDGE_CLEARANCE+0.88,z+side*1.20),Vector3(0.12,0.84,0.12),teal))
			bridge.append(_row(Vector3(0,BRIDGE_CLEARANCE+0.68,z+side*1.20),Vector3(18.7,0.11,0.12),teal))
	_batch(root,"PlatformEdgesAndTactile",platform,_box_mesh)
	_batch(root,"RailFasteners",metal,_box_mesh)
	_batch(root,"PlatformFixtures",props,_box_mesh,true)
	_batch(root,"LayeredTreeCanopies",foliage,_sphere,true)
	if not bridge.is_empty():
		var split := Cutaway.split_overhead(bridge,"transform")
		_batch(root,"IndianFootbridge",split[1],_box_mesh,true)
		_batch(root,"IndianFootbridgeDeck",split[0],_box_mesh,true)
		Cutaway.mark(root.get_node("IndianFootbridgeDeck") as GeometryInstance3D,AABB(Vector3(-5.5,BRIDGE_CLEARANCE,-3.3),Vector3(11.0,3.1,3.6)))


# Release script-owned references when the scene exits; scene meshes keep their own references.
static func clear_cache()->void:
	_box_mesh=null
	_sphere=null
	_material=null
