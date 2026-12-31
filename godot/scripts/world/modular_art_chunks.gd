extends Node3D
## Pooled 20-unit foreground art cartridges. The existing 36-unit rail/terrain
## ring still owns rail geometry, safe route and biome transitions. These
## independent cartridges sample that seeded territory at their seam anchors.
## No world GI bake, runtime instantiate/free or duplicated physics.
const Trim=preload("res://scripts/world/trim_atlas.gd")
const HINDI_FONT=preload("res://assets/fonts/NotoSansDevanagari-Bold.ttf")
const PROP_ROOT="res://assets/models/mobile_props/"
const SCOOTER=preload("res://assets/models/mobile_props/scooter.glb")
const TEA=preload("res://assets/models/mint/indian-tea-stall-mobile.glb")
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
var _prop_meshes:Dictionary={}
func configure(territory:RefCounted)->void:
	_territory=territory
	for kind in KINDS:
		_free[kind]=[]
		for i in range(ACTIVE if kind=="connector" else 3):
			var node:=_build(kind,i)
			add_child(node)
			_all.append(node)
			_anchor_ids[node.get_instance_id()]=node.get_node("ExitAnchor")
			_release(node)
func _biome_at(z:float)->String:
	var nearest:=INF
	var result:="connector"
	for entry in _territory.segments:
		var segment:=entry as Node3D
		var d:=absf(segment.position.z-z)
		if d<nearest:
			nearest=d
			result=String(segment.get_meta("territory","connector"))
	return result
func _acquire(front:Vector3)->Node3D:
	# Neutral connector at an incompatible seam; do not place stalls or
	# animals into a forest/station just because of random pool selection.
	var a:=_biome_at(front.z-1.0)
	var b:=_biome_at(front.z-LENGTH+1.0)
	var key:=a if a==b and _free.has(a) else "connector"
	if _free[key].is_empty():
		key="connector"
	if _free[key].is_empty():
		# Every slot stays linked; plain connector reserved rather than
		# choosing an incompatible recipe. Pool sized for six segments.
		for k in ["station","road_overpass","ghat_bridge","farmland","jungle"]:
			if not _free[k].is_empty() and k==a and a==b:
				key=k
				break
	var list:Array=_free[key]
	if list.is_empty():
		push_error("No compatible art cartridge: "+key)
		return null
	var index:=_random.randi_range(0,list.size()-1)
	var node:Node3D=list.pop_at(index)
	node.position=front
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
	_head=0
	recycled=0
	var front:=Vector3(0,0,20)
	for i in range(ACTIVE):
		var node:=_acquire(front)
		assert(node!=null)
		_active.append(node)
		front=to_local((node.get_node("ExitAnchor") as Marker3D).global_position)
func advance(delta:float,speed:float)->void:
	if _active.is_empty():
		return
	for node in _active:
		node.position.z+=speed*delta
	while _active[_head].position.z>25.0:
		var old:=_active[_head]
		var tail:=_active[posmod(_head-1,_active.size())]
		var marker:Marker3D=_anchor_ids[tail.get_instance_id()]
		var front:=to_local(marker.global_position)
		_release(old)
		var next:=_acquire(front)
		assert(next!=null)
		_active[_head]=next
		_head=(_head+1)%_active.size()
		recycled+=1
func rebase(offset:Vector3)->void:
	for n in _active:
		n.position-=Vector3(offset.x,0,offset.z)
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
	match kind:
		"station","road_overpass":
			var x:=side*6.75
			var z:=-8.0-variant*1.5
			Trim.place(static_geo,"StallWall",Vector3(x,1.25,z),Vector3(.18,2.5,3.4),"trim_arch",0,true,true)
			Trim.place(static_geo,"StallPlinth",Vector3(x,0.15,z),Vector3(1.7,.3,3.65),"trim_arch",2,true)
			Trim.place(static_geo,"WeatheredCounter",Vector3(x-side*.60,.87,z),Vector3(.55,.80,2.8),"trim_stalls",2,true)
			var roof:=Trim.place(static_geo,"TinAwning",Vector3(x-side*.28,2.55,z),Vector3(2.2,.16,3.8),"trim_stalls",0,false,true)
			roof.rotation.z=side*.10
			var shade:=Trim.place(static_geo,"ClothShade",Vector3(x-side*.90,2.22,z),Vector3(.18,.65,3.4),"trim_stalls",1)
			shade.rotation.z=side*.18
			_sign(static_geo,"चाय • CHAI" if variant%2==0 else "नाश्ता • SNACKS",Vector3(x-side*1.13,2.35,z),-side*PI/2)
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
			_batch_prop(clutter,"ImportedMarigold","marigold",[Vector3(x-side*.95,.04,z-2.1),Vector3(x-side*.95,.04,z+2.1)],.46,0.0)
			if kind=="road_overpass":
				var scooter:=SCOOTER.instantiate() as Node3D
				scooter.name="ImportedParkedScooter"
				scooter.position=Vector3(-side*6.85,.10,-3.2)
				scooter.rotation.y=side*.30
				scooter.scale=Vector3.ONE*.82
				static_geo.add_child(scooter)

		"ghat_bridge":
			for i in range(5):
				Trim.place(static_geo,"GhatStoneStep%d"%i,Vector3(side*(5.1+i*.48),-.15-i*.39,-10),Vector3(.56,.30,13.0),"trim_arch",2,true)
			Trim.place(static_geo,"GhatRetainingWall",Vector3(-side*6.75,-.20,-10),Vector3(.48,1.4,16),"trim_arch",2,true,true)
			_sign(static_geo,"घाट • GHAT",Vector3(-side*6.48,1.05,-12),side*PI/2)
		"farmland","jungle":
			var rows:Array[Transform3D]=[]
			for i in range(5):
				rows.append(Transform3D(Basis.from_scale(Vector3(.13,.64,.13)),Vector3(side*6.6,.23,-2.5-i*3.7)))
			for y in [.12,.49]:
				rows.append(Transform3D(Basis.from_scale(Vector3(.12,.12,15.0)),Vector3(side*6.6,y,-10.0)))
			Trim.batch_boxes(clutter,"RuralFence","prop_atlas",1,rows)
		_:
			# Quiet, terrain-neutral seam shoulders, not a misplaced stall.
			for x in [-6.4,6.4]:
				Trim.place(static_geo,"SeamRetaining",Vector3(x,.05,-10),Vector3(.28,.33,15.0),"trim_arch",0,true)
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
