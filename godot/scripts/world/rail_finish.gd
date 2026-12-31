extends RefCounted
## Original model geometry/livery with startup-cached projected UVs and
## photo-derived packed detail. No per-frame triplanar or material duplication.
const PBR=preload("res://scripts/world/pbr_material.gd")
const ROOT="res://assets/textures/mobile_pbr/"
static var _meshes: Dictionary={}
static var _materials: Dictionary={}
static func _with_uv(mesh:Mesh)->Mesh:
	var key:=mesh.get_instance_id()
	if _meshes.has(key):
		return _meshes[key]
	var out:=ArrayMesh.new()
	for i in range(mesh.get_surface_count()):
		var arrays:=mesh.surface_get_arrays(i)
		var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
		var uv:=PackedVector2Array()
		uv.resize(vertices.size())
		for v in range(vertices.size()):
			var p:=vertices[v]
			var n:=normals[v].abs()
			if n.x>=n.y and n.x>=n.z:
				uv[v]=Vector2(p.z,p.y)*0.55
			elif n.y>=n.z:
				uv[v]=Vector2(p.x,p.z)*0.55
			else:
				uv[v]=Vector2(p.x,p.y)*0.55
		arrays[Mesh.ARRAY_TEX_UV]=uv
		# Generated tangents for the authored coordinate projection.
		var tmp:=ArrayMesh.new()
		tmp.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var st:=SurfaceTool.new()
		st.create_from(tmp,0)
		st.generate_tangents()
		st.set_material(mesh.surface_get_material(i))
		out=st.commit(out)
	# UV reconstruction would otherwise discard the imported distance LODs.
	var importer:=ImporterMesh.from_mesh(out)
	importer.generate_lods(25.0,60.0,[])
	var lod_mesh:=importer.get_mesh()
	_meshes[key]=lod_mesh
	return lod_mesh
static func _material(original:Material,group:String)->StandardMaterial3D:
	var key:=str(original.get_instance_id() if original!=null else 0)+":"+group
	if _materials.has(key):
		return _materials[key]
	var src:=original as BaseMaterial3D
	var m:StandardMaterial3D
	if "glass" in group:
		m=StandardMaterial3D.new()
		m.albedo_color=src.albedo_color if src!=null else Color(0.12,0.18,0.23)
		m.roughness=0.22
		m.metallic=0.0
		m.transparency=BaseMaterial3D.TRANSPARENCY_DISABLED
	else:
		var texture_key: String = "rail_steel" if ("metal" in group or "steel" in group or "silver" in group) else "coach_paint"
		m=PBR.create(load(ROOT+texture_key+"_base.jpg") as Texture2D,load(ROOT+texture_key+"_orm.webp") as Texture2D,load(ROOT+texture_key+"_normal.webp") as Texture2D,Vector3.ONE,0.24)
		m.albedo_color=src.albedo_color if src!=null else Color.WHITE
		m.texture_repeat=true
	if src!=null:
		m.vertex_color_use_as_albedo=src.vertex_color_use_as_albedo
		m.vertex_color_is_srgb=src.vertex_color_is_srgb
	_materials[key]=m
	return m
static func apply(visual:Node3D)->void:
	for child in visual.find_children("*","MeshInstance3D",true,false):
		var node:=child as MeshInstance3D
		if node.mesh==null or node.mesh.get_surface_count()==0:
			continue
		var original:=node.mesh
		var group:=String(node.name).to_lower()
		node.mesh=_with_uv(original)
		for surface in range(original.get_surface_count()):
			node.set_surface_override_material(surface,_material(original.surface_get_material(surface),group))
		node.layers=2
