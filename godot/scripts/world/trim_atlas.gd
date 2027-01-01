extends RefCounted
const PBR=preload("res://scripts/world/pbr_material.gd")
const ROOT="res://assets/textures/mobile_pbr/"
static var _materials:Dictionary={}
static var _meshes:Dictionary={}
static func material(sheet:String)->StandardMaterial3D:
	if not _materials.has(sheet):
		var m:=PBR.create(load(ROOT+sheet+"_base.jpg") as Texture2D,load(ROOT+sheet+"_orm.webp") as Texture2D,load(ROOT+sheet+"_normal.webp") as Texture2D,Vector3.ONE,.65)
		m.vertex_color_use_as_albedo=true
		m.texture_repeat=false
		_materials[sheet]=m
	return _materials[sheet]
static func box(size:Vector3,sheet:String,slot:int,grime:bool=false)->ArrayMesh:
	var key:="%s:%d:%s:%s"%[sheet,slot,str(size),str(grime)]
	if _meshes.has(key):
		return _meshes[key]
	var primitive:=BoxMesh.new()
	primitive.size=size
	if grime:
		primitive.subdivide_height=5
	var a:=primitive.get_mesh_arrays()
	var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
	var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var colors:=PackedColorArray()
	colors.resize(v.size())
	var cell:=Vector2(.25,.25) if sheet=="prop_atlas" else Vector2(1,.25)
	var origin:=Vector2(float(slot%4)*.25,float(slot/4)*.25) if sheet=="prop_atlas" else Vector2(0,float(slot)*.25)
	if sheet=="prop_atlas":
		origin.y=float(floori(float(slot)/4.0))*.25
	const PAD:=.015625 # 32px @ 2048, 16px @ 1024; match dilation
	for i in range(uv.size()):
		uv[i]=origin+Vector2(PAD,PAD)+uv[i]*(cell-Vector2(PAD*2,PAD*2))
		var value:=lerpf(.64,1.0,clampf((v[i].y+size.y*.5)/.5,0.0,1.0)) if grime else 1.0
		colors[i]=Color(value,value,value,1)
	a[Mesh.ARRAY_TEX_UV]=uv
	a[Mesh.ARRAY_COLOR]=colors
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	_meshes[key]=mesh
	return mesh
static func place(parent:Node3D,label:String,pos:Vector3,size:Vector3,sheet:String,slot:int,grime:bool=false,shadow:bool=false)->MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.name=label
	n.position=pos
	n.mesh=box(size,sheet,slot,grime)
	n.material_override=material(sheet)
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	parent.add_child(n)
	return n
static func batch_boxes(parent:Node3D,label:String,sheet:String,slot:int,transforms:Array[Transform3D])->void:
	var m:=MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.mesh=box(Vector3.ONE,sheet,slot)
	m.instance_count=transforms.size()
	for i in range(transforms.size()):
		m.set_instance_transform(i,transforms[i])
	var node:=MultiMeshInstance3D.new()
	node.name=label
	node.multimesh=m
	node.material_override=material(sheet)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	parent.add_child(node)


# Release script-owned references when the scene exits; scene meshes keep their own references.
static func clear_cache()->void:
	_materials.clear()
	_meshes.clear()
