extends RefCounted
## All scene instantiation is done at startup by the caller. No node enters or
## leaves the scene tree during a chase; acquire/release only change visibility.
var _all: Array[Node3D]=[]
var _free: Dictionary={}
var active_count:=0
var peak_active:=0
var exhausted:=0
var rejected_waves:=0
var generation:=0
var peak_by_key:Dictionary={}
var active_by_key:Dictionary={}
func register(key:String,node:Node3D)->void:
	if not _free.has(key):
		_free[key]=[]
	node.set_meta("pool_key",key)
	node.set_meta("pool_active",false)
	node.set_meta("pool_reserved",false)
	_all.append(node)
	_free[key].append(node)
	node.hide()
	node.process_mode=Node.PROCESS_MODE_DISABLED
func can_reserve(counts:Dictionary)->bool:
	for key in counts:
		if _free.get(key,[]).size()<int(counts[key]):
			rejected_waves+=1
			return false
	return true
func reserve(key:String)->Node3D:
	var list: Array=_free.get(key,[])
	if list.is_empty():
		exhausted+=1
		push_error("Gameplay pool exhausted: "+key)
		return null
	var node: Node3D=list.pop_back()
	generation+=1
	node.set_meta("pool_generation",generation)
	node.set_meta("pool_reserved",true)
	return node
func commit(node:Node3D)->void:
	assert(bool(node.get_meta("pool_reserved",false)))
	node.set_meta("pool_reserved",false)
	node.set_meta("pool_active",true)
	node.process_mode=Node.PROCESS_MODE_INHERIT
	node.show()
	active_count+=1
	peak_active=maxi(peak_active,active_count)
	var key:=String(node.get_meta("pool_key"))
	active_by_key[key]=int(active_by_key.get(key,0))+1
	peak_by_key[key]=maxi(int(peak_by_key.get(key,0)),int(active_by_key[key]))
func release(node:Node3D)->void:
	if not is_instance_valid(node):
		return
	var was_active:=bool(node.get_meta("pool_active",false))
	if not was_active and not bool(node.get_meta("pool_reserved",false)):
		return
	for label in ["ApproachWarningHorn","RecordedRollingTrain"]:
		var audio:=node.get_node_or_null(label) as AudioStreamPlayer3D
		if audio!=null:
			audio.stop()
			audio.stream_paused=false
	node.hide()
	node.process_mode=Node.PROCESS_MODE_DISABLED
	node.set_meta("pool_active",false)
	node.set_meta("pool_reserved",false)
	node.set_meta("pool_generation",-1)
	var key:=String(node.get_meta("pool_key"))
	_free[key].append(node)
	if was_active:
		active_count-=1
		active_by_key[key]=int(active_by_key.get(key,0))-1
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
