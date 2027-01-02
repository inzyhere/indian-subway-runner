extends RefCounted
## Original rounded arcade props, not a third-party kit. Build only on pool
## prewarm. One shared opaque mesh per visual; surfaces batch by material.
const Catalog=preload("res://scripts/world/gear_catalog.gd")
const NAVY := Color("172e4e")
const AMBER := Color("ffae27")
const CORAL := Color("f43f4c")
const SILVER := Color("dce8f0")
const CYAN := Color("28daf2")
const LIGHT := Color("ddfdff")
static var _meshes: Dictionary={}
static var _materials: Dictionary={}
static var _deck_cache:Dictionary={}
static var _deck_order:Array[String]=[]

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

static func _torus(r:float,t:float)->TorusMesh:
	var m:=TorusMesh.new()
	m.inner_radius=r-t
	m.outer_radius=r+t
	m.rings=16
	m.ring_segments=6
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

## Original sculpted deck cross-sections and paint motifs; a board instance
## keeps its mesh reference even after the small menu cache evicts it.
static func _deck_depth(t:float,f:int)->float:
	return .015+.050*pow(absf(t*2.0-1.0),3.0)+.006*float(f%4)*pow(absf(t*2.0-1.0),2.0)
# Authored silhouette control points from independent design ideas:
# compact cruiser, kite, dart, leaf, broad freight deck, dual-tip racer,
# angular wing, lotus, asymmetric flow, waisted sprint and others.
const DECK_OUTLINES=[
	[.35,.88,.98,1.,.94,.80,.30], [.16,.62,1.,.72,.96,.48,.18],
	[.10,.35,.72,1.,.78,.42,.12], [.45,.85,.94,1.,.95,.86,.42],
	[.10,.45,.90,1.,.72,.32,.08], [.72,.95,1.,1.,1.,.95,.72],
	[.30,.95,.82,.90,.82,.95,.30], [.25,.62,.95,.76,.96,.62,.08],
	[.15,.80,1.,.65,1.,.80,.15], [.45,.94,.72,.87,1.,.64,.25],
	[.58,.90,.68,1.,.68,.90,.58], [.60,.80,.95,.78,.95,.80,.60],
	[.20,.72,1.,.90,.55,.40,.10], [.10,.45,.65,.68,.95,.95,.52],
	[.50,.85,.96,.90,.83,.95,.60], [.20,.85,.55,.95,.55,.85,.20]]
static func _deck_width(t:float,form:Vector4,f:int)->float:
	var values:Array=DECK_OUTLINES[f]
	var step:=clampf(t,0.0,1.0)*6.0
	var i:=mini(5,int(step));var f0:=step-float(i)
	# Smooth at the control points while preserving radically different tips.
	var a:=float(values[i]);var b:=float(values[i+1])
	var before:=float(values[maxi(i-1,0)]);var after:=float(values[mini(i+2,6)])
	var m0:=(b-before)*.5;var m1:=(after-a)*.5
	var f2:=f0*f0;var f3:=f2*f0
	var profile:=(2*f3-3*f2+1)*a+(f3-2*f2+f0)*m0+(-2*f3+3*f2)*b+(f3-f2)*m1
	return form.y*.5*clampf(profile,minf(a,b),maxf(a,b))
static func _paint(color:Color,rough:float,metal:float=0.0)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=color;m.roughness=rough;m.metallic=metal
	return m
static func _quad(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,normal:Vector3)->void:
	for v in ([a,c,b,a,d,c] if (b-a).cross(c-a).dot(normal)>0.0 else [a,b,c,a,c,d]):
		st.set_normal(normal);st.set_uv(Vector2(v.x,v.z));st.add_vertex(v)
static func _tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,normal:Vector3)->void:
	for v in ([a,c,b] if (b-a).cross(c-a).dot(normal)>0.0 else [a,b,c]):
		st.set_normal(normal);st.set_uv(Vector2(v.x,v.z));st.add_vertex(v)
static func _deck_surface(out:ArrayMesh,form:Vector4,f:int,material:Material,surface:int)->void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const STEPS:=24
	for k in range(STEPS):
		var t:=float(k)/STEPS;var q:=float(k+1)/STEPS
		var z0:=(t-.5)*form.x;var z1:=(q-.5)*form.x
		var w0:=_deck_width(t,form,f);var w1:=_deck_width(q,form,f)
		var a:=_deck_depth(t,f);var b:=_deck_depth(q,f)
		match surface:
			0:
				_quad(st,Vector3(-w0*.95,a+.075,z0),Vector3(-w1*.95,b+.075,z1),Vector3(w1*.95,b+.075,z1),Vector3(w0*.95,a+.075,z0),Vector3.UP)
			1:
				for side:float in [-1.0,1.0]:
					var n:=Vector3(side,.35,0).normalized()
					_quad(st,Vector3(side*w0,a+.038,z0),Vector3(side*w1,b+.038,z1),Vector3(side*w1*.95,b+.075,z1),Vector3(side*w0*.95,a+.075,z0),n)
					_quad(st,Vector3(side*w0*.88,a-.018,z0),Vector3(side*w1*.88,b-.018,z1),Vector3(side*w1,b+.038,z1),Vector3(side*w0,a+.038,z0),Vector3(side,-.25,0).normalized())
			2:
				_quad(st,Vector3(-w0*.88,a-.018,z0),Vector3(w0*.88,a-.018,z0),Vector3(w1*.88,b-.018,z1),Vector3(-w1*.88,b-.018,z1),Vector3.DOWN)
	# Seal the two short rounded tip cross-sections.
	if surface==1:
		for side:float in [-1.0,1.0]:
			var t:=0.0 if side<0 else 1.0;var z:=side*form.x*.5
			var w:=_deck_width(t,form,f);var y:=_deck_depth(t,f)
			_quad(st,Vector3(-w*.88,y-.018,z),Vector3(w*.88,y-.018,z),Vector3(w*.95,y+.075,z),Vector3(-w*.95,y+.075,z),Vector3(0,0,side))
	st.set_material(material);st.commit(out)
