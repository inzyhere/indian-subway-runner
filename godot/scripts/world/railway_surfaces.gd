extends RefCounted
## Original material library. One cached resource per material for all six
## recycled sections. World-scale UVs from the original track/platform kit.
const ROOT := "res://assets/textures/mobile_pbr/"
const PBR=preload("res://scripts/world/pbr_material.gd")
const Projected=preload("res://scripts/world/projected_contact.gd")
static var _materials: Dictionary = {}
static func surface(key: String) -> StandardMaterial3D:
	if _materials.has(key):
		return _materials[key] as StandardMaterial3D
	var texture_key:=key
	var uv:=Vector3.ONE
	var strength:=0.65
	var tint:=Color.WHITE
	match key:
		"ballast":
			# Authored top face covers 8.4 × 20 m with 4.2 × 4 UV.
			# Equal physical texel density (about 0.72 m per map repeat).
			uv=Vector3(2.8,7.0,1)
			strength=0.92
		"concrete","platform":
			texture_key="concrete"
			uv=Vector3(1.15,1.15,1)
			strength=0.58
		"canopy":
			strength=0.6
		"rail_head":
			texture_key="rail_steel"
			uv=Vector3(1,5,1)
			strength=0.22
			tint=Color(0.83,0.86,0.88)
		"rail_base":
			texture_key="rail_rust"
			uv=Vector3(1,4,1)
			strength=0.45
			tint=Color(0.70,0.55,0.44)
	var m:=PBR.create(load(ROOT+texture_key+"_base.jpg") as Texture2D,
		load(ROOT+texture_key+"_orm.webp") as Texture2D,
		load(ROOT+texture_key+"_normal.webp") as Texture2D,uv,strength)
	m.albedo_color=tint
	m.texture_repeat=true
	_materials[key]=m
	return m

static func decorate_track(kit: Node3D) -> void:
	for node in kit.find_children("*","MeshInstance3D",true,false):
		var mesh := node as MeshInstance3D
		var label := String(mesh.name)
		if label == "BallastBed":
			mesh.material_override = surface("ballast")
			Projected.mark_receiver(mesh)
		elif label.ends_with("Drain"):
			mesh.material_override = surface("concrete")
			Projected.mark_receiver(mesh)

static func decorate_platform(kit: Node3D) -> void:
	for node in kit.find_children("*","MeshInstance3D",true,false):
		var mesh := node as MeshInstance3D
		var label := String(mesh.name)
		if label.begins_with("Platform"):
			mesh.material_override = surface("platform")
			Projected.mark_receiver(mesh)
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


# Release script-owned references when the scene exits; scene meshes keep their own references.
static func clear_cache()->void:
	_materials.clear()
