extends RefCounted
## Original material library. One cached resource per material for all six
## recycled sections. World-scale UVs from the original track/platform kit.
const ROOT := "res://assets/textures/railway_detail/"
static var _materials: Dictionary = {}

static func surface(key: String) -> StandardMaterial3D:
	if _materials.has(key):
		return _materials[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	var texture_key := key
	match key:
		"ballast":
			m.roughness = 0.95
			m.uv1_scale = Vector3(1.55,1.55,1.0)
		"concrete":
			m.roughness = 0.91
			m.uv1_scale = Vector3(1.15,1.15,1.15)
		"platform":
			m.roughness = 0.87
			m.uv1_scale = Vector3(0.8,0.8,1.0)
		"canopy":
			m.roughness = 0.66
			m.metallic = 0.18
			m.uv1_scale = Vector3(1.0,1.0,1.0)
		"rail_head":
			texture_key = ""
			m.albedo_color = Color(0.63,0.65,0.67)
			m.metallic = 0.42
			m.roughness = 0.32
		"rail_base":
			texture_key = ""
			m.albedo_color = Color(0.28,0.20,0.16)
			m.metallic = 0.32
			m.roughness = 0.78
	if not texture_key.is_empty():
		m.albedo_texture = load(ROOT+texture_key+"_albedo.png") as Texture2D
		m.normal_enabled = true
		m.normal_texture = load(ROOT+texture_key+"_normal.png") as Texture2D
		m.normal_scale = 0.65 if key == "ballast" else 0.4
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		m.texture_repeat = true
	_materials[key] = m
	return m

static func decorate_track(kit: Node3D) -> void:
	for node in kit.find_children("*","MeshInstance3D",true,false):
		var mesh := node as MeshInstance3D
		var label := String(mesh.name)
		if label == "BallastBed":
			mesh.material_override = surface("ballast")
		elif label.ends_with("Drain"):
			mesh.material_override = surface("concrete")

static func decorate_platform(kit: Node3D) -> void:
	for node in kit.find_children("*","MeshInstance3D",true,false):
		var mesh := node as MeshInstance3D
		var label := String(mesh.name)
		if label.begins_with("Platform"):
			mesh.material_override = surface("platform")
		elif label.begins_with("CanopyRoof"):
			mesh.material_override = surface("canopy")
		elif label.begins_with("Lamp"):
			var lamp := StandardMaterial3D.new()
			lamp.albedo_color = Color(1.0,0.92,0.74)
			lamp.emission_enabled = true
			lamp.emission = Color(1.0,0.82,0.53)
			lamp.emission_energy_multiplier = 0.3
			mesh.material_override = lamp

static func decorate_station(kit: Node3D) -> void:
	for node in kit.find_children("*","MeshInstance3D",true,false):
		var mesh := node as MeshInstance3D
		var label := String(mesh.name)
		if label == "Roof":
			mesh.material_override = surface("canopy")
		elif label in ["Facade","BasePlinth"]:
			mesh.material_override = surface("concrete")
