extends RefCounted
## Selected chapter scenery is instantiated only outside play. Never touches
## physics, active train obstacles, the track collision lane, or track grounding.
const Chapters=preload("res://scripts/world/rail_chapter_catalog.gd")
var _segments:Array[Node3D]=[]
var _mounted:Array[Node3D]=[]
var _suppressed:Dictionary={}
var selected_id:=""
var load_count:=0

func configure(segments:Array[Node3D])->void:
	_segments=segments
func _release()->void:
	for item in _mounted:
		if is_instance_valid(item):item.free()
	_mounted.clear()
	for key in _suppressed:
		var original=_suppressed[key][0]
		if is_instance_valid(original):original.visible=bool(_suppressed[key][1])
	_suppressed.clear()
	selected_id=""
func _hide_scenery(segment:Node3D,key:String)->void:
	var old:=segment.get_node_or_null(key) as Node3D
	if old==null:return
	_suppressed[old.get_instance_id()]=[old,old.visible]
	old.hide()
func _mount(asset:PackedScene,segment:Node3D,kind:String)->bool:
	var instance:=asset.instantiate() as Node3D if asset!=null else null
	if instance==null:return false
	instance.name="V20Chapter"+kind
	# all route art is visual-only, never introduces real track collision nodes.
	for collision in instance.find_children("*","CollisionObject3D",true,false):
		(collision as CollisionObject3D).collision_layer=0
		(collision as CollisionObject3D).collision_mask=0
	segment.add_child(instance)
	_mounted.append(instance)
	for item in ["Neighbourhood","IndianTerritory"]:_hide_scenery(segment,item)
	return true

func prepare(id:String,running:bool=false)->bool:
	if running:return false
	if not Chapters.enabled():return true
	if id==selected_id and not _mounted.is_empty():return true
	if _segments.size()<12 or not Chapters.available_ids().has(id):return false
	var landmark:=load(Chapters.scene_path(id)) as PackedScene
	if landmark==null:return false
	var scenic_path:=Chapters.scenery_path(id)
	var scenic:=load(scenic_path) as PackedScene if ResourceLoader.exists(scenic_path) else null
	# Load new resources successfully before touching the existing chapter.
	_release()
	if not _mount(landmark,_segments[11],"Landmark"):
		_release()
		return false
	# Hero station appears once per loop, not every 20 m. Distinct non-landmark
	# scenery modules are optional; leave old neutral transitions otherwise.
	if scenic!=null:
		for slot in [1,5,8]:
			if not _mount(scenic,_segments[slot],"Scenery"+str(slot)):
				_release()
				return false
	selected_id=id
	load_count+=1
	return true
func count()->int:return _mounted.size()
func shutdown()->void:_release()

## Restrained distance fog; dry/wet are fictional authored variants.
func apply_weather(environment:Environment,weather:String)->void:
	if environment==null:return
	environment.fog_density=.0032 if weather=="wet" else .0014
	environment.fog_light_color=Color(.69,.75,.8) if weather=="wet" else Color(.85,.88,.9)
