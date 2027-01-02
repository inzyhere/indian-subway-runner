extends RefCounted
# Alternatives are constructed with the regular pool, never during a chase.
static func slab(parent:Node3D,size:Vector3,pos:Vector3,color:Color)->void:
	var obj:=MeshInstance3D.new()
	var material:=StandardMaterial3D.new()
	material.albedo_color=color
	material.roughness=0.55
	var mesh:=BoxMesh.new()
	mesh.size=size
	mesh.material=material
	obj.mesh=mesh
	obj.position=pos
	parent.add_child(obj)

static func warm(root:Node3D,ordinary:Node3D,kind:String)->void:
	var frame:=Node3D.new()
	frame.name="SeasonObstacle"
	root.add_child(frame)
	root.set_meta("ordinary_name",String(ordinary.name))
	frame.hide()
	var high:=kind=="high"
	var paint:=Color("fcb52b") if high else Color("1482a8")
	var edge:=Color("152d41")
	var y:=1.61 if high else 0.48
	slab(frame,Vector3(1.98,0.82 if high else 0.96,0.54),Vector3(0,y,0),paint)
	for d in [-1,1]:
		slab(frame,Vector3(0.12,2.26 if high else 1.08,0.58),Vector3(d*0.92,1.13 if high else 0.54,0),edge)
		var arrow:=Node3D.new()
		frame.add_child(arrow)
		arrow.position=Vector3(d*0.175,y,0.288)
		arrow.rotation.z=d*0.65*(1 if high else -1)
		slab(arrow,Vector3(0.53,0.13,0.035),Vector3.ZERO,edge if high else Color.WHITE)
	if not high:
		slab(frame,Vector3(1.96,0.14,0.60),Vector3(0,1.03,0),Color("9ef6ff"))
	else:
		for x in [-0.68,0.68]:
			slab(frame,Vector3(0.22,0.14,0.04),Vector3(x,y,0.29),Color("a52617"))

static func select(root:Node3D,kind:String,mode:String)->void:
	var special:bool=(mode=="monsoon" and kind=="low") or (mode=="gantry" and kind=="high")
	root.get_node("SeasonObstacle").visible=special
	root.get_node(NodePath(String(root.get_meta("ordinary_name")))).visible=not special
