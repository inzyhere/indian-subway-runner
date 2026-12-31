extends RefCounted
## All scene instantiation is done at startup by the caller. No node enters or
## leaves the scene tree during a chase; acquire/release only change visibility.
var _all: Array[Node3D]=[]
var _free: Dictionary={}
var active_count:=0
var peak_active:=0
var exhausted:=0
func register(key:String,node:Node3D)->void:
	if not _free.has(key):
		_free[key]=[]
	node.set_meta("pool_key",key)
	node.set_meta("pool_active",false)
	_all.append(node)
	_free[key].append(node)
	node.hide()
	node.process_mode=Node.PROCESS_MODE_DISABLED
func acquire(key:String)->Node3D:
	var list: Array=_free.get(key,[])
	if list.is_empty():
		exhausted+=1
		push_error("Gameplay pool exhausted: "+key)
		return null
	var node: Node3D=list.pop_back()
	node.set_meta("pool_active",true)
	node.process_mode=Node.PROCESS_MODE_INHERIT
	node.show()
	active_count+=1
	peak_active=maxi(peak_active,active_count)
	return node
func release(node:Node3D)->void:
	if not is_instance_valid(node) or not bool(node.get_meta("pool_active",false)):
		return
	for label in ["ApproachWarningHorn","RecordedRollingTrain"]:
		var audio:=node.get_node_or_null(label) as AudioStreamPlayer3D
		if audio!=null:
			audio.stop()
			audio.stream_paused=false
	node.hide()
	node.process_mode=Node.PROCESS_MODE_DISABLED
	node.set_meta("pool_active",false)
	_free[String(node.get_meta("pool_key"))].append(node)
	active_count-=1
func release_all()->void:
	for node in _all:
		release(node)
func capacity()->int:
	return _all.size()

# Startup-only representative of each pool group for the loading visual warm-up.
func representatives()->Array[Node3D]:
	var result:Array[Node3D]=[]
	for key in _free:
		if not _free[key].is_empty():
			result.append(_free[key][0])
	return result
