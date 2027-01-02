extends Node
## Three bounded expression units from each actor’s authored facial topology. Cosmetic only: no object/rig root or gameplay state mutation.
var _animator: AnimationPlayer
var _meshes: Array[MeshInstance3D] = []
var _morph_ids: Array[Vector3i] = []
var _elapsed: float = 0.0
var _blink_cycle: float = 3.6

var _concern_value: float = 0.0
var _relief_value: float = 0.0

func configure(actor: Node3D, animator: AnimationPlayer, identity: String) -> bool:
	_animator = animator
	_meshes.clear()
	_morph_ids.clear()
	# Fixed identity offset avoids every person blinking in lockstep.
	_blink_cycle = 3.2 + float(absi(identity.hash()) % 13) * 0.11
	_elapsed = _blink_cycle * 0.31
	for item in actor.find_children("*", "MeshInstance3D", true, false):
		var mi := item as MeshInstance3D
		var b := mi.find_blend_shape_by_name(&"Blink")
		var c := mi.find_blend_shape_by_name(&"Concern")
		var r := mi.find_blend_shape_by_name(&"Relief")
		if b >= 0 and c >= 0 and r >= 0:
			_meshes.append(mi)
			_morph_ids.append(Vector3i(b,c,r))
	set_process(not _meshes.is_empty())
	return not _meshes.is_empty()

func _process(delta: float) -> void:
	if _meshes.is_empty() or not is_instance_valid(_animator):
		return
	_elapsed = fposmod(_elapsed + delta, _blink_cycle)
	# A short eased close/open rather than a long mechanical eye closure.
	var blink: float = 0.0
	if _elapsed < 0.15:
		blink = sin(PI * _elapsed / 0.15)
	var clip: StringName = _animator.assigned_animation
	var concern_goal: float = 0.0
	var relief_goal: float = 0.0
	match clip:
		&"run", &"sprint": concern_goal = 0.18
		&"jump", &"roll", &"slide": concern_goal = 0.35
		&"owner_react", &"reaction", &"stumble", &"caught": concern_goal = 0.85
		&"owner_recover", &"victory": relief_goal = 0.75
		&"idle", &"idle_character", &"owner_waiting": relief_goal = 0.10
	var factor := 1.0 - exp(-delta * 14.0)
	_concern_value = lerpf(_concern_value, concern_goal, factor)
	_relief_value = lerpf(_relief_value, relief_goal, factor)
	# Body and refined eye region share the same expression input, keeping
	# their common surface boundary aligned through the entire blink.
	for i in range(_meshes.size()):
		var mesh:=_meshes[i]
		if not is_instance_valid(mesh):
			continue
		var ids:=_morph_ids[i]
		mesh.set_blend_shape_value(ids.x,clampf(blink,0.0,1.0))
		mesh.set_blend_shape_value(ids.y,_concern_value*(1.0-blink))
		mesh.set_blend_shape_value(ids.z,_relief_value)
