extends RefCounted
## Runtime catalog owner; instantiates all four fixed assets only in menu
## startup. Keep the physics player/sole support and TC independent.
const Catalog=preload("res://scripts/world/skin_catalog.gd")
const Finish=preload("res://scripts/world/character_finish.gd")
const StoryMotion=preload("res://scripts/world/story_actor_motion.gd")
const FacialMotion=preload("res://scripts/world/character_facial_motion.gd")
const OWNER_CLIPS:Array[StringName]=[&"idle",&"run",&"walk",&"jump",&"slide"]
const CLIPS:Array[StringName]=[&"idle",&"run",&"walk",&"jump",&"slide",&"roll",&"stumble"]
var _actors:Dictionary={}
var _running:=false
var _active:Node3D
var _library:AnimationLibrary
var _libraries:Dictionary={}
var _role: String="runner"
var fallback_ids:Dictionary={}
var _diagnostic:Node3D
var _parent:Node3D
var _actor_scale:=1.0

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

## Explicit model overrides are for deterministic damaged-asset tests only.
func prewarm(parent:Node3D,actor_scale:float,role:String="runner",model_overrides:Dictionary={},only_ids:Array[String]=[])->bool:
	if _running or role not in ["runner","owner"]:
		return false
	if not _actors.is_empty():
		return _role==role and (_actors.size()==Catalog.ids(role).size() if only_ids.is_empty() else _actors.has(only_ids[0]))
	_role=role
	_parent=parent
	_actor_scale=actor_scale
	if is_instance_valid(_diagnostic):
		_diagnostic.free()
	_diagnostic=null
	fallback_ids.clear()
	for id in (Catalog.ids(role) if only_ids.is_empty() else only_ids):
		var effective:=id
		var instance:=_build_actor(parent,actor_scale,id,model_overrides.get(id,Catalog.model(id)) as PackedScene)
		if instance==null and only_ids.is_empty():
			var candidates:Array[String]=[("classic" if role=="runner" else "rohan")]
			for alternative in Catalog.ids(role):
				if not candidates.has(alternative):
					candidates.append(alternative)
			for fallback in candidates:
				if fallback==id:
					continue
				instance=_build_actor(parent,actor_scale,fallback,model_overrides.get(fallback,Catalog.model(fallback)) as PackedScene)
				if instance!=null:
					effective=fallback
					fallback_ids[id]=effective
					push_warning("SkinManager: missing/invalid "+id+"; using actual "+effective)
					break
		if instance==null:
			_destroy()
			_make_diagnostic(parent,actor_scale)
			push_warning("SkinManager: no usable "+role+" rig; run must remain disabled")
			return false
		instance.name="RunnerSkin_"+id
		_actors[id]=instance
	return true

# Called only outside a playable run. Paid assets must never fall back
# to another identity when their own mesh is invalid.
func ensure_actor(id:String)->bool:
	if _running or not is_instance_valid(_parent) or not Catalog.eligible(id,_role):return false
	if is_instance_valid(actor(id)):return true
	var instance:=_build_actor(_parent,_actor_scale,id,Catalog.model(id))
	if instance==null:return false
	instance.name="RunnerSkin_"+id
	_actors[id]=instance
	return true

func discard(id:String)->bool:
	if _running or not _actors.has(id) or _actors[id]==_active:return false
	var instance:=actor(id)
	if is_instance_valid(instance):instance.free()
	_actors.erase(id)
	fallback_ids.erase(id)
	_libraries.erase(String(Catalog.skin(id).rig_profile))
	_library=null
	if is_instance_valid(_active):
		var anim:=animator(_active)
		if anim!=null and anim.has_animation_library(&""):_library=anim.get_animation_library(&"")
	return true

