extends RefCounted
## Decorative route-specific props and passing long consists. No gameplay
## collision, signal logic or real-world railway instruction. All scenes
## instantiated at chapter selection, never from update.
const ROOT="res://assets/models/v20/props/"
const EXPANSION_ROOT="res://assets/models/v21/props/"
const MAX_CARS:=8
var _catalog:Dictionary={}
var _recipes:Dictionary={}
var _segments:Array[Node3D]=[]
var _world:Node3D
var _props:Array[Node3D]=[]
var _train_root:Node3D
var _car_pool:Dictionary={}
var _car_slot:Array[Node3D]=[]
var _pattern:Array=[]
var _variants:Array=[]
var _offsets:Array[float]=[]
var _variant_index:=0
var _pitch:=22.0
var _count:=0
var _head_z:=-90.0
var _route:=""
var _loaded:=false
var loads:=0
var logical_length_m:=0.0
var active_car_count:=0
func configure(world:Node3D,segments:Array[Node3D])->void:
	_world=world;_segments=segments
func read_data()->void:
	if _loaded:return
	_loaded=true
	for base in [ROOT,EXPANSION_ROOT]:
		for item in [["asset_catalog.json","catalog"],["route_recipes.json","recipes"]]:
			if not FileAccess.file_exists(base+item[0]):continue
			var doc=JSON.parse_string(FileAccess.get_file_as_string(base+item[0]))
			if not doc is Dictionary:continue
			if item[1]=="catalog" and doc.get("verified",false)==true:_catalog.merge(doc.get("assets",{}),false)
			if item[1]=="recipes":_recipes.merge(doc.get("routes",{}),true)
static func asset_path(id:String)->String:
	return (EXPANSION_ROOT if id.begins_with("v21_") else ROOT)+id+".glb"
func _scene(id:String)->PackedScene:
	var path:=asset_path(id)
	if not _catalog.has(id) or not ResourceLoader.exists(path):return null
	return load(path) as PackedScene
func _dispose()->void:
	for item in _props:
		if is_instance_valid(item):item.free()
	_props.clear()
	if is_instance_valid(_train_root):_train_root.free()
	_train_root=null
	_car_pool.clear();_car_slot.clear();_pattern.clear();_variants.clear();_offsets.clear()
	_route="";_count=0;logical_length_m=0;active_car_count=0
func _decorative(node:Node3D)->void:
	for body in node.find_children("*","CollisionObject3D",true,false):
		(body as CollisionObject3D).collision_layer=0
		(body as CollisionObject3D).collision_mask=0
	for mesh in node.find_children("*","MeshInstance3D",true,false):
		(mesh as MeshInstance3D).visibility_range_end=120
		(mesh as MeshInstance3D).visibility_range_end_margin=8
	for anim in node.find_children("*","AnimationPlayer",true,false):
		var player:=anim as AnimationPlayer
		var clips:=player.get_animation_list()
		for clip in clips:
			if clip!="RESET" and player.has_animation(clip):
				player.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
				player.play(clip);break
func _add_prop(id:String,slot:int,x:float,z:float,y:float=0.0)->void:
	var packed:=_scene(id)
	if packed==null:return
	var obj:=packed.instantiate() as Node3D
	if obj==null:return
	var dimensions:Array=_catalog[id].get("dimensions_blender_m",[1,1,1])
	var width_limit:=2.6 if id.begins_with("v21_station_") else 4.0
	var factor=minf(1.0,minf(width_limit/maxf(.1,float(dimensions[0])),4.6/maxf(.1,float(dimensions[1]))))
	obj.scale=Vector3.ONE*factor
	obj.position=Vector3(x,y,z)
	_decorative(obj)
	obj.name="V20Prop_"+id
	_segments[slot].add_child(obj)
	_props.append(obj)
