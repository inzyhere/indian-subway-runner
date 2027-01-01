extends RefCounted
## The built-in mobile set is generated once at prewarm or during board preview.
## Combining by material avoids creating a scene node for every stripe and nozzle.
const BOARDS := ["Monsoon", "Jalsa", "Peacock"]
const NAVY := Color("172e4e")
const AMBER := Color("ffae27")
const CORAL := Color("f43f4c")
const SILVER := Color("dce8f0")
const CYAN := Color("28daf2")
const LIGHT := Color("ddfdff")
static var _meshes: Dictionary={}
static var _materials: Dictionary={}

static func _material(key:String)->StandardMaterial3D:
	if _materials.has(key): return _materials[key]
	var mat:=StandardMaterial3D.new()
	mat.resource_name="Pickup_"+key
	match key:
		"navy":
			mat.albedo_color=NAVY
			mat.roughness=.48
		"amber":
			mat.albedo_color=AMBER
			mat.roughness=.30
			mat.metallic=.20
		"coral":
			mat.albedo_color=CORAL
			mat.roughness=.28
			mat.metallic=.15
		"silver":
			mat.albedo_color=SILVER
			mat.roughness=.26
			mat.metallic=.42 # diffuse component even if no local probe
		"cyan":
			mat.albedo_color=CYAN
			mat.roughness=.30
			mat.emission_enabled=true
			mat.emission=CYAN
			mat.emission_energy_multiplier=.36
		"light":
			mat.albedo_color=LIGHT
			mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	_materials[key]=mat
	return mat

static func _add(parts:Dictionary,key:String,mesh:Mesh,at:Vector3=Vector3.ZERO,rotation:Vector3=Vector3.ZERO,scale:Vector3=Vector3.ONE)->void:
	if not parts.has(key): parts[key]=[]
	parts[key].append([mesh,Transform3D(Basis.from_euler(rotation).scaled_local(scale),at)])

static func _cylinder(rt:float,rb:float,h:float,sides:int=10)->CylinderMesh:
	var m:=CylinderMesh.new()
	m.top_radius=rt
	m.bottom_radius=rb
	m.height=h
	m.radial_segments=sides
	m.rings=0
	return m

static func _capsule(radius:float,height:float)->CapsuleMesh:
	var m:=CapsuleMesh.new()
	m.radius=radius
	m.height=height
	m.radial_segments=8
	m.rings=1
	return m

static func _magnet_body()->ArrayMesh:
	# Smooth semicircular enamel body in XY. Hollow silhouette remains
	# readable as the 3D pickup spins; the steel terminals are separate.
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const ARC_STEPS:=14
	const ROUND_STEPS:=10
	const ROWS:=ARC_STEPS+3
	for i in range(ROWS):
		var a:=clampf(float(i-1)/ARC_STEPS,0,1)*PI
		# Extend each end into its straight pole in the SAME mesh.
		# Continuous normals avoid overlapping coplanar red cylinders.
		var straight:=.085 if i==0 or i==ROWS-1 else 0.0
		var center:=Vector3(.29*cos(a),.14-.29*sin(a)+straight,0)
		for j in range(ROUND_STEPS+1):
			var b:=float(j)/ROUND_STEPS*TAU
			var n:=Vector3(cos(a)*cos(b),-sin(a)*cos(b),sin(b))
			st.set_normal(n)
			st.set_uv(Vector2(float(i)/(ROWS-1),float(j)/ROUND_STEPS))
			st.add_vertex(center+.115*n)
	for i in range(ROWS-1):
		for j in range(ROUND_STEPS):
			var a:=i*(ROUND_STEPS+1)+j
			var b:=a+ROUND_STEPS+1
			for index in [a,b,a+1,a+1,b,b+1]: st.add_index(index)
	return st.commit()

static func _assemble(parts:Dictionary)->ArrayMesh:
	var out:=ArrayMesh.new()
	for key in parts:
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for part in parts[key]:
			st.append_from(part[0],0,part[1])
		st.set_material(_material(key))
		st.commit(out)
	return out