func _build_actor(parent:Node3D,actor_scale:float,visual_id:String,packed:PackedScene)->Node3D:
	if packed==null:
		return null
	var node:=packed.instantiate()
	if not node is Node3D:
		if node!=null:
			node.free()
		return null
	var instance:=node as Node3D
	parent.add_child(instance)
	instance.scale=Vector3.ONE*actor_scale
	instance.rotation.y=PI
	Finish.apply_outfit(instance,visual_id)
	var anim:=animator(instance)
	var lib:=anim.get_animation_library(&"") if anim!=null and anim.has_animation_library(&"") else null
	var profile:String=Catalog.skin(visual_id).rig_profile
	var required:Array[StringName]=CLIPS if _role=="runner" else OWNER_CLIPS
	var rigs:=instance.find_children("*","Skeleton3D",true,false)
	var rig:=rigs[0] as Skeleton3D if not rigs.is_empty() else null
	var valid:=lib!=null and rig!=null
	for clip in required:
		if lib==null or not lib.has_animation(clip):
			valid=false
	for bone in ["Root","Body","Chest","Head","Wrist.L","Wrist.R","UpperLeg.L","UpperLeg.R","LowerLeg.L","LowerLeg.R","Foot.L","Foot.R","Sole.L","Sole.R"]:
		if rig==null or rig.find_bone(bone)<0:
			valid=false
	if not valid or not StoryMotion.install(anim,rig,String(Catalog.skin(visual_id).character_id)):
		instance.free()
		return null
	if _libraries.has(profile):
		var shared:AnimationLibrary=_libraries[profile]
		# Only the four legacy outfits share the exact profile. Fallback
		# duplicate owner models also share their own authored rig library.
		if shared!=lib:
			var compatible:=compatible_library(shared,lib) if _role=="runner" else _compatible_clips(shared,lib,required)
			if not compatible:
				instance.free()
				return null
			anim.remove_animation_library(&"")
			if anim.add_animation_library(&"",shared)!=OK:
				instance.free()
				return null
	else:
		_libraries[profile]=lib
		if _library==null:
			_library=lib
	configure_loops(anim)
	var face:=FacialMotion.new()
	face.name="FacialMotion"
	instance.add_child(face)
	if not face.configure(instance, anim, String(Catalog.skin(visual_id).character_id)):
		face.queue_free()
	anim.stop()
	instance.hide()
	instance.process_mode=Node.PROCESS_MODE_DISABLED
	return instance

static func _compatible_clips(a:AnimationLibrary,b:AnimationLibrary,clips:Array[StringName])->bool:
	if a==null or b==null:
		return false
	for clip in clips:
		if not a.has_animation(clip) or not b.has_animation(clip):
			return false
		var x:=a.get_animation(clip)
		var y:=b.get_animation(clip)
		if not is_equal_approx(x.length,y.length) or x.get_track_count()!=y.get_track_count():
			return false
		for i in range(x.get_track_count()):
			if x.track_get_path(i)!=y.track_get_path(i) or x.track_get_type(i)!=y.track_get_type(i) or x.track_get_key_count(i)!=y.track_get_key_count(i):
				return false
	return true

func effective_id(id:String)->String:
	return String(fallback_ids.get(id,id))

## Diagnostic only when NONE of the role assets can be used. Intentionally
## lacks a fake gameplay rig, returns false from prewarm, no scoring allowed.
func _make_diagnostic(parent:Node3D,actor_scale:float)->void:
	_diagnostic=Node3D.new()
	_diagnostic.name="MISSING_CHARACTER_DIAGNOSTIC"
	parent.add_child(_diagnostic)
	_diagnostic.scale=Vector3.ONE*actor_scale
	var body:=MeshInstance3D.new()
	var capsule:=CapsuleMesh.new()
	capsule.radius=.28
	capsule.height=1.65
	body.mesh=capsule
	body.position.y=.825
	var material:=StandardMaterial3D.new()
	material.albedo_color=Color("#e8a71d")
	body.material_override=material
	_diagnostic.add_child(body)
	var label:=Label3D.new()
	label.text="CHARACTER ASSET ERROR"
	label.position.y=1.9
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	_diagnostic.add_child(label)

func _destroy()->void:
	for actor_node:Node3D in _actors.values():
		actor_node.free()
	_actors.clear()
	_active=null
	_library=null
	_libraries.clear()
	if is_instance_valid(_diagnostic):
		_diagnostic.free()
	_diagnostic=null

func set_running(running:bool)->void:
	_running=running
	# Keep high-detail source hair and faces for menu/intro close-up.
	# Lower LOD bias only in active gameplay, where the actor is distant.
	# Imported first LODs are measured independently by the V17 candidate test.
	if is_instance_valid(_active):
		for node in _active.find_children("*","MeshInstance3D",true,false):
			(node as MeshInstance3D).lod_bias=0.38 if running else 1.0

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