func prepare(route:String,running:bool=false)->bool:
	if running:return false
	read_data()
	if route==_route:return true
	_dispose()
	if not _recipes.has(route) or _segments.size()<13 or not is_instance_valid(_world):return false
	var row:Dictionary=_recipes[route]
	var slot_list=[2,3,6,7,9,10]
	var index:=0
	for kind in ["station","vegetation","ground","road","wildlife"]:
		var assets:Array=row.get(kind,[])
		for i in range(assets.size()):
			var id:=String(assets[i])
			var side:float=-1.0 if i%2==0 else 1.0
			var slot:int=slot_list[posmod(index,slot_list.size())]
			var x:float=side*16.0
			var z:float=-6.0+float(posmod(i/2,3))*5.5
			if kind=="station":
				# Side-platform setting, never crosses the playable center lanes.
				slot=11 if i<6 else 12
				x=side*(7.4 if id.begins_with("v21_station_") else 7.8)
			elif kind=="road":x=side*20.0
			elif kind=="wildlife":
				slot=6 if i%2==0 else 7
				x=side*20.5
			_add_prop(id,slot,x,z,0.52 if kind=="station" else 0.0)
			index+=1
	_variants=row.get("variants",[]).duplicate()
	if _variants.is_empty():return false
	_train_root=Node3D.new()
	_train_root.name="V20DecorativeConsist"
	_world.add_child(_train_root)
	# For each asset allocate no more instances than its largest occurrence
	# in a visible eight-car slice of any authored train variant.
	var need:Dictionary={}
	for variant in _variants:
		var units:Array=variant.units
		for i in range(units.size()):
			var counts:Dictionary={}
			for j in range(i,mini(units.size(),i+MAX_CARS)):
				var id:=String(units[j].asset_id);counts[id]=int(counts.get(id,0))+1
				need[id]=maxi(int(need.get(id,0)),int(counts[id]))
	for id in need:
		var model:=_scene(id)
		if model==null:continue
		var pool:Array[Node3D]=[]
		for i in range(int(need[id])):
			var car:=model.instantiate() as Node3D
			if car==null:continue
			_decorative(car)
			car.hide()
			_train_root.add_child(car)
			pool.append(car)
		_car_pool[id]=pool
	# The distant train's own rail visual is not a playable support surface.
	var rails:=Node3D.new();rails.name="DecorativeRails"
	_train_root.add_child(rails)
	var metal:=StandardMaterial3D.new();metal.albedo_color=Color(.24,.25,.27);metal.roughness=.7
	for side in [-1.0,1.0]:
		var rail:=MeshInstance3D.new();var box:=BoxMesh.new()
		box.size=Vector3(.08,.10,200.0);rail.mesh=box;rail.material_override=metal
		rail.position=Vector3(27.0+side*.78,.12,-80.0)
		rails.add_child(rail)
	_route=route
	loads+=1
	reset()
	return true
func reset(seed:int=0)->void:
	if _variants.is_empty():return
	_variant_index=posmod(seed,_variants.size())
	var variant:Dictionary=_variants[_variant_index]
	_pattern=variant.units.duplicate()
	_count=_pattern.size()
	_offsets.clear()
	var cursor:=0.0
	for item in _pattern:
		var pitch:=maxf(1.0,float(item.pitch_m))
		_offsets.append(cursor+pitch*.5)
		cursor+=pitch
	logical_length_m=cursor
	_head_z=35.0
	update(0.0,0.0)

func update(dt:float,runner_speed:float)->void:
	if not is_instance_valid(_train_root) or _count<=0:return
	_head_z+=(maxf(0,runner_speed)+8.0)*maxf(dt,0)
	if _head_z-logical_length_m>35.0:_head_z=-140.0
	for pool in _car_pool.values():
		for car in pool:car.hide()
	var used:Dictionary={}
	active_car_count=0
	for index in range(_count):
		var z:=_head_z-_offsets[index]
		if z>34.0 or z< -150.0:continue
		if active_car_count>=MAX_CARS:break
		var unit:Dictionary=_pattern[index]
		var id:=String(unit.asset_id)
		if not _car_pool.has(id):continue
		var slot:=int(used.get(id,0));var pool:Array=_car_pool[id]
		if slot>=pool.size():continue
		var car:Node3D=pool[slot]
		car.position=Vector3(27.0,.18,z)
		car.show()
		used[id]=slot+1
		active_car_count+=1
func shutdown()->void:_dispose()