static func mesh_for(kind:String)->ArrayMesh:
	if _meshes.has(kind): return _meshes[kind]
	var parts:Dictionary={}
	match kind:
		"magnet":
			_add(parts,"coral",_magnet_body(),Vector3.ZERO,Vector3(0,0,PI))
			for side:float in [-1.0,1.0]:
				# Dark gasket makes pole boundaries legible; bright bevel
				# and top cap give a durable, molded-metal appearance.
				_add(parts,"navy",_cylinder(.118,.118,.028),Vector3(side*.29,-.238,0))
				_add(parts,"amber",_cylinder(.115,.115,.13),Vector3(side*.29,-.315,0))
				_add(parts,"silver",_cylinder(.115,.096,.025),Vector3(side*.29,-.3925,0))
		"Monsoon", "Jalsa", "Peacock":
			var rail: String = {"Monsoon":"amber", "Jalsa":"coral", "Peacock":"cyan"}[kind]
			var tread: String = {"Monsoon":"navy", "Jalsa":"amber", "Peacock":"navy"}[kind]
			var accent: String = {"Monsoon":"cyan", "Jalsa":"navy", "Peacock":"amber"}[kind]
			var flat := Vector3(PI/2,0,0)
			_add(parts,"navy",_capsule(.30,.98),Vector3(0,-.015,0),flat,Vector3(1,1.52,.23))
			_add(parts,rail,_capsule(.29,.95),Vector3(0,.024,0),flat,Vector3(1,1.54,.10))
			_add(parts,tread,_capsule(.20,.86),Vector3(0,.057,0),flat,Vector3(1,1.42,.04))
			for side:float in [-1.0,1.0]:
				_add(parts,accent,_capsule(.035,.96),Vector3(side*.26,-.008,0),flat)
				_add(parts,"silver",_capsule(.047,.42),Vector3(side*.17,-.08,.37),flat)
				var angle := side * (.45 if kind=="Peacock" else -.55)
				_add(parts,accent,_capsule(.035,.28),Vector3(side*.07,.06,-.34),Vector3(PI/2,angle,0),Vector3(1,1,.34))
		"jet":
			# Rounded composite-coated twin canisters, gasket outlines,
			# shaped steel nozzles and a compact harness backplate.
			_add(parts,"navy",_capsule(.26,.66),Vector3(0,0,0),Vector3.ZERO,Vector3(1,1,.50))
			_add(parts,"cyan",_capsule(.10,.23),Vector3(0,.04,.155),Vector3.ZERO,Vector3(1,1,.30))
			for side:float in [-1.0,1.0]:
				var x:=side*.285
				_add(parts,"amber",_capsule(.125,.62),Vector3(x,.02,0))
				_add(parts,"navy",_cylinder(.129,.129,.045),Vector3(x,-.155,0))
				_add(parts,"silver",_cylinder(.105,.13,.13),Vector3(x,-.275,0))
				_add(parts,"navy",_cylinder(.129,.129,.038),Vector3(x,-.355,0))
				_add(parts,"cyan",_cylinder(.087,.087,.025),Vector3(x,-.382,0))
				_add(parts,"silver",_capsule(.042,.29),Vector3(side*.45,.08,0),Vector3(0,0,side*PI/3.5))
		"exhaust":
			# Compact opaque tapered plumes with a bright inner core.
			# Scale the one prewarmed node for flicker; no lights/particles.
			for side:float in [-1.0,1.0]:
				_add(parts,"cyan",_cylinder(.083,.006,.37,8),Vector3(side*.285,-.215,0))
				_add(parts,"light",_cylinder(.05,.004,.23,8),Vector3(side*.285,-.12,0))
		_:
			return null
	var result:=_assemble(parts)
	_meshes[kind]=result
	return result

static func part(node_name:String,mesh:ArrayMesh)->MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.name=node_name
	node.mesh=mesh
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

static func clear_cache()->void:
	_meshes.clear()
	_materials.clear()
