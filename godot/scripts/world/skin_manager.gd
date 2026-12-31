extends RefCounted
## Runtime catalog owner; instantiates all four fixed assets only in menu
## startup. Keep the physics player/sole support and TC independent.
const Catalog=preload("res://scripts/world/skin_catalog.gd")
const Finish=preload("res://scripts/world/character_finish.gd")
const CLIPS:Array[StringName]=[&"idle",&"run",&"walk",&"jump",&"slide",&"roll",&"stumble"]
var _actors:Dictionary={}
var _running:=false
var _active:Node3D
var _library:AnimationLibrary

static func animator(node:Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for child in node.get_children():
		var found:=animator(child)
		if found!=null:
			return found
	return null

## Track contract is validated at startup; actual equal keyframes are verified
## offline in skin_catalog_test.gd. Do not share across arbitrary imported rigs.
static func compatible_library(a:AnimationLibrary,b:AnimationLibrary)->bool:
	if a==null or b==null:
		return false
	for clip in CLIPS:
		if not a.has_animation(clip) or not b.has_animation(clip):
			return false
		var x:=a.get_animation(clip)
		var y:=b.get_animation(clip)
		if not is_equal_approx(x.length,y.length) or x.get_track_count()!=y.get_track_count():
			return false
		for track in range(x.get_track_count()):
			if x.track_get_path(track)!=y.track_get_path(track) or x.track_get_type(track)!=y.track_get_type(track) or x.track_get_key_count(track)!=y.track_get_key_count(track):
				return false
	return true

static func configure_loops(player:AnimationPlayer)->void:
	for clip in [&"idle",&"run",&"walk"]:
		player.get_animation(clip).loop_mode=Animation.LOOP_LINEAR

func prewarm(parent:Node3D,actor_scale:float)->bool:
	if _running:
		return false
	if not _actors.is_empty():
		return _actors.size()==Catalog.ids().size()
	for id in Catalog.ids():
		var packed:=Catalog.model(id)
		if packed==null:
			_destroy()
			return false
		var instance:=packed.instantiate() as Node3D
		if instance==null:
			_destroy()
			return false
		parent.add_child(instance)
		instance.name="RunnerSkin_"+id
		instance.scale=Vector3.ONE*actor_scale
		instance.rotation.y=PI
		Finish.apply_outfit(instance,id)
		var anim:=animator(instance)
		var lib:=anim.get_animation_library(&"") if anim!=null and anim.has_animation_library(&"") else null
		if lib==null or not compatible_library(lib,lib):
			instance.free()
			_destroy()
			push_error("SkinManager: missing required real animation "+id)
			return false
		if _library==null:
			_library=lib
		else:
			if not compatible_library(_library,lib):
				instance.free()
				_destroy()
				push_error("SkinManager: incompatible real rig library "+id)
				return false
			anim.remove_animation_library(&"")
			if anim.add_animation_library(&"",_library)!=OK:
				instance.free()
				_destroy()
				return false
		configure_loops(anim)
		anim.stop()
		instance.hide()
		instance.process_mode=Node.PROCESS_MODE_DISABLED
		_actors[id]=instance
	return true

func _destroy()->void:
	for actor_node:Node3D in _actors.values():
		actor_node.free()
	_actors.clear()
	_active=null
	_library=null

func set_running(running:bool)->void:
	_running=running

func actor(id:String)->Node3D:
	return _actors.get(id) as Node3D

func library()->AnimationLibrary:
	return _library

func activate(id:String)->Node3D:
	if _running or not _actors.has(id):
		return null
	if _active!=null and _active!=_actors[id]:
		animator(_active).stop()
		_active.hide()
		_active.process_mode=Node.PROCESS_MODE_DISABLED
	_active=_actors[id]
	_active.process_mode=Node.PROCESS_MODE_INHERIT
	_active.show()
	return _active

## Optional menu-only graph for retargeted/preview wrappers. The gameplay
## fixed-tick sampler must NEVER run concurrently with an active AnimationTree.
static func motion_graph()->AnimationNodeStateMachine:
	var graph:=AnimationNodeStateMachine.new()
	var states:Array[StringName]=[&"Idle",&"Run",&"Jump",&"Roll",&"Stumble"]
	for i in range(states.size()):
		var n:=AnimationNodeAnimation.new()
		n.animation=StringName(String(states[i]).to_lower())
		graph.add_node(states[i],n,Vector2(i*200,80))
	for a in states:
		for b in states:
			if a==b:
				continue
			var t:=AnimationNodeStateMachineTransition.new()
			t.advance_mode=AnimationNodeStateMachineTransition.ADVANCE_MODE_ENABLED
			t.xfade_time=.08 if b in [&"Jump",&"Roll"] else .12
			graph.add_transition(a,b,t)
	return graph
