extends Node3D
## Pooled 20-unit foreground art cartridges snap to the single seeded
## rail/territory GridOrigin. No separate position/select/recycle authority.
## No world GI bake, runtime instantiate/free or duplicated physics.
const Trim=preload("res://scripts/world/trim_atlas.gd")
const HINDI_FONT=preload("res://assets/fonts/NotoSansDevanagari-Bold.ttf")
const PROP_ROOT="res://assets/models/mobile_props/"
const SCOOTER=preload("res://assets/models/mobile_props/scooter.glb")
const TEA=preload("res://assets/models/mint/indian-tea-stall-mobile.glb")
const PLATFORM_Y:=.52
const LENGTH:=20.0
const HALF_WIDTH:=8.0
const ACTIVE:=6
const KINDS:=["station","road_overpass","ghat_bridge","farmland","jungle","connector"]
var _territory:RefCounted
var _all:Array[Node3D]=[]
var _free:Dictionary={}
var _active:Array[Node3D]=[]
var _head:=0
var recycled:=0
var _random:=RandomNumberGenerator.new()
var _anchor_ids:Dictionary={}
var _assignments:Dictionary={}
var _grid_origins:Dictionary={}
var _prop_meshes:Dictionary={}
func configure(territory:RefCounted)->void:
	_territory=territory
	for segment in _territory.segments:
		_grid_origins[segment.get_instance_id()]=segment.get_node("GridOrigin") as Marker3D
	for kind in KINDS:
		_free[kind]=[]
		for i in range(ACTIVE if kind=="connector" else 3):
			var node:=_build(kind,i)
			add_child(node)
			_all.append(node)
			_anchor_ids[node.get_instance_id()]=node.get_node("ExitAnchor")
			_release(node)
func _acquire(segment:Node3D)->Node3D:
	var key:=String(segment.get_meta("territory","connector"))
	var list:Array=_free[key]
	assert(not list.is_empty(),"art capacity for "+key)
	var index:=_random.randi_range(0,list.size()-1)
	var node:Node3D=list.pop_at(index)
	node.position=to_local((_grid_origins[segment.get_instance_id()] as Marker3D).global_position)
	node.visible=true
	node.process_mode=Node.PROCESS_MODE_INHERIT
	return node
func _release(node:Node3D)->void:
	node.hide()
	node.process_mode=Node.PROCESS_MODE_DISABLED
	_free[String(node.get_meta("kind"))].append(node)
func reset(seed_value:int)->void:
	_random.seed=seed_value^0x20A7C
	for node in _active:
		_release(node)
	_active.clear()
	_assignments.clear()
	_head=0
	recycled=0
	for segment in _territory.ordered_segments():
		var n:=_acquire(segment)
		_active.append(n)
		_assignments[segment.get_instance_id()]=n
func advance(_delta:float,_speed:float)->void:
	if _active.is_empty():
		return
	# Normal fixed-step scroll keeps the same logical order and cartridge
	# assignment. Avoid sorting and rebuilding the active array every tick.
	# If a recycle or a far shuffle moves a grid anchor by >15m, preserve
	# the previous sorted reassignment/RNG order exactly.
	for segment in _territory.segments:
		var id:int=segment.get_instance_id()
		var n:Node3D=_assignments[id]
		var front:Vector3=to_local((_grid_origins[id] as Marker3D).global_position)
		if absf(n.position.z-front.z)>LENGTH*.75:
			_advance_recycled()
			return
		n.position=front

func _advance_recycled()->void:
	_active.clear()
	for segment in _territory.ordered_segments():
		var id:int=segment.get_instance_id()
		var n:Node3D=_assignments[id]
		var front:Vector3=to_local((_grid_origins[id] as Marker3D).global_position)
		if absf(n.position.z-front.z)>LENGTH*.75:
			_release(n)
			n=_acquire(segment)
			_assignments[id]=n
			recycled+=1
		n.position=front
		_active.append(n)
	_head=0
func rebase(_offset:Vector3)->void:
	# Parent rail/territory has already moved by the game origin shift.
	advance(0,0)
func capacity()->int:
	return _all.size()
func _child(parent:Node3D,label:String)->Node3D:
	var n:=Node3D.new()
	n.name=label
	parent.add_child(n)
	return n
func _sign(parent:Node3D,caption:String,pos:Vector3,yaw:float)->void:
	var l:=Label3D.new()
	l.name="BilingualSign"
	l.text=caption
	l.font=HINDI_FONT
	l.font_size=58
	l.pixel_size=.0045
	l.position=pos
	l.rotation.y=yaw
	l.modulate=Color(0.94,0.84,0.45)
	l.outline_size=2
	l.shaded=true
	parent.add_child(l)
