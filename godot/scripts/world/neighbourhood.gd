extends RefCounted

# Scene-local visual scenery. All buildings remain outside the running corridor.
const SHOP = preload("res://assets/models/mint/indian-market-shop-row-mobile.glb")
const APARTMENT = preload("res://assets/models/mint/indian-apartment-building-mobile.glb")
const HOUSE = preload("res://assets/models/mint/indian-house-mobile.glb")
const GROUND_Y := -0.05
const NEAR_X := 13.2
const SCENERY_DISTANCE := 92.0

static func build(segment: Node3D, variant: int) -> void:
	var district := Node3D.new()
	district.name = "Neighbourhood"
	segment.add_child(district)
	for side in [-1.0, 1.0]:
		var ground := MeshInstance3D.new()
		ground.name = "NeighbourhoodGround_" + ("East" if side > 0.0 else "West")
		var plane := PlaneMesh.new()
		plane.size = Vector2(24.0, 20.0)
		ground.mesh = plane
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.45,0.37,0.28)
		mat.albedo_texture = preload("res://assets/textures/territory/rock_ground_02_albedo.jpg")
		mat.uv1_scale = Vector3(6,5,1)
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		mat.roughness = 0.95
		ground.material_override = mat
		ground.position = Vector3(side * 19.0, GROUND_Y, 0.0)
		district.add_child(ground)
		var flipping := (variant + (1 if side > 0.0 else 0)) % 3
		match flipping:
			0:
				place(district, SHOP, "Market", side, -5.2, 4.8, -0.7316122)
				place(district, APARTMENT, "Apartment", side, 5.2, 6.0, -0.9553915)
			1:
				place(district, HOUSE, "House", side, -5.6, 4.2, -0.950997)
				place(district, SHOP, "Market", side, 5.0, 5.1, -0.7316122)
			2:
				place(district, APARTMENT, "Apartment", side, -5.0, 6.4, -0.9553915)
				place(district, HOUSE, "House", side, 5.6, 4.0, -0.950997)

static func place(parent: Node3D, packed: PackedScene, label: String, side: float, z: float, size: float, foot_y: float) -> void:
	var prop := packed.instantiate() as Node3D
	prop.name = "%s_%s" % [label, "East" if side > 0.0 else "West"]
	prop.position = Vector3(side * (NEAR_X + (0.75 if label == "Apartment" else 0.0)), GROUND_Y - foot_y * size, z)
	prop.scale = Vector3.ONE * size
	# Local front faces +Z in the imported art. Face the track from each side.
	prop.rotation.y = -side * PI / 2.0
	# Different pile silhouettes rather than a dead-straight wall.
	if label == "House":
		prop.rotation.y += side * .10
	for node in prop.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		mesh.visibility_range_end = SCENERY_DISTANCE
		mesh.visibility_range_end_margin = 10.0
		# Distant scenery should not consume per-triangle shadow passes.
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(prop)
