extends SceneTree
## Reimport and shade the six actual CC0-derived model LODs. Collision remains
## independent of asset geometry; this verifies the source fit and material path.
const RailFinish = preload("res://scripts/world/rail_finish.gd")
const ROOT := "res://assets/models/rail_island/"
const ASSETS := ["icf-arcade.glb","lhb-arcade.glb","dmrc-rs1-mobile.glb","vande-bharat-whiteblue-mobile.glb","wap7-arcade.glb","wdm2-arcade.glb"]
var failures := 0
var checks := 0

func _initialize() -> void:
	call_deferred("_run")

func require(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", label)

func visit(node: Node3D, parent_transform: Transform3D, stats: Dictionary) -> void:
	var transform := parent_transform * node.transform
	if node is MeshInstance3D:
		var inst := node as MeshInstance3D
		if inst.mesh != null:
			var aabb := transform * inst.get_aabb()
			stats["bounds"] = aabb if int(stats["mesh_count"]) == 0 else (stats["bounds"] as AABB).merge(aabb)
			stats["mesh_count"] += 1
			for surface in range(inst.mesh.get_surface_count()):
				var mat := inst.mesh.surface_get_material(surface) as BaseMaterial3D
				var arrays := inst.mesh.surface_get_arrays(surface)
				require(mat != null, str(node.name) + " authored material")
				if mat != null:
					stats["names"].append(mat.resource_name.to_lower())
				var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
				var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
				var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
				var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
				stats["triangles"] += (indices.size() if not indices.is_empty() else vertices.size()) / 3
				require(vertices.size() == uvs.size() and vertices.size() == norms.size() and tangents.size() == vertices.size() * 4, str(node.name)+" vertex/UV/normal/tangent lengths")
				var attrs_ok := true
				if vertices.size() == uvs.size() and vertices.size() == norms.size() and tangents.size() == vertices.size()*4:
					for j in range(vertices.size()):
						var tangent := Vector3(tangents[j*4],tangents[j*4+1],tangents[j*4+2])
						attrs_ok = attrs_ok and vertices[j].is_finite() and norms[j].is_finite() and uvs[j].is_finite() and tangent.is_finite()
						attrs_ok = attrs_ok and absf(norms[j].length()-1.0) < 0.02 and absf(tangent.length()-1.0) < 0.02 and absf(tangent.dot(norms[j])) < 0.03 and absf(absf(tangents[j*4+3])-1.0) < 0.02
					require(attrs_ok, str(node.name)+" finite orthogonal authored normals and tangents")
				var color = arrays[Mesh.ARRAY_COLOR]
				if color != null and not color.is_empty():
					stats["color_surface_count"] += 1
					require(color.size() == vertices.size(), str(node.name)+" vertex color retained")
	for child in node.get_children():
		if child is Node3D:
			visit(child as Node3D,transform,stats)

func model_stats(node: Node3D) -> Dictionary:
	var stats := {"bounds":AABB(),"mesh_count":0,"triangles":0,"names":[],"color_surface_count":0}
	visit(node,Transform3D.IDENTITY,stats)
	stats["names"].sort()
	return stats

func _run() -> void:
	for asset in ASSETS:
		var orig := load(ROOT+asset) as PackedScene
		var compact := load(ROOT+"lod_mobile/"+asset) as PackedScene
		require(orig!=null and compact!=null,asset+" original and LOD imported")
		if orig == null or compact == null:
			continue
		var base := orig.instantiate() as Node3D
		var lod := compact.instantiate() as Node3D
		var before := model_stats(base)
		var after := model_stats(lod)
		require(before["mesh_count"]==after["mesh_count"], asset+" semantic groups same")
		require(before["names"]==after["names"],asset+" exact semantic livery names")
		require(before["color_surface_count"]==after["color_surface_count"],asset+" palette surfaces retained")
		var ob: AABB = before["bounds"]
		var lb: AABB = after["bounds"]
		require(ob.position.distance_to(lb.position)<0.002 and ob.size.distance_to(lb.size)<0.002,asset+" exact original pivot/bounds")
		require(int(after["triangles"])<int(before["triangles"])*0.65,asset+" actual triangle reduction")
		RailFinish.apply(lod)
		for node in lod.find_children("*","MeshInstance3D",true,false):
			var mesh := node as MeshInstance3D
			require(mesh.visible and mesh.layers==2, str(node.name)+" visible after real RailFinish")
			for surface in range(mesh.mesh.get_surface_count()):
				var material := mesh.get_surface_override_material(surface)
				require(material != null and material.resource_name.begins_with("RailPBR_"),str(node.name)+" actual material assigned, no white fallback")
				if material is StandardMaterial3D and material.resource_name.to_lower().ends_with("railcar_white"):
					require(material.albedo_color.get_luminance()>.45 and material.metallic<=.10001,"white livery authored diffuse color retained")
					require(material.emission_enabled and material.emission_energy_multiplier<=.10001,"bounded painted-surface shadow fill")

		print("TRAIN_LOD ",asset," ",before["triangles"]," -> ",after["triangles"]," bounds=",lb)
		base.free()
		lod.free()
	print("TRAIN_LOD_TEST checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)