static func _motif_v(x:float,z:float,form:Vector4,f:int)->Vector3:
	var t:=clampf(z/form.x+.5,0.0,1.0)
	var w:=_deck_width(t,form,f)*.86
	return Vector3(clampf(x,-w,w),_deck_depth(t,f)+.081,z)
static func _motif_tri(st:SurfaceTool,a:Vector2,b:Vector2,c:Vector2,form:Vector4,f:int)->void:
	# Vertices follow exact deck camber; no coplanar or recessed paint.
	_tri(st,_motif_v(a.x,a.y,form,f),_motif_v(b.x,b.y,form,f),_motif_v(c.x,c.y,form,f),Vector3.UP)
static func _motif_quad(st:SurfaceTool,a:Vector2,b:Vector2,c:Vector2,d:Vector2,form:Vector4,f:int)->void:
	_motif_tri(st,a,b,c,form,f)
	_motif_tri(st,a,c,d,form,f)
static func _deck_motif(out:ArrayMesh,form:Vector4,f:int,material:Material)->void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(5):
		var t:=.15+.17*i;var z:=(t-.5)*form.x
		var w:=_deck_width(t,form,f)*.69
		match f:
			0,8:
				var a:=.068 if f==0 else .095
				_motif_tri(st,Vector2(-w,z-a),Vector2(w,z-a),Vector2(0,z+a),form,f)
			1,9:
				var sign_value:=1.0 if f==1 else -1.0
				_motif_quad(st,Vector2(-w,z-.045*sign_value),Vector2(-w*.28,z+.053*sign_value),Vector2(w,z+.045*sign_value),Vector2(w*.28,z-.053*sign_value),form,f)
			2,10:
				var a:=.08 if f==2 else .043
				_motif_quad(st,Vector2(0,z-a),Vector2(-w*.75,z),Vector2(0,z+a),Vector2(w*.75,z),form,f)
			3,11:
				var a:=.026 if f==3 else .044
				_motif_quad(st,Vector2(-w,z-a),Vector2(-w,z+a),Vector2(w,z+a),Vector2(w,z-a),form,f)
			4,12:
				for side:float in [-1.0,1.0]:
					_motif_tri(st,Vector2(0,z-.055),Vector2(side*w,z),Vector2(0,z+.055),form,f)
			5,13:
				var sign_value:=1.0 if f==5 else -1.0
				for side:float in [-1.0,1.0]:
					_motif_quad(st,Vector2(side*w*.55,z-.070),Vector2(side*w*.55,z+.060),Vector2(side*w*.26,z+.038*sign_value),Vector2(side*w*.26,z-.088*sign_value),form,f)
			6,14:
				var side:=1.0 if i%2==0 else -1.0
				if f==14:side=-side
				_motif_tri(st,Vector2(-w,z),Vector2(w,z),Vector2(side*w*.60,z+.09),form,f)
			7,15:
				var offset:=w*.27 if f==7 else w*.46
				for side:float in [-1.0,1.0]:
					_motif_quad(st,Vector2(side*offset,z-.06),Vector2(side*offset,z+.06),Vector2(side*w,z+.03),Vector2(side*w,z-.03),form,f)
	st.set_material(material);st.commit(out)
static func board_mesh(id:String)->ArrayMesh:
	if not Catalog.valid(id):id=Catalog.DEFAULT_BOARD
	if _deck_cache.has(id):return _deck_cache[id]
	var row:=Catalog.row(id);var form:Vector4=row.form;var family:int=row.family
	var out:=ArrayMesh.new()
	_deck_surface(out,form,family,_paint(row.base,.43),0)
	_deck_surface(out,form,family,_paint(row.accent,.34,.12),1)
	_deck_surface(out,form,family,_paint(NAVY,.60),2)
	_deck_motif(out,form,family,_paint(row.accent,.36))
	# Shared low-poly hover pads, padded underside, no dynamic lights.
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side:float in [-1.0,1.0]:
		var pad:=_capsule(.040+.008*float(family%3),form.x*(.33+.055*float(family%4)))
		st.append_from(pad,0,Transform3D(Basis.from_euler(Vector3(PI/2,0,0)),Vector3(side*form.y*(.19+.018*float(family%4)),-.045,.09*float(family%3-1))))
	st.set_material(_paint(SILVER,.28,.38));st.commit(out)
	_deck_cache[id]=out;_deck_order.append(id)
	while _deck_order.size()>6:
		_deck_cache.erase(_deck_order.pop_front())
	return out

