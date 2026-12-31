extends RefCounted
## Explicit imported surface names and offline baked UV/tangents preserve livery.
## No startup runtime UV rebuild, no material fallback rendered as white.
const PBR=preload("res://scripts/world/pbr_material.gd")
const ROOT="res://assets/textures/mobile_pbr/"
static var _materials:Dictionary={}
static func _material(original:BaseMaterial3D,group:String,has_vertex_color:bool)->StandardMaterial3D:
	var key:=str(original.get_instance_id())+":"+group
	if _materials.has(key):
		return _materials[key]
	var m:StandardMaterial3D
	if group.ends_with("_glass"):
		m=StandardMaterial3D.new()
		m.albedo_color=original.albedo_color
		if has_vertex_color:
			m.albedo_color=Color(.76,.84,.90)
		m.roughness=.28
		m.metallic=0.0
		m.transparency=BaseMaterial3D.TRANSPARENCY_DISABLED
	else:
		var steel:=group.ends_with("_metal") or group.ends_with("_steel") or group.ends_with("_silver")
		var texture_key: String="rail_steel" if steel else "coach_paint"
		m=PBR.create(load(ROOT+texture_key+"_base.jpg") as Texture2D,load(ROOT+texture_key+"_orm.webp") as Texture2D,load(ROOT+texture_key+"_normal.webp") as Texture2D,Vector3.ONE,.38 if steel else .62)
		m.albedo_color=original.albedo_color if not has_vertex_color else Color(.92,.92,.92)
		if steel:
			# Satin car-body steel is not polished rail-head metal. Keep a
			# diffuse component so actual shade does not read as black shells.
			m.metallic=.46
			if not has_vertex_color:
				m.albedo_color=m.albedo_color.lightened(.14)
		else:
			# Painted coach livery remains primarily diffuse. A restrained
			# color-matched minimum shadow fill avoids black silhouette in
			# the reflection-probe boundary without a new real-time light.
			m.metallic=.10
			if not has_vertex_color and group in ["railcar_white","railcar_blue","railcar_door_blue","metrocar_white","metrocar_red"]:
				m.emission_enabled=true
				m.emission=original.albedo_color
				m.emission_energy_multiplier=.10
		m.texture_repeat=true
	m.vertex_color_use_as_albedo=has_vertex_color or original.vertex_color_use_as_albedo
	m.vertex_color_is_srgb=original.vertex_color_is_srgb
	m.resource_name="RailPBR_"+group
	_materials[key]=m
	return m
static func apply(visual:Node3D)->void:
	for child in visual.find_children("*","MeshInstance3D",true,false):
		var node:=child as MeshInstance3D
		if node.mesh==null or node.mesh.get_surface_count()==0:
			continue
		for surface in range(node.mesh.get_surface_count()):
			var original:=node.mesh.surface_get_material(surface) as BaseMaterial3D
			var arrays:=node.mesh.surface_get_arrays(surface)
			if original==null or arrays[Mesh.ARRAY_TEX_UV]==null or arrays[Mesh.ARRAY_TANGENT]==null:
				push_error("Train asset missing authored livery or UV/tangent: "+String(node.name))
				node.hide()
				continue
			var group:=original.resource_name.to_lower()
			if not (group.begins_with("railcar_") or group.begins_with("metrocar_")):
				push_error("Unknown train material semantic group: "+group)
				node.hide()
				continue
			var color_array=arrays[Mesh.ARRAY_COLOR]
			node.set_surface_override_material(surface,_material(original,group,color_array!=null and not color_array.is_empty()))
		node.layers=2


# Release script-owned references when the scene exits; scene meshes keep their own references.
static func clear_cache()->void:
	_materials.clear()