func _build(kind:String,variant:int)->Node3D:
	var node:=Node3D.new()
	node.name="Art_"+kind+"_"+str(variant)
	node.set_meta("kind",kind)
	var anchor:=Marker3D.new()
	anchor.name="ExitAnchor"
	anchor.position=Vector3(0,0,-LENGTH)
	node.add_child(anchor)
	var static_geo:=_child(node,"StaticGeometry")
	var clutter:=_child(node,"Clutter_MultiMesh")
	var gameplay:=_child(node,"Gameplay")
	_child(gameplay,"Colliders")
	_child(gameplay,"ObstacleSpawnPoints")
	# Modules are view-layer only. Existing analytic contact system owns
	# virtual obstacle boxes; no moving-world trimesh or double collisions.
	var side:=1.0 if variant%2==0 else -1.0
	# Station cartridges overlay an elevated imported platform. Ground-level
	# placement buried the lower halves of real props in platform geometry.
	if kind=="station":
		static_geo.position.y=PLATFORM_Y
		clutter.position.y=PLATFORM_Y
	match kind:
		"station","road_overpass":
			var x:=side*6.75
			var z:=-6.6-variant*2.0
			Trim.place(static_geo,"StallWall",Vector3(x,1.25,z),Vector3(.18,2.5,3.4),"trim_arch",0,true,true)
			Trim.place(static_geo,"StallPlinth",Vector3(x,0.15,z),Vector3(1.7,.3,3.65),"trim_arch",2,true)
			Trim.place(static_geo,"WeatheredCounter",Vector3(x-side*.60,.87,z),Vector3(.55,.80,2.8),"trim_stalls",2,true)
			var roof:=Trim.place(static_geo,"TinAwning",Vector3(x-side*.28,2.55,z),Vector3(2.2,.16,3.8),"trim_stalls",0,false,true)
			roof.rotation.z=side*.10
			var shade:=Trim.place(static_geo,"ClothShade",Vector3(x-side*.90,2.22,z),Vector3(.18,.65,3.4),"trim_stalls",1,true)
			shade.rotation.z=side*.18
			# Layered shop facade: alternating patterned shutters beneath the existing canopy.
			# Reuse current trim texture/material, only at startup, outside the rail corridor.
			for k in range(2):
				Trim.place(static_geo,"WeatheredShutter%d"%k,Vector3(x-side*.14,1.50,z+(-.85+1.7*k)),Vector3(.12,1.38,1.54),"trim_stalls",3,true)
			var skirt:=Trim.place(static_geo,"MarqueeValance",Vector3(x-side*1.07,2.21,z),Vector3(.06,.25,3.5),"trim_stalls",1)
			skirt.rotation.z=side*.12
			var captions:=["चाय • CHAI","नाश्ता • SNACKS","फूल • FLOWERS"]
			_sign(static_geo,captions[variant%3],Vector3(x-side*1.13,2.35,z),-side*PI/2)
			# Three recognizable storefront silhouettes using the existing
			# licensed trimmed shop kit; no new asset provenance required.
			var display_rows:Array[Transform3D]=[]
			if variant%3==0:
				display_rows.append(Transform3D(Basis.from_scale(Vector3(.60,.12,2.3)),Vector3(x-side*.72,1.26,z)))
				display_rows.append(Transform3D(Basis.from_scale(Vector3(.42,.29,1.05)),Vector3(x-side*.76,1.46,z+.52)))
			elif variant%3==1:
				for shelf in range(3):
					display_rows.append(Transform3D(Basis.from_scale(Vector3(.44,.08,1.45)),Vector3(x-side*.53,.80+shelf*.29,z+.59)))
			else:
				for basket in range(3):
					display_rows.append(Transform3D(Basis.from_scale(Vector3(.59,.13,.50)),Vector3(x-side*.83,1.18,z-1.0+basket*.85)))
			Trim.batch_boxes(clutter,"DistrictDisplay", "trim_stalls",2,display_rows)
			if kind=="road_overpass":
				# Genuine existing licensed Indian tea-stall model; not a block substitute.
				var tea:=TEA.instantiate() as Node3D
				tea.name="ImportedTeaStall"
				tea.scale=Vector3.ONE*.62
				tea.rotation.y=-side*PI/2
				tea.position=Vector3(-side*6.8,.61,-14)
				static_geo.add_child(tea)

			_batch_prop(clutter,"ImportedCrates","crate",[Vector3(x-side*.78,.04,z-1.1),Vector3(x-side*.78,.04,z-.45),Vector3(x-side*.78,.04,z+.35)],.36,0.0)
			_batch_prop(clutter,"ImportedChairs","chair",[Vector3(-side*6.55,.05,-4.5),Vector3(-side*6.55,.05,-6.5)],.78,-side*PI/2)
			_batch_prop(clutter,"ImportedPropCylinder","cylinder",[Vector3(x+side*.12,.03,z+1.65)],.58,0.0)
			var flowers:Array=[Vector3(x-side*.95,.04,z-2.1),Vector3(x-side*.95,.04,z+2.1)]
			if variant%3==2:
				for basket in range(3):
					flowers.append(Vector3(x-side*.83,1.25,z-1.0+basket*.85))
			_batch_prop(clutter,"ImportedMarigold","marigold",flowers,.46,0.0)
			if kind=="road_overpass":
				var scooter:=SCOOTER.instantiate() as Node3D
				scooter.name="ImportedParkedScooter"
				scooter.position=Vector3(-side*6.85,.10,-3.2)
				scooter.rotation.y=side*.30
				scooter.scale=Vector3.ONE*.82
				static_geo.add_child(scooter)

		"ghat_bridge":
			for i in range(5):
				Trim.place(static_geo,"GhatStoneStep%d"%i,Vector3(side*(5.35+i*.64),-.17-i*.37,-10),Vector3(.71,.30,13.0),"trim_arch",2,true)
			Trim.place(static_geo,"GhatRetainingWall",Vector3(-side*6.75,-.20,-10),Vector3(.48,1.4,16),"trim_arch",2,true,true)
			# Three low-cost stone return panels define the stepped terrace edges.
			for i in range(3):
				Trim.place(static_geo,"GhatWeatheredReturn%d"%i,Vector3(side*8.05,-.85,-4.7-i*5.3),Vector3(.36,1.36,.32),"trim_arch",0,true)
			_sign(static_geo,"घाट • GHAT",Vector3(-side*6.48,1.05,-12),side*PI/2)
		"farmland","jungle":
			var rows:Array[Transform3D]=[]
			for i in range(5):
				rows.append(Transform3D(Basis.from_scale(Vector3(.13,.64,.13)),Vector3(side*6.6,.23,-2.5-i*3.7)))
			for y in [.12,.49]:
				rows.append(Transform3D(Basis.from_scale(Vector3(.12,.12,15.0)),Vector3(side*6.6,y,-10.0)))
			Trim.batch_boxes(clutter,"RuralFence","prop_atlas",1,rows)
			# Near vegetation is contextual. Farm flowers, forest stone
			# shoulders, nothing encroaches into the central game lane.
			if kind=="farmland":
				_batch_prop(clutter,"RuralFlowers","marigold",[Vector3(side*7.0,.10,-3.8),Vector3(side*7.2,.11,-10.4),Vector3(-side*6.1,.07,-15.3)],.48,.3)
			else:
				var stones:Array[Transform3D]=[]
				for i in range(7):
					var px:=side*(5.7+.18*sin(i*1.9+variant))
					var sz:=Vector3(.32+.08*cos(i*2.2),.15+.06*sin(i),.50+.1*cos(i))
					stones.append(Transform3D(Basis(Vector3.UP,i*.67).scaled_local(sz),Vector3(px,.06,-1.3-i*2.5)))
				Trim.batch_boxes(clutter,"ForestRockShoulder","trim_arch",0,stones)
		_:
			# Quiet, terrain-neutral seam shoulders, not a misplaced stall.
			for x in [-6.4,6.4]:
				Trim.place(static_geo,"SeamRetaining",Vector3(x,.05,-10),Vector3(.28,.33,15.0),"trim_arch",0,true)
			# Recycled connector cartridges alternate an offset retaining
			# shoulder, narrow masonry layer and small low-grade verge.
			var shoulder:Array[Transform3D]=[]
			for i in range(5):
				var x:=side*(5.48+.17*sin(float(i+variant)))
				shoulder.append(Transform3D(Basis.from_scale(Vector3(.32,.09,1.85)),Vector3(x,.016,-2.4-3.5*i)))
			Trim.batch_boxes(clutter,"WeatheredSeamVerge","trim_arch",2,shoulder)
	for g in node.find_children("*","GeometryInstance3D",true,false):
		var visual:=g as GeometryInstance3D
		visual.visibility_range_end=68.0
		visual.visibility_range_end_margin=8.0
		visual.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	return node

# Real licensed reduced source meshes, remapped to the three shared trim sets.
# A MultiMesh draws all repetitions of one mesh together with one material.
func _batch_prop(parent:Node3D,label:String,key:String,positions:Array,height:float,yaw:float)->void:
	if not _prop_meshes.has(key):
		var instance:Node3D=(load(PROP_ROOT+key+".glb") as PackedScene).instantiate()
		var children:=instance.find_children("*","MeshInstance3D",true,false)
		assert(not children.is_empty())
		var mesh:Mesh=(children[0] as MeshInstance3D).mesh
		_prop_meshes[key]=mesh
		instance.free()
	var mesh:Mesh=_prop_meshes[key]
	var bounds:=mesh.get_aabb()
	var factor:=height/maxf(.01,bounds.size.y)
	var basis:=Basis(Vector3.UP,yaw).scaled_local(Vector3.ONE*factor)
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=mesh
	mm.instance_count=positions.size()
	for i in range(positions.size()):
		var p:Vector3=positions[i]
		mm.set_instance_transform(i,Transform3D(basis,p-Vector3(0,bounds.position.y*factor,0)))
	var node:=MultiMeshInstance3D.new()
	node.name=label
	node.multimesh=mm
	node.material_override=Trim.material("prop_atlas")
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