static func _shield_shape()->ArrayMesh:
	var xy:Array[Vector2]=[Vector2(-.29,.25),Vector2(0,.40),Vector2(.29,.25),Vector2(.28,-.07),Vector2(.15,-.25),Vector2(0,-.40),Vector2(-.15,-.25),Vector2(-.28,-.07)]
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(xy.size()):
		var a:=xy[i];var b:=xy[(i+1)%xy.size()]
		var n:=Vector3(a.x+b.x,a.y+b.y,0).normalized()
		_tri(st,Vector3(0,0,.095),Vector3(a.x,a.y,.095),Vector3(b.x,b.y,.095),Vector3.BACK)
		_tri(st,Vector3(0,0,-.095),Vector3(a.x,a.y,-.095),Vector3(b.x,b.y,-.095),Vector3.FORWARD)
		_quad(st,Vector3(a.x,a.y,-.095),Vector3(b.x,b.y,-.095),Vector3(b.x,b.y,.095),Vector3(a.x,a.y,.095),n)
	return st.commit()

static func mesh_for(kind:String)->ArrayMesh:
	if _meshes.has(kind): return _meshes[kind]
	var parts:Dictionary={}
	match kind:
		"magnet":
			_add(parts,"coral",_magnet_body())
			for side:float in [-1.0,1.0]:
				# Lower gasket makes pole boundaries legible; bright bevel
				# and top cap give a durable, molded-metal appearance.
				_add(parts,"navy",_cylinder(.118,.118,.028),Vector3(side*.29,.238,0))
				_add(parts,"amber",_cylinder(.119,.119,.018,8),Vector3(side*.29,.213,0))
				_add(parts,"silver",_cylinder(.115,.115,.13),Vector3(side*.29,.315,0))
				_add(parts,"silver",_cylinder(.096,.115,.025),Vector3(side*.29,.3925,0))
		"halo":
			_add(parts,"cyan",_torus(.48,.025),Vector3(0,-.48,0))
		"board":
			return board_mesh(Catalog.DEFAULT_BOARD)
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
		"shield":
			_add(parts,"navy",_shield_shape())
			_add(parts,"cyan",_shield_shape(),Vector3(0,0,.06),Vector3.ZERO,Vector3(.80,.80,.48))
			_add(parts,"silver",_capsule(.035,.23),Vector3(-.05,-.015,.12),Vector3(0,0,PI/4))
			_add(parts,"silver",_capsule(.035,.35),Vector3(.075,.048,.12),Vector3(0,0,-PI/4))
		"boost":
			for offset:float in [-.13,.10]:
				_add(parts,"amber",_capsule(.095,.48),Vector3(-.10,offset,0),Vector3(0,0,-PI/5))
				_add(parts,"amber",_capsule(.095,.48),Vector3(.10,offset,0),Vector3(0,0,PI/5))
			_add(parts,"cyan",_torus(.36,.026),Vector3(0,-.44,0))
		"gift":
			var box:=BoxMesh.new();box.size=Vector3(.64,.58,.56)
			_add(parts,"navy",box)
			var lid:=BoxMesh.new();lid.size=Vector3(.71,.15,.63)
			_add(parts,"coral",lid,Vector3(0,.31,0))
			var ribbon:=BoxMesh.new();ribbon.size=Vector3(.12,.73,.65)
			_add(parts,"amber",ribbon,Vector3(0,.04,0))
			var ribbon2:=BoxMesh.new();ribbon2.size=Vector3(.73,.73,.12)
			_add(parts,"amber",ribbon2,Vector3(0,.048,0))
			for side:float in [-1.0,1.0]:
				_add(parts,"amber",_torus(.12,.037),Vector3(side*.13,.45,0),Vector3(PI/2,0,side*.45),Vector3(1.2,.75,1))
		"exhaust":
			# Compact opaque tapered plumes with a bright inner core.
			# Scale the one prewarmed node for flicker; no lights/particles.
			for side:float in [-1.0,1.0]:
				_add(parts,"cyan",_cylinder(.083,.006,.37,8),Vector3(side*.285,-.215,0))
				_add(parts,"light",_cylinder(.05,.004,.23,8),Vector3(side*.285,-.12,0))
	var result:=_assemble(parts)
	_meshes[kind]=result
	return result

static func make(kind:String,node_name:String)->MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.name=node_name
	node.mesh=mesh_for(kind)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

static func clear_cache()->void:
	_meshes.clear()
	_materials.clear()
	_deck_cache.clear()
	_deck_order.clear()
