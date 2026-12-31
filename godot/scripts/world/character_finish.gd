extends RefCounted
## Improve material response without altering the original rig, face or body.
const CLOTH = preload("res://assets/textures/railway_detail/cloth_weave.png")
static var _cache: Dictionary = {}
static func apply(actor: Node3D) -> void:
	for item in actor.find_children("*","MeshInstance3D",true,false):
		var mesh := item as MeshInstance3D
		if mesh.mesh == null:
			continue
		for surface in range(mesh.mesh.get_surface_count()):
			var original := mesh.mesh.surface_get_material(surface) as StandardMaterial3D
			if original == null:
				continue
			var label := original.resource_name.to_lower()
			# Resource names are retained by GLTF import; never replace skin,
			# eyes, lashes or hair with a fabric texture.
			if not ("purple" in label or "denim" in label or "suit" in label or "jacket" in label or "pants" in label):
				continue
			var key := original.get_instance_id()
			if not _cache.has(key):
				var mat := original.duplicate() as StandardMaterial3D
				mat.albedo_texture = CLOTH
				mat.roughness = 0.86
				mat.uv1_scale = Vector3(2.0,2.0,1.0)
				mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				mat.texture_repeat = true
				_cache[key] = mat
			mesh.set_surface_override_material(surface,_cache[key] as StandardMaterial3D)
